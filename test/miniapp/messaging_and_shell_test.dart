import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora/app/providers/core_providers.dart';
import 'package:nexora/app/theme/nexora_theme.dart';
import 'package:nexora/core/miniapp_installer/miniapp_manifest.dart';
import 'package:nexora/core/miniapp_registry/miniapp_registry_service.dart';
import 'package:nexora/core/miniapp_runtime/miniapp_navigation_policy.dart';
import 'package:nexora/core/miniapp_runtime/miniapp_shell_settings.dart';
import 'package:nexora/features/communication/communication_screen.dart';

import '../helpers/test_db.dart';

void main() {
  test('WhatsApp & Telegram webapp manifests, Desktop UA, and built packages are valid and synchronized',
      () {
    expect(File('assets/miniapps/whatsapp-web.nexora').existsSync(), isFalse);
    expect(File('assets/miniapps/telegram-web.nexora').existsSync(), isFalse);

    final waRaw = File('nexora-miniapps/apps/whatsapp-web/manifest.json')
        .readAsStringSync();
    final wa = MiniAppManifest.parseJson(waRaw);
    expect(wa.id, 'com.nexora.miniapp.whatsapp');
    expect(wa.type, MiniAppType.webapp);
    expect(wa.startUrl, 'https://web.whatsapp.com/');
    expect(wa.userAgent, MiniAppUserAgentMode.desktop);
    expect(wa.exposeBridge, isFalse);
    expect(wa.injectCssFiles, ['css/whatsapp-shell.css']);

    final tgRaw = File('nexora-miniapps/apps/telegram-web/manifest.json')
        .readAsStringSync();
    final tg = MiniAppManifest.parseJson(tgRaw);
    expect(tg.id, 'com.nexora.miniapp.telegram');
    expect(tg.type, MiniAppType.webapp);
    expect(tg.startUrl, 'https://web.telegram.org/k/');
    expect(tg.userAgent, MiniAppUserAgentMode.mobile);
    expect(tg.exposeBridge, isFalse);
    expect(tg.injectCssFiles, ['css/telegram-shell.css']);

    final desktopUa = NexoraUserAgents.buildDesktopChromeUserAgent(
      'Mozilla/5.0 (Linux; Android 15; TECNO KI8) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Version/4.0 Chrome/160.0.8195.6 Mobile Safari/537.36',
    );
    expect(desktopUa, contains('X11; Linux x86_64'));
    expect(desktopUa, contains('Chrome/160.0.8195.6'));
    expect(desktopUa, isNot(contains('; wv')));
    expect(desktopUa, isNot(contains('Mobile')));

    // Verify registry SHA-256 and packageSizeBytes match built .nexora packages
    final db = createTestDatabase();
    addTearDown(db.close);
    final regRaw = File('nexora-miniapps/registry/apps.json').readAsStringSync();
    final entries = MiniAppRegistryService(database: db)
        .parseAndValidateRegistry(regRaw);

    for (final spec in [
      ('com.nexora.miniapp.whatsapp', 'nexora-miniapps/apps/whatsapp-web/whatsapp-web.nexora', '1.1.2'),
      ('com.nexora.miniapp.telegram', 'nexora-miniapps/apps/telegram-web/telegram-web.nexora', '1.1.0'),
    ]) {
      final bytes = File(spec.$2).readAsBytesSync();
      final actualSha = sha256.convert(bytes).toString();
      final entry = entries.firstWhere((e) => e.id == spec.$1);
      expect(entry.sha256, actualSha);
      expect(entry.packageSizeBytes, bytes.length);
      expect(entry.version, spec.$3);
    }

    // Navigation isolation & custom scheme blocking
    expect(
      MiniAppNavigationPolicy.evaluateNavigation(
        manifest: wa,
        uri: Uri.parse('https://mmg.whatsapp.net/media/1'),
      ),
      MiniAppNavDecision.allowInWebView,
    );
    expect(
      MiniAppNavigationPolicy.evaluateNavigation(
        manifest: wa,
        uri: Uri.parse('whatsapp://send?text=hi'),
      ),
      MiniAppNavDecision.blockCustomScheme,
    );
    expect(
      MiniAppNavigationPolicy.evaluateNavigation(
        manifest: tg,
        uri: Uri.parse('https://t.me/nexora'),
      ),
      MiniAppNavDecision.allowInWebView,
    );
    expect(
      MiniAppNavigationPolicy.evaluateNavigation(
        manifest: tg,
        uri: Uri.parse('tg://resolve?domain=nexora'),
      ),
      MiniAppNavDecision.blockCustomScheme,
    );
    expect(
      MiniAppNavigationPolicy.isBridgeOriginAllowed(
        manifest: wa,
        currentPageUrl: 'https://web.whatsapp.com/',
      ),
      isFalse,
    );
    expect(jsonDecode(waRaw)['bridge'], isFalse);
  });

  test('Download filename parser & shell theme enums work across edge cases', () {
    expect(
      extractDownloadFileName(
        url: 'blob:https://web.whatsapp.com/abc',
        contentDisposition: "attachment; filename*=UTF-8''my%20report.pdf",
      ),
      'my_report.pdf',
    );
    expect(
      extractDownloadFileName(
        url: 'blob:https://web.telegram.org/xyz',
        contentDisposition: 'inline; filename="voice-note.ogg"',
      ),
      'voice-note.ogg',
    );
    expect(
      extractDownloadFileName(
        url: 'blob:https://web.whatsapp.com/123',
        mimetype: 'image/webp',
      ),
      endsWith('.webp'),
    );
    expect(
      MiniAppShellAppearance.parse('liquidGlass'),
      MiniAppShellAppearance.liquidGlass,
    );
    expect(
      MiniAppPerformanceMode.parse('batterySaver'),
      MiniAppPerformanceMode.batterySaver,
    );
  });

  testWidgets('Liquid Glass shell uses bounded BackdropFilter and falls back when low-power/reduce-motion is set',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: NexoraShellGlassContainer(
            appearance: MiniAppShellAppearance.liquidGlass,
            useLightweightFallback: false,
            child: Text('NEXORA'),
          ),
        ),
      ),
    );
    expect(find.byType(BackdropFilter), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: NexoraShellGlassContainer(
            appearance: MiniAppShellAppearance.liquidGlass,
            useLightweightFallback: true,
            child: Text('NEXORA'),
          ),
        ),
      ),
    );
    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.text('NEXORA'), findsOneWidget);
  });

  testWidgets('CommunicationScreen renders WhatsApp Web & Telegram Web shortcuts cleanly at 320px/1.3x',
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
          theme: NexoraTheme.dark(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: const CommunicationScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Open WhatsApp Web'), findsOneWidget);
    expect(find.text('Open Telegram Web'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
