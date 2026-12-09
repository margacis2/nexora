import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

enum ChatTemplateKind {
  chatMl('ChatML (<|im_start|>)'),
  llama3('Llama-3 (<|start_header_id|>)'),
  gemma('Gemma (<start_of_turn>)'),
  phi3('Phi-3 (<|user|>)'),
  llama2Mistral('Llama-2 / Mistral ([INST])'),
  alpaca('Alpaca (### Instruction:)');

  const ChatTemplateKind(this.label);
  final String label;

  /// Formats conversation messages into a raw prompt using the detected template.
  String formatPrompt(
    List<({String role, String content})> messages, {
    String systemPrompt = '',
  }) {
    final sys = systemPrompt.trim();
    switch (this) {
      case ChatTemplateKind.chatMl:
        final b = StringBuffer();
        if (sys.isNotEmpty) {
          b.write('<|im_start|>system\n$sys<|im_end|>\n');
        }
        for (final m in messages) {
          b.write('<|im_start|>${m.role}\n${m.content}<|im_end|>\n');
        }
        b.write('<|im_start|>assistant\n');
        return b.toString();

      case ChatTemplateKind.llama3:
        final b = StringBuffer('<|begin_of_text|>');
        if (sys.isNotEmpty) {
          b.write('<|start_header_id|>system<|end_header_id|>\n\n$sys<|eot_id|>');
        }
        for (final m in messages) {
          b.write(
            '<|start_header_id|>${m.role}<|end_header_id|>\n\n${m.content}<|eot_id|>',
          );
        }
        b.write('<|start_header_id|>assistant<|end_header_id|>\n\n');
        return b.toString();

      case ChatTemplateKind.gemma:
        final b = StringBuffer();
        var prependedSys = sys;
        for (final m in messages) {
          final gemmaRole = m.role == 'assistant' ? 'model' : 'user';
          final text = (prependedSys.isNotEmpty && gemmaRole == 'user')
              ? '$prependedSys\n\n${m.content}'
              : m.content;
          if (gemmaRole == 'user') prependedSys = '';
          b.write('<start_of_turn>$gemmaRole\n$text<end_of_turn>\n');
        }
        b.write('<start_of_turn>model\n');
        return b.toString();

      case ChatTemplateKind.phi3:
        final b = StringBuffer();
        if (sys.isNotEmpty) b.write('<|system|>\n$sys<|end|>\n');
        for (final m in messages) {
          final tag = m.role == 'assistant' ? '<|assistant|>' : '<|user|>';
          b.write('$tag\n${m.content}<|end|>\n');
        }
        b.write('<|assistant|>\n');
        return b.toString();

      case ChatTemplateKind.llama2Mistral:
        final b = StringBuffer();
        var pendingSys = sys.isNotEmpty ? '<<SYS>>\n$sys\n<</SYS>>\n\n' : '';
        for (final m in messages) {
          if (m.role == 'user') {
            b.write('[INST] $pendingSys${m.content} [/INST] ');
            pendingSys = '';
          } else {
            b.write('${m.content} </s>');
          }
        }
        return b.toString();

      case ChatTemplateKind.alpaca:
        final b = StringBuffer();
        if (sys.isNotEmpty) b.write('$sys\n\n');
        for (final m in messages) {
          if (m.role == 'user') {
            b.write('### Instruction:\n${m.content}\n\n');
          } else {
            b.write('### Response:\n${m.content}\n\n');
          }
        }
        b.write('### Response:\n');
        return b.toString();
    }
  }
}

class GgufHeaderInfo {
  const GgufHeaderInfo({
    required this.version,
    required this.tensorCount,
    required this.kvCount,
    required this.fileSizeBytes,
    this.architecture = 'llama',
    this.modelName = '',
    this.quantization = 'unknown',
    this.contextLength = 2048,
    this.chatTemplateKind = ChatTemplateKind.chatMl,
    this.rawChatTemplate,
  });

  final int version;
  final int tensorCount;
  final int kvCount;
  final int fileSizeBytes;
  final String architecture;
  final String modelName;
  final String quantization;
  final int contextLength;
  final ChatTemplateKind chatTemplateKind;
  final String? rawChatTemplate;

  int estimateRamBytes({int runtimeContext = 2048}) {
    // Model weights mapped in memory + KV cache scaled by context + llama runtime
    final weights = (fileSizeBytes * 1.15).round();
    final kvOverhead = ((runtimeContext / 2048) * 160 * 1024 * 1024).round();
    const baseRuntime = 240 * 1024 * 1024;
    return weights + kvOverhead + baseRuntime;
  }

  static ChatTemplateKind detectChatTemplate({
    String? rawTemplate,
    String? architecture,
    String? modelName,
  }) {
    final tpl = rawTemplate ?? '';
    if (tpl.contains('<|im_start|>')) return ChatTemplateKind.chatMl;
    if (tpl.contains('<|start_header_id|>')) return ChatTemplateKind.llama3;
    if (tpl.contains('<start_of_turn>')) return ChatTemplateKind.gemma;
    if (tpl.contains('<|user|>') && tpl.contains('<|end|>')) {
      return ChatTemplateKind.phi3;
    }
    if (tpl.contains('[INST]')) return ChatTemplateKind.llama2Mistral;

    final hint = '${architecture ?? ''} ${modelName ?? ''}'.toLowerCase();
    if (hint.contains('gemma')) return ChatTemplateKind.gemma;
    if (hint.contains('phi3') || hint.contains('phi-3')) {
      return ChatTemplateKind.phi3;
    }
    if (hint.contains('llama-3') || hint.contains('llama3')) {
      return ChatTemplateKind.llama3;
    }
    if (hint.contains('mistral')) return ChatTemplateKind.llama2Mistral;
    return ChatTemplateKind.chatMl;
  }
}

/// Validates GGUF magic headers and parses metadata key-value pairs cleanly
/// without loading multi-GB tensor weights into memory.
class GgufParser {
  const GgufParser._();

  static const _magic = [0x47, 0x47, 0x55, 0x46]; // "GGUF"

  static Future<GgufHeaderInfo> inspectFile(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw FileSystemException('GGUF file does not exist', filePath);
    }
    final size = await file.length();
    if (size < 24) {
      throw const FormatException('File is too small to be a valid GGUF model.');
    }
    final readLen = math.min(size, 512 * 1024);
    final raf = await file.open();
    try {
      final headerBytes = await raf.read(readLen);
      return parseBytes(headerBytes, totalFileSizeBytes: size, fileName: filePath);
    } finally {
      await raf.close();
    }
  }

  static GgufHeaderInfo parseBytes(
    Uint8List bytes, {
    int? totalFileSizeBytes,
    String? fileName,
  }) {
    if (bytes.length < 24) {
      throw const FormatException('Truncated GGUF header (< 24 bytes).');
    }
    for (var i = 0; i < 4; i++) {
      if (bytes[i] != _magic[i]) {
        throw const FormatException(
          'Invalid GGUF magic bytes — expected "GGUF".',
        );
      }
    }

    final reader = _GgufByteReader(bytes);
    reader.offset = 4;
    final version = reader.readUint32();
    if (version < 1 || version > 3) {
      throw FormatException('Unsupported GGUF format version: $version');
    }

    final tensorCount = reader.readUint64();
    final kvCount = reader.readUint64();

    String arch = 'llama';
    String name = '';
    int? fileTypeCode;
    int? ctxLen;
    String? chatTemplate;

    final maxToParse = math.min(kvCount, 256);
    for (var i = 0; i < maxToParse && reader.hasBytes(12); i++) {
      final key = reader.readString();
      if (key == null || !reader.hasBytes(4)) break;
      final valueType = reader.readUint32();
      final val = reader.readValue(valueType);
      if (val == _GgufParseAbort.truncated) break;

      if (key == 'general.architecture' && val is String) {
        arch = val;
      } else if (key == 'general.name' && val is String) {
        name = val;
      } else if (key == 'general.file_type' && val is int) {
        fileTypeCode = val;
      } else if (key == 'tokenizer.chat_template' && val is String) {
        chatTemplate = val;
      } else if (key.endsWith('.context_length') && val is int) {
        ctxLen = val;
      }
    }

    final quant = _mapFileType(fileTypeCode) ??
        _inferQuantFromName(fileName ?? name);
    final detectedTemplate = GgufHeaderInfo.detectChatTemplate(
      rawTemplate: chatTemplate,
      architecture: arch,
      modelName: name.isNotEmpty ? name : fileName,
    );

    return GgufHeaderInfo(
      version: version,
      tensorCount: tensorCount,
      kvCount: kvCount,
      fileSizeBytes: totalFileSizeBytes ?? bytes.length,
      architecture: arch,
      modelName: name,
      quantization: quant,
      contextLength: ctxLen ?? 2048,
      chatTemplateKind: detectedTemplate,
      rawChatTemplate: chatTemplate,
    );
  }

  static String? _mapFileType(int? code) => switch (code) {
        0 => 'F32',
        1 => 'F16',
        2 => 'Q4_0',
        3 => 'Q4_1',
        7 => 'Q8_0',
        10 => 'Q2_K',
        11 => 'Q3_K_S',
        12 => 'Q3_K_M',
        14 => 'Q4_K_S',
        15 => 'Q4_K_M',
        16 => 'Q5_K_S',
        17 => 'Q5_K_M',
        18 => 'Q6_K',
        19 => 'IQ2_XXS',
        _ => null,
      };

  static String _inferQuantFromName(String s) {
    final m = RegExp(
      r'(Q\d+_[A-Z0-9_]+|F16|F32|IQ\d+_[A-Z]+)',
      caseSensitive: false,
    ).firstMatch(s);
    return m?.group(0)?.toUpperCase() ?? 'Q4_K_M';
  }
}

enum _GgufParseAbort { truncated }

class _GgufByteReader {
  _GgufByteReader(this.bytes) : bd = ByteData.sublistView(bytes);
  final Uint8List bytes;
  final ByteData bd;
  int offset = 0;

  bool hasBytes(int count) => offset + count <= bytes.length;

  int readUint8() => bytes[offset++];
  int readInt8() => bd.getInt8(offset++);
  int readUint16() {
    final v = bd.getUint16(offset, Endian.little);
    offset += 2;
    return v;
  }

  int readInt16() {
    final v = bd.getInt16(offset, Endian.little);
    offset += 2;
    return v;
  }

  int readUint32() {
    final v = bd.getUint32(offset, Endian.little);
    offset += 4;
    return v;
  }

  int readInt32() {
    final v = bd.getInt32(offset, Endian.little);
    offset += 4;
    return v;
  }

  int readUint64() {
    final lo = bd.getUint32(offset, Endian.little);
    final hi = bd.getUint32(offset + 4, Endian.little);
    offset += 8;
    return (hi * 4294967296) + lo;
  }

  double readFloat32() {
    final v = bd.getFloat32(offset, Endian.little);
    offset += 4;
    return v;
  }

  double readFloat64() {
    final v = bd.getFloat64(offset, Endian.little);
    offset += 8;
    return v;
  }

  String? readString() {
    if (!hasBytes(8)) return null;
    final len = readUint64();
    if (len < 0 || !hasBytes(len)) {
      if (len > 262144) {
        offset = bytes.length;
      }
      return null;
    }
    final slice = bytes.sublist(offset, offset + len);
    offset += len;
    return utf8.decode(slice, allowMalformed: true);
  }

  Object? readValue(int valueType) {
    switch (valueType) {
      case 0: // UINT8
        return hasBytes(1) ? readUint8() : _GgufParseAbort.truncated;
      case 1: // INT8
        return hasBytes(1) ? readInt8() : _GgufParseAbort.truncated;
      case 2: // UINT16
        return hasBytes(2) ? readUint16() : _GgufParseAbort.truncated;
      case 3: // INT16
        return hasBytes(2) ? readInt16() : _GgufParseAbort.truncated;
      case 4: // UINT32
        return hasBytes(4) ? readUint32() : _GgufParseAbort.truncated;
      case 5: // INT32
        return hasBytes(4) ? readInt32() : _GgufParseAbort.truncated;
      case 6: // FLOAT32
        return hasBytes(4) ? readFloat32() : _GgufParseAbort.truncated;
      case 7: // BOOL
        return hasBytes(1) ? (readUint8() != 0) : _GgufParseAbort.truncated;
      case 8: // STRING
        return readString() ?? _GgufParseAbort.truncated;
      case 9: // ARRAY
        if (!hasBytes(12)) return _GgufParseAbort.truncated;
        final elemType = readUint32();
        final count = readUint64();
        final limit = math.min(count, 256);
        for (var i = 0; i < count; i++) {
          final res = readValue(elemType);
          if (res == _GgufParseAbort.truncated) return _GgufParseAbort.truncated;
          if (i >= limit && elemType != 8) {
            final elemWidth = _fixedWidth(elemType);
            if (elemWidth > 0) {
              final rem = (count - 1 - i) * elemWidth;
              if (!hasBytes(rem)) return _GgufParseAbort.truncated;
              offset += rem;
              break;
            }
          }
        }
        return const <Object>[];
      case 10: // UINT64
        return hasBytes(8) ? readUint64() : _GgufParseAbort.truncated;
      case 11: // INT64
        return hasBytes(8) ? readUint64() : _GgufParseAbort.truncated;
      case 12: // FLOAT64
        return hasBytes(8) ? readFloat64() : _GgufParseAbort.truncated;
      default:
        return _GgufParseAbort.truncated;
    }
  }

  int _fixedWidth(int t) => switch (t) {
        0 || 1 || 7 => 1,
        2 || 3 => 2,
        4 || 5 || 6 => 4,
        10 || 11 || 12 => 8,
        _ => 0,
      };
}
