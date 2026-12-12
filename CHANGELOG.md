# Changelog

## 2026-12-12 — AI Center Complete Upgrade
- **Native GGUF Runtime Fix:** Added `native/llama_bridge/prebuilt` to `android/app/build.gradle.kts` `jniLibs.srcDirs` so `lib/arm64-v8a/libnexora_llama.so` (`6,931,472` B, `6/6` symbols verified) is packaged in `app-arm64-v8a-release.apk` (`33.4 MB`) and loads offline without external downloads.
- **5-Tab AI Center Redesign:** Rebuilt `AiCenterScreen` into **Chat**, **Models**, **Image**, **Video**, and **Connections** tabs using NEXORA Material 3 components.
- **Unified Provider Selector & Termux:** Added `On device` / `My server` / `Cloud API` switching without losing chat history, Android Termux setup guide + loopback/LAN/tunnel diagnostics (`ai_server_manager.dart`), and unencrypted remote HTTP warnings.
- **Model Library, Import & Compatibility:** Added verified Hugging Face GGUF entries (including Coding, Reasoning, and Abliterated), `.gguf`/`.onnx` import with SHA-256 & executable blocking (`ai_models_catalog.dart`), and `Supported` / `Experimental` / `Not supported` checks (including `GGUF_v3` support).
- **Image & Video Generation:** Added `ai_media_engine.dart` and `ai_media_tabs.dart` for SD WebUI, ComfyUI, Cloud Image API, and Custom/ComfyUI Video APIs with honest on-device capability checks and persistent generation history.
- **Page-Aware PDF RAG:** Added `pdf_rag_engine.dart` with FlateDecode stream decompression, per-page text extraction, scanned-PDF detection, BM25 retrieval, `[filename, p. N]` citations, and Cloud upload consent dialog.
