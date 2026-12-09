enum AiWizardCategory {
  onDevice('On this device', 'Offline GGUF inference via llama.cpp'),
  cloud('Cloud API', 'Optional encrypted HTTPS providers (BYO API key)'),
  myServer('My server', 'Local Ollama, LM Studio, or llama-server on LAN');

  const AiWizardCategory(this.label, this.subtitle);
  final String label;
  final String subtitle;
}

class AiCloudPreset {
  const AiCloudPreset({
    required this.id,
    required this.label,
    required this.kind,
    required this.baseUrl,
    required this.defaultModel,
    required this.fallbackModels,
    this.requiresKey = true,
  });

  final String id;
  final String label;
  final String kind; // cloud_openai | cloud_gemini | cloud_anthropic | local_ollama | local_openai
  final String baseUrl;
  final String defaultModel;
  final List<String> fallbackModels;
  final bool requiresKey;
}

class CuratedGgufModel {
  const CuratedGgufModel({
    required this.id,
    required this.name,
    required this.quantization,
    required this.sizeLabel,
    required this.expectedBytes,
    required this.estimatedRamBytes,
    required this.license,
    required this.downloadUrl,
    required this.sha256Prefix,
    this.notes = '',
  });

  final String id;
  final String name;
  final String quantization;
  final String sizeLabel;
  final int expectedBytes;
  final int estimatedRamBytes;
  final String license;
  final String downloadUrl;
  final String sha256Prefix;
  final String notes;
}

/// Official prefilled AI cloud & server presets + curated small GGUF catalog.
class AiPresetsCatalog {
  const AiPresetsCatalog._();

  static const List<AiCloudPreset> cloudPresets = [
    AiCloudPreset(
      id: 'openai',
      label: 'OpenAI',
      kind: 'cloud_openai',
      baseUrl: 'https://api.openai.com/v1',
      defaultModel: 'gpt-4o-mini',
      fallbackModels: ['gpt-4o-mini', 'gpt-4.1-mini', 'gpt-4o'],
    ),
    AiCloudPreset(
      id: 'gemini',
      label: 'Google Gemini',
      kind: 'cloud_gemini',
      baseUrl: 'https://generativelanguage.googleapis.com/v1beta',
      defaultModel: 'gemini-2.5-flash',
      fallbackModels: ['gemini-2.5-flash', 'gemini-2.5-pro', 'gemini-2.0-flash'],
    ),
    AiCloudPreset(
      id: 'anthropic',
      label: 'Anthropic',
      kind: 'cloud_anthropic',
      baseUrl: 'https://api.anthropic.com/v1',
      defaultModel: 'claude-sonnet-4-20250514',
      fallbackModels: [
        'claude-sonnet-4-20250514',
        'claude-3-5-haiku-20241022',
      ],
    ),
    AiCloudPreset(
      id: 'openrouter',
      label: 'OpenRouter',
      kind: 'cloud_openai',
      baseUrl: 'https://openrouter.ai/api/v1',
      defaultModel: 'meta-llama/llama-3.2-3b-instruct:free',
      fallbackModels: [
        'meta-llama/llama-3.2-3b-instruct:free',
        'qwen/qwen-2.5-7b-instruct:free',
      ],
    ),
    AiCloudPreset(
      id: 'groq',
      label: 'Groq',
      kind: 'cloud_openai',
      baseUrl: 'https://api.groq.com/openai/v1',
      defaultModel: 'llama-3.1-8b-instant',
      fallbackModels: [
        'llama-3.1-8b-instant',
        'llama-3.3-70b-versatile',
      ],
    ),
    AiCloudPreset(
      id: 'deepseek',
      label: 'DeepSeek',
      kind: 'cloud_openai',
      baseUrl: 'https://api.deepseek.com/v1',
      defaultModel: 'deepseek-chat',
      fallbackModels: ['deepseek-chat', 'deepseek-reasoner'],
    ),
    AiCloudPreset(
      id: 'mistral',
      label: 'Mistral',
      kind: 'cloud_openai',
      baseUrl: 'https://api.mistral.ai/v1',
      defaultModel: 'mistral-small-latest',
      fallbackModels: ['mistral-small-latest', 'mistral-large-latest'],
    ),
    AiCloudPreset(
      id: 'custom_openai',
      label: 'Custom OpenAI-compatible',
      kind: 'cloud_openai',
      baseUrl: 'https://',
      defaultModel: '',
      fallbackModels: [],
    ),
  ];

  static const List<AiCloudPreset> serverPresets = [
    AiCloudPreset(
      id: 'ollama',
      label: 'Ollama',
      kind: 'local_ollama',
      baseUrl: 'http://127.0.0.1:11434',
      defaultModel: 'llama3.2',
      fallbackModels: ['llama3.2', 'qwen2.5:1.5b', 'gemma2:2b'],
      requiresKey: false,
    ),
    AiCloudPreset(
      id: 'lm_studio',
      label: 'LM Studio',
      kind: 'local_openai',
      baseUrl: 'http://127.0.0.1:1234/v1',
      defaultModel: 'local-model',
      fallbackModels: ['local-model'],
      requiresKey: false,
    ),
    AiCloudPreset(
      id: 'llama_server',
      label: 'llama.cpp server',
      kind: 'local_openai',
      baseUrl: 'http://127.0.0.1:8080/v1',
      defaultModel: 'local-gguf',
      fallbackModels: ['local-gguf'],
      requiresKey: false,
    ),
  ];

  static const List<CuratedGgufModel> curatedModels = [
    CuratedGgufModel(
      id: 'qwen25_05b',
      name: 'Qwen2.5 0.5B Instruct',
      quantization: 'Q4_K_M',
      sizeLabel: '~491 MB',
      expectedBytes: 491 * 1024 * 1024,
      estimatedRamBytes: 1050 * 1024 * 1024,
      license: 'Apache-2.0',
      downloadUrl:
          'https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF/resolve/main/qwen2.5-0.5b-instruct-q4_k_m.gguf',
      sha256Prefix: '',
      notes: 'Fastest entry model; fits comfortably on 4 GB+ RAM phones.',
    ),
    CuratedGgufModel(
      id: 'qwen25_15b',
      name: 'Qwen2.5 1.5B Instruct',
      quantization: 'Q4_K_M',
      sizeLabel: '~1.12 GB',
      expectedBytes: 1120 * 1024 * 1024,
      estimatedRamBytes: 1900 * 1024 * 1024,
      license: 'Apache-2.0',
      downloadUrl:
          'https://huggingface.co/Qwen/Qwen2.5-1.5B-Instruct-GGUF/resolve/main/qwen2.5-1.5b-instruct-q4_k_m.gguf',
      sha256Prefix: '',
      notes: 'Balanced quality/speed on 6 GB+ RAM devices.',
    ),
    CuratedGgufModel(
      id: 'llama32_1b',
      name: 'Llama 3.2 1B Instruct',
      quantization: 'Q4_K_M',
      sizeLabel: '~808 MB',
      expectedBytes: 808 * 1024 * 1024,
      estimatedRamBytes: 1500 * 1024 * 1024,
      license: 'Llama 3.2 Community',
      downloadUrl:
          'https://huggingface.co/bartowski/Llama-3.2-1B-Instruct-GGUF/resolve/main/Llama-3.2-1B-Instruct-Q4_K_M.gguf',
      sha256Prefix: '',
      notes: 'Lightweight Meta 1B conversational model.',
    ),
    CuratedGgufModel(
      id: 'llama32_3b',
      name: 'Llama 3.2 3B Instruct',
      quantization: 'Q4_K_M',
      sizeLabel: '~2.02 GB',
      expectedBytes: 2020 * 1024 * 1024,
      estimatedRamBytes: 3100 * 1024 * 1024,
      license: 'Llama 3.2 Community',
      downloadUrl:
          'https://huggingface.co/bartowski/Llama-3.2-3B-Instruct-GGUF/resolve/main/Llama-3.2-3B-Instruct-Q4_K_M.gguf',
      sha256Prefix: '',
      notes: 'Requires 6–8 GB+ device RAM; slower tokens/sec on mid-range CPUs.',
    ),
    CuratedGgufModel(
      id: 'gemma2_2b',
      name: 'Gemma 2 2B Instruct',
      quantization: 'Q4_K_M',
      sizeLabel: '~1.71 GB',
      expectedBytes: 1710 * 1024 * 1024,
      estimatedRamBytes: 2700 * 1024 * 1024,
      license: 'Gemma Terms of Use',
      downloadUrl:
          'https://huggingface.co/bartowski/gemma-2-2b-it-GGUF/resolve/main/gemma-2-2b-it-Q4_K_M.gguf',
      sha256Prefix: '',
      notes: 'Strong reasoning for 2B size; needs ~2.7 GB free RAM.',
    ),
    CuratedGgufModel(
      id: 'phi3_mini',
      name: 'Phi-3 Mini 3.8B Instruct',
      quantization: 'Q4_K_M',
      sizeLabel: '~2.39 GB',
      expectedBytes: 2390 * 1024 * 1024,
      estimatedRamBytes: 3600 * 1024 * 1024,
      license: 'MIT',
      downloadUrl:
          'https://huggingface.co/microsoft/Phi-3-mini-4k-instruct-gguf/resolve/main/Phi-3-mini-4k-instruct-q4.gguf',
      sha256Prefix: '',
      notes: 'Recommended for 8 GB+ RAM devices.',
    ),
  ];
}
