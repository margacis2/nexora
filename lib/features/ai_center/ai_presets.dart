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
    this.author = '',
    this.repoUrl = '',
    this.architecture = 'transformer',
    this.parameterCount = '',
    this.contextLength = 4096,
    this.category = 'general',
    this.format = 'gguf',
    this.isAbliterated = false,
    this.knownLimitations = '',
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
  final String author;
  final String repoUrl;
  final String architecture;
  final String parameterCount;
  final int contextLength;
  final String category;
  final String format;
  final bool isAbliterated;
  final String knownLimitations;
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
      author: 'Qwen',
      repoUrl: 'https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF',
      architecture: 'qwen2',
      parameterCount: '0.5B',
      contextLength: 32768,
      category: 'general',
      quantization: 'Q4_K_M',
      sizeLabel: '~469 MB',
      expectedBytes: 491400032,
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
      author: 'Qwen',
      repoUrl: 'https://huggingface.co/Qwen/Qwen2.5-1.5B-Instruct-GGUF',
      architecture: 'qwen2',
      parameterCount: '1.5B',
      contextLength: 32768,
      category: 'general',
      quantization: 'Q4_K_M',
      sizeLabel: '~1.04 GB',
      expectedBytes: 1117320736,
      estimatedRamBytes: 1900 * 1024 * 1024,
      license: 'Apache-2.0',
      downloadUrl:
          'https://huggingface.co/Qwen/Qwen2.5-1.5B-Instruct-GGUF/resolve/main/qwen2.5-1.5b-instruct-q4_k_m.gguf',
      sha256Prefix: '',
      notes: 'Balanced quality/speed on 6 GB+ RAM devices.',
    ),
    CuratedGgufModel(
      id: 'qwen25_coder_15b',
      name: 'Qwen2.5-Coder 1.5B Instruct',
      author: 'Qwen',
      repoUrl: 'https://huggingface.co/Qwen/Qwen2.5-Coder-1.5B-Instruct-GGUF',
      architecture: 'qwen2',
      parameterCount: '1.5B',
      contextLength: 32768,
      category: 'coding',
      quantization: 'Q4_K_M',
      sizeLabel: '~1.04 GB',
      expectedBytes: 1117320768,
      estimatedRamBytes: 1900 * 1024 * 1024,
      license: 'Apache-2.0',
      downloadUrl:
          'https://huggingface.co/Qwen/Qwen2.5-Coder-1.5B-Instruct-GGUF/resolve/main/qwen2.5-coder-1.5b-instruct-q4_k_m.gguf',
      sha256Prefix: '',
      notes: 'Specialized offline coding assistant for 6 GB+ RAM devices.',
    ),
    CuratedGgufModel(
      id: 'deepseek_r1_15b',
      name: 'DeepSeek-R1 Distill Qwen 1.5B',
      author: 'bartowski / DeepSeek',
      repoUrl:
          'https://huggingface.co/bartowski/DeepSeek-R1-Distill-Qwen-1.5B-GGUF',
      architecture: 'qwen2',
      parameterCount: '1.5B',
      contextLength: 32768,
      category: 'reasoning',
      quantization: 'Q4_K_M',
      sizeLabel: '~1.04 GB',
      expectedBytes: 1117320800,
      estimatedRamBytes: 1950 * 1024 * 1024,
      license: 'MIT',
      downloadUrl:
          'https://huggingface.co/bartowski/DeepSeek-R1-Distill-Qwen-1.5B-GGUF/resolve/main/DeepSeek-R1-Distill-Qwen-1.5B-Q4_K_M.gguf',
      sha256Prefix: '',
      notes: 'Compact chain-of-thought reasoning & math model.',
    ),
    CuratedGgufModel(
      id: 'llama32_1b',
      name: 'Llama 3.2 1B Instruct',
      author: 'bartowski / Meta',
      repoUrl: 'https://huggingface.co/bartowski/Llama-3.2-1B-Instruct-GGUF',
      architecture: 'llama',
      parameterCount: '1B',
      contextLength: 8192,
      category: 'general',
      quantization: 'Q4_K_M',
      sizeLabel: '~770 MB',
      expectedBytes: 807694464,
      estimatedRamBytes: 1500 * 1024 * 1024,
      license: 'Llama 3.2 Community',
      downloadUrl:
          'https://huggingface.co/bartowski/Llama-3.2-1B-Instruct-GGUF/resolve/main/Llama-3.2-1B-Instruct-Q4_K_M.gguf',
      sha256Prefix: '',
      notes: 'Lightweight Meta 1B conversational model.',
    ),
    CuratedGgufModel(
      id: 'qwen25_05b_abliterated',
      name: 'Qwen2.5 0.5B Instruct (Abliterated)',
      author: 'mradermacher / Qwen',
      repoUrl:
          'https://huggingface.co/mradermacher/Qwen2.5-0.5B-Instruct-abliterated-GGUF',
      architecture: 'qwen2',
      parameterCount: '0.5B',
      contextLength: 32768,
      category: 'abliterated',
      isAbliterated: true,
      quantization: 'Q4_K_M',
      sizeLabel: '~379 MB',
      expectedBytes: 397808512,
      estimatedRamBytes: 900 * 1024 * 1024,
      license: 'Apache-2.0',
      downloadUrl:
          'https://huggingface.co/mradermacher/Qwen2.5-0.5B-Instruct-abliterated-GGUF/resolve/main/Qwen2.5-0.5B-Instruct-abliterated.Q4_K_M.gguf',
      sha256Prefix: '',
      notes: 'Ultra-light abliterated chat model for <=4 GB RAM/VRAM devices.',
      knownLimitations:
          '0.5B parameter model; best for short tasks and constrained hardware.',
    ),
    CuratedGgufModel(
      id: 'qwen25_coder_05b_abliterated',
      name: 'Qwen2.5-Coder 0.5B (Abliterated)',
      author: 'bartowski / Qwen',
      repoUrl:
          'https://huggingface.co/bartowski/Qwen2.5-Coder-0.5B-Instruct-abliterated-GGUF',
      architecture: 'qwen2',
      parameterCount: '0.5B',
      contextLength: 32768,
      category: 'abliterated',
      isAbliterated: true,
      quantization: 'Q4_0',
      sizeLabel: '~337 MB',
      expectedBytes: 352972576,
      estimatedRamBytes: 850 * 1024 * 1024,
      license: 'Apache-2.0',
      downloadUrl:
          'https://huggingface.co/bartowski/Qwen2.5-Coder-0.5B-Instruct-abliterated-GGUF/resolve/main/Qwen2.5-Coder-0.5B-Instruct-abliterated-Q4_0.gguf',
      sha256Prefix: '',
      notes: 'Smallest abliterated coding assistant (~337 MB, <=4 GB RAM/VRAM).',
      knownLimitations:
          '0.5B coding model; verify generated code before running.',
    ),
    CuratedGgufModel(
      id: 'josiefied_qwen25_05b_abliterated',
      name: 'Josiefied Qwen2.5 0.5B (Abliterated)',
      author: 'Goekdeniz-Guelmez',
      repoUrl:
          'https://huggingface.co/Goekdeniz-Guelmez/Josiefied-Qwen2.5-0.5B-Instruct-abliterated-v1-gguf',
      architecture: 'qwen2',
      parameterCount: '0.5B',
      contextLength: 32768,
      category: 'abliterated',
      isAbliterated: true,
      quantization: 'Q4_0',
      sizeLabel: '~409 MB',
      expectedBytes: 428732288,
      estimatedRamBytes: 950 * 1024 * 1024,
      license: 'Apache-2.0',
      downloadUrl:
          'https://huggingface.co/Goekdeniz-Guelmez/Josiefied-Qwen2.5-0.5B-Instruct-abliterated-v1-gguf/resolve/main/josiefied-qwen2.5-0.5b-instruct-abliterated-v1.Q4_0.gguf',
      sha256Prefix: '',
      notes: 'Community Josiefied abliterated 0.5B model for 4 GB RAM/VRAM.',
      knownLimitations:
          '0.5B fine-tune; not guaranteed unrestricted.',
    ),
    CuratedGgufModel(
      id: 'qwen25_15b_abliterated',
      name: 'Qwen2.5 1.5B Instruct (Abliterated)',
      author: 'mradermacher / Qwen',
      repoUrl:
          'https://huggingface.co/mradermacher/Qwen2.5-1.5B-Instruct-abliterated-GGUF',
      architecture: 'qwen2',
      parameterCount: '1.5B',
      contextLength: 32768,
      category: 'abliterated',
      isAbliterated: true,
      quantization: 'Q4_K_M',
      sizeLabel: '~940 MB',
      expectedBytes: 986049088,
      estimatedRamBytes: 1850 * 1024 * 1024,
      license: 'Apache-2.0',
      downloadUrl:
          'https://huggingface.co/mradermacher/Qwen2.5-1.5B-Instruct-abliterated-GGUF/resolve/main/Qwen2.5-1.5B-Instruct-abliterated.Q4_K_M.gguf',
      sha256Prefix: '',
      notes:
          'Community abliterated fine-tune; configure your own transparent system prompt.',
      knownLimitations:
          'Community fine-tune may still refuse or hallucinate; not guaranteed unrestricted.',
    ),
    CuratedGgufModel(
      id: 'qwen25_coder_15b_abliterated',
      name: 'Qwen2.5-Coder 1.5B (Abliterated)',
      author: 'bartowski / Qwen',
      repoUrl:
          'https://huggingface.co/bartowski/Qwen2.5-Coder-1.5B-Instruct-abliterated-GGUF',
      architecture: 'qwen2',
      parameterCount: '1.5B',
      contextLength: 32768,
      category: 'abliterated',
      isAbliterated: true,
      quantization: 'Q4_K_M',
      sizeLabel: '~1.04 GB',
      expectedBytes: 1117321696,
      estimatedRamBytes: 1900 * 1024 * 1024,
      license: 'Apache-2.0',
      downloadUrl:
          'https://huggingface.co/bartowski/Qwen2.5-Coder-1.5B-Instruct-abliterated-GGUF/resolve/main/Qwen2.5-Coder-1.5B-Instruct-abliterated-Q4_K_M.gguf',
      sha256Prefix: '',
      notes: 'Less-restrictive community coding fine-tune.',
      knownLimitations:
          'Small 1.5B coding model; verify generated code before running.',
    ),
  ];
}
