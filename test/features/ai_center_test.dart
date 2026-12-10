import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora/app/providers/core_providers.dart';
import 'package:nexora/app/theme/nexora_theme.dart';
import 'package:nexora/features/ai_center/ai_center_screen.dart';
import 'package:nexora/features/ai_center/ai_chat_engine.dart';
import 'package:nexora/features/ai_center/ai_presets.dart';
import 'package:nexora/features/ai_center/gguf_parser.dart';
import 'package:nexora/features/ai_center/native_module_installer.dart';

import '../helpers/test_db.dart';

Uint8List _buildSyntheticGgufHeader({
  required String arch,
  required String name,
  required int fileTypeCode,
  required int ctxLen,
  required String chatTemplate,
}) {
  final out = BytesBuilder();
  void writeUint32(int v) {
    final bd = ByteData(4)..setUint32(0, v, Endian.little);
    out.add(bd.buffer.asUint8List());
  }

  void writeUint64(int v) {
    final bd = ByteData(8)..setUint64(0, v, Endian.little);
    out.add(bd.buffer.asUint8List());
  }

  void writeString(String s) {
    final bytes = utf8.encode(s);
    writeUint64(bytes.length);
    out.add(bytes);
  }

  void writeKvString(String k, String v) {
    writeString(k);
    writeUint32(8); // STRING
    writeString(v);
  }

  void writeKvUint32(String k, int v) {
    writeString(k);
    writeUint32(4); // UINT32
    writeUint32(v);
  }

  out.add('GGUF'.codeUnits);
  writeUint32(3); // GGUF v3
  writeUint64(120); // tensors
  writeUint64(5); // 5 KV pairs
  writeKvString('general.architecture', arch);
  writeKvString('general.name', name);
  writeKvUint32('general.file_type', fileTypeCode);
  writeKvUint32('$arch.context_length', ctxLen);
  writeKvString('tokenizer.chat_template', chatTemplate);
  return out.toBytes();
}

void main() {
  test('GgufParser validates GGUF v3 headers, rejects bad files, detects template & estimates RAM',
      () {
    expect(
      () => GgufParser.parseBytes(Uint8List.fromList('BAD!\x03\x00'.padRight(28).codeUnits)),
      throwsFormatException,
    );

    final bytes = _buildSyntheticGgufHeader(
      arch: 'qwen2',
      name: 'Qwen2.5-0.5B-Instruct',
      fileTypeCode: 15, // Q4_K_M
      ctxLen: 32768,
      chatTemplate: '{% for m in messages %}<|im_start|>{{m.role}}{% endfor %}',
    );
    final info = GgufParser.parseBytes(bytes, totalFileSizeBytes: 500 * 1024 * 1024);
    expect(info.version, 3);
    expect(info.tensorCount, 120);
    expect(info.architecture, 'qwen2');
    expect(info.modelName, 'Qwen2.5-0.5B-Instruct');
    expect(info.quantization, 'Q4_K_M');
    expect(info.contextLength, 32768);
    expect(info.chatTemplateKind, ChatTemplateKind.chatMl);

    final ram2k = info.estimateRamBytes(runtimeContext: 2048);
    final ram4k = info.estimateRamBytes(runtimeContext: 4096);
    expect(ram2k, greaterThan(500 * 1024 * 1024));
    expect(ram4k, greaterThan(ram2k));

    final prompt = info.chatTemplateKind.formatPrompt(
      const [(role: 'user', content: 'Hello')],
      systemPrompt: 'Be brief.',
    );
    expect(prompt, contains('<|im_start|>system\nBe brief.<|im_end|>'));
    expect(prompt, contains('<|im_start|>user\nHello<|im_end|>'));
  });

  test('AiPresetsCatalog includes all 8 cloud presets & 6 curated GGUF models',
      () {
    expect(
      AiPresetsCatalog.cloudPresets.map((p) => p.label),
      containsAll([
        'OpenAI',
        'Google Gemini',
        'Anthropic',
        'OpenRouter',
        'Groq',
        'DeepSeek',
        'Mistral',
        'Custom OpenAI-compatible',
      ]),
    );
    expect(AiPresetsCatalog.curatedModels.length, greaterThanOrEqualTo(6));

    final conv = AiConversation(
      id: 'c1',
      title: 'Test Thread',
      messages: [
        AiChatMessage(
          role: 'user',
          text: 'Hi',
          timestamp: DateTime.utc(2026, 1, 1),
        ),
      ],
      updatedAt: DateTime.utc(2026, 1, 1),
    );
    final roundtrip = AiConversation.fromJson(conv.toJson());
    expect(roundtrip.title, 'Test Thread');
    expect(roundtrip.messages.single.text, 'Hi');
  });

  testWidgets('AiCenterScreen wizard, chat & models tabs render at 320px dark/light & landscape',
      (tester) async {
    final db = createTestDatabase();
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 20));
      await tester.runAsync(() => db.close());
    });

    await tester.binding.setSurfaceSize(const Size(320, 640));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: NexoraTheme.light(),
          darkTheme: NexoraTheme.dark(),
          themeMode: ThemeMode.dark,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: const AiCenterScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Configure AI in 3 Steps'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Open Setup Wizard tab
    await tester.tap(find.text('Setup Wizard'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    expect(find.text('1. Choose Mode'), findsOneWidget);
    expect(find.text('On this device'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Open Models tab & check landscape + scroll
    await tester.tap(find.text('Models'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    await tester.binding.setSurfaceSize(const Size(800, 400));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('On-Device & External Engines'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Qwen2.5 0.5B Instruct (Q4_K_M)'),
      150,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Qwen2.5 0.5B Instruct (Q4_K_M)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('NativeModuleInstaller verifies SHA-256 and handles install/uninstall',
      () async {
    final tmpRoot = Directory.systemTemp.createTempSync('nexora_mod_pack_');
    addTearDown(() => tmpRoot.deleteSync(recursive: true));

    final sampleBin = File('${tmpRoot.path}/libnexora_llama.so')
      ..writeAsBytesSync(List<int>.generate(64, (i) => i));
    final expectedSha = await NativeModuleInstaller.computeFileSha256(sampleBin);

    final installer = NativeModuleInstaller(
      supportDirProvider: () async => tmpRoot,
    );

    // Mismatched SHA-256 must be rejected without writing to native_modules
    await expectLater(
      () => installer.installLocalFile(
        sampleBin.path,
        expectedSha256: '0' * 64,
      ),
      throwsFormatException,
    );
    expect(await installer.getInstalledPath(), isNull);

    // Valid SHA-256 installs atomically & can be removed cleanly
    final installed = await installer.installLocalFile(
      sampleBin.path,
      expectedSha256: expectedSha,
    );
    expect(installed.existsSync(), isTrue);
    expect(await installer.getInstalledPath(), installed.path);
    await installer.uninstall();
    expect(await installer.getInstalledPath(), isNull);
  });
}
