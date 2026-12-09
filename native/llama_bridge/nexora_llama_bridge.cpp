#include "llama.h"

#include <atomic>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <mutex>
#include <string>
#include <vector>

#if defined(__GNUC__) || defined(__clang__)
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wdeprecated-declarations"
#define NEXORA_EXPORT __attribute__((visibility("default")))
#else
#define NEXORA_EXPORT
#endif

namespace {

struct NexoraLlamaHandle {
    llama_model* model = nullptr;
    llama_context* ctx = nullptr;
    int32_t n_ctx = 2048;
    std::atomic<bool> abort_flag{false};
};

std::once_flag g_backend_once;

void write_err(char* buf, int len, const char* msg) {
    if (!buf || len <= 0 || !msg) return;
    std::snprintf(buf, static_cast<size_t>(len), "%s", msg);
}

}  // namespace

extern "C" {

typedef void (*nexora_token_cb)(const char* token_utf8, void* user_data);

NEXORA_EXPORT void* nexora_alloc(size_t size) {
    return std::malloc(size);
}

NEXORA_EXPORT void nexora_free_ptr(void* ptr) {
    std::free(ptr);
}

NEXORA_EXPORT void* nexora_llama_open(
    const char* model_path,
    int n_ctx,
    int n_threads,
    char* err_buf,
    int err_len) {
    if (!model_path || std::strlen(model_path) == 0) {
        write_err(err_buf, err_len, "Empty GGUF model file path.");
        return nullptr;
    }

    std::call_once(g_backend_once, []() { llama_backend_init(); });

    llama_model_params mparams = llama_model_default_params();
    mparams.n_gpu_layers = 0;

    llama_model* model = llama_model_load_from_file(model_path, mparams);
    if (!model) {
        write_err(err_buf, err_len, "llama_model_load_from_file failed: invalid GGUF weights, unsupported architecture, or out of memory.");
        return nullptr;
    }

    llama_context_params cparams = llama_context_default_params();
    cparams.n_ctx = n_ctx > 256 ? static_cast<uint32_t>(n_ctx) : 2048;
    cparams.n_batch = 256;
    const int threads = n_threads > 0 ? n_threads : 4;
    cparams.n_threads = threads;
    cparams.n_threads_batch = threads;

    llama_context* ctx = llama_init_from_model(model, cparams);
    if (!ctx) {
        llama_model_free(model);
        write_err(err_buf, err_len, "llama_init_from_model failed: insufficient memory for KV cache/context.");
        return nullptr;
    }

    auto* handle = new NexoraLlamaHandle();
    handle->model = model;
    handle->ctx = ctx;
    handle->n_ctx = static_cast<int32_t>(cparams.n_ctx);
    return handle;
}

NEXORA_EXPORT void nexora_llama_request_abort(void* raw_handle) {
    if (!raw_handle) return;
    auto* handle = static_cast<NexoraLlamaHandle*>(raw_handle);
    handle->abort_flag.store(true);
}

NEXORA_EXPORT int nexora_llama_generate(
    void* raw_handle,
    const char* formatted_prompt,
    int max_tokens,
    float temperature,
    nexora_token_cb cb,
    void* user_data,
    char* err_buf,
    int err_len) {
    if (!raw_handle || !formatted_prompt || !cb) {
        write_err(err_buf, err_len, "Invalid arguments to nexora_llama_generate.");
        return -1;
    }

    auto* handle = static_cast<NexoraLlamaHandle*>(raw_handle);
    handle->abort_flag.store(false);
    llama_memory_clear(llama_get_memory(handle->ctx), true);

    const llama_vocab* vocab = llama_model_get_vocab(handle->model);
    if (!vocab) {
        write_err(err_buf, err_len, "Model has no readable vocabulary.");
        return -1;
    }

    const int prompt_len = static_cast<int>(std::strlen(formatted_prompt));
    int n_prompt = -llama_tokenize(vocab, formatted_prompt, prompt_len, nullptr, 0, true, true);
    if (n_prompt <= 0) {
        write_err(err_buf, err_len, "Tokenization failed for prompt.");
        return -1;
    }
    if (n_prompt >= handle->n_ctx - 8) {
        write_err(err_buf, err_len, "Prompt exceeds configured context length.");
        return -1;
    }

    std::vector<llama_token> prompt_tokens(static_cast<size_t>(n_prompt));
    if (llama_tokenize(vocab, formatted_prompt, prompt_len, prompt_tokens.data(), n_prompt, true, true) < 0) {
        write_err(err_buf, err_len, "Tokenization pass failed.");
        return -1;
    }

    const int32_t batch_size = 256;
    for (int32_t offset = 0; offset < n_prompt; offset += batch_size) {
        if (handle->abort_flag.load()) return 0;
        const int32_t chunk = (offset + batch_size < n_prompt) ? batch_size : (n_prompt - offset);
        llama_batch batch = llama_batch_get_one(prompt_tokens.data() + offset, chunk);
        if (llama_decode(handle->ctx, batch) != 0) {
            write_err(err_buf, err_len, "llama_decode failed during prompt prefill.");
            return -1;
        }
    }

    llama_sampler_chain_params sparams = llama_sampler_chain_default_params();
    llama_sampler* smpl = llama_sampler_chain_init(sparams);
    llama_sampler_chain_add(smpl, llama_sampler_init_temp(temperature));
    llama_sampler_chain_add(smpl, llama_sampler_init_top_p(0.9f, 1));
    llama_sampler_chain_add(smpl, llama_sampler_init_dist(LLAMA_DEFAULT_SEED));

    int generated = 0;
    const int limit = max_tokens > 0 ? max_tokens : 512;
    char piece_buf[512];

    for (int step = 0; step < limit; ++step) {
        if (handle->abort_flag.load()) break;
        const llama_token next_tok = llama_sampler_sample(smpl, handle->ctx, -1);
        if (llama_vocab_is_eog(vocab, next_tok)) break;

        const int piece_len = llama_token_to_piece(vocab, next_tok, piece_buf, sizeof(piece_buf) - 1, 0, false);
        if (piece_len > 0) {
            piece_buf[piece_len] = '\0';
            cb(piece_buf, user_data);
            generated++;
        }

        if (n_prompt + step + 1 >= handle->n_ctx) break;
        llama_token single = next_tok;
        llama_batch next_batch = llama_batch_get_one(&single, 1);
        if (llama_decode(handle->ctx, next_batch) != 0) {
            break;
        }
    }

    llama_sampler_free(smpl);
    return generated;
}

NEXORA_EXPORT void nexora_llama_close(void* raw_handle) {
    if (!raw_handle) return;
    auto* handle = static_cast<NexoraLlamaHandle*>(raw_handle);
    if (handle->ctx) llama_free(handle->ctx);
    if (handle->model) llama_model_free(handle->model);
    delete handle;
}

}  // extern "C"

#if defined(__GNUC__) || defined(__clang__)
#pragma GCC diagnostic pop
#endif
