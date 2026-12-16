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
import 'package:nexora/core/miniapp_runtime/miniapp_floating_control.dart';
import 'package:nexora/core/miniapp_runtime/miniapp_navigation_policy.dart';
import 'package:nexora/core/miniapp_runtime/miniapp_session_manager.dart';
import 'package:nexora/core/miniapp_runtime/miniapp_shell_settings.dart';
import 'package:nexora/features/communication/communication_screen.dart';

import '../helpers/test_db.dart';

void main() {
  test('WhatsApp & Telegram webapp manifests, Tablet/Mobile UA, no 0.56 zoom CSS, and packages stay synchronized',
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
    final waCss = File('nexora-miniapps/apps/whatsapp-web/css/whatsapp-shell.css')
        .readAsStringSync();
    expect(waCss, isNot(contains('0.56')));
    expect(waCss, isNot(contains('zoom:')));
    expect(SemVer.compareTagVersions('4', '5'), lessThan(0));
    expect(SemVer.compareTagVersions('6', '5'), greaterThan(0));
    expect(SemVer.compareTagVersions('5', '5'), 0);

    final tgRaw = File('nexora-miniapps/apps/telegram-web/manifest.json')
        .readAsStringSync();
    final tg = MiniAppManifest.parseJson(tgRaw);
    expect(tg.id, 'com.nexora.miniapp.telegram');
    expect(tg.type, MiniAppType.webapp);
    expect(tg.startUrl, 'https://web.telegram.org/k/');
    expect(tg.userAgent, MiniAppUserAgentMode.mobile);
    expect(tg.exposeBridge, isFalse);
    expect(tg.injectCssFiles, ['css/telegram-shell.css']);

    const rawDeviceUa =
        'Mozilla/5.0 (Linux; Android 15; TECNO KI8) AppleWebKit/537.36 '
        '(KHTML, like Gecko) Version/4.0 Chrome/160.0.8195.6 Mobile Safari/537.36';
    final tabletUa = NexoraUserAgents.buildTabletChromeUserAgent(rawDeviceUa);
    expect(tabletUa, contains('Linux; Android 15; TECNO KI8'));
    expect(tabletUa, contains('Chrome/160.0.8195.6'));
    expect(tabletUa, isNot(contains('; wv')));
    expect(tabletUa, isNot(contains('Mobile')));

    final desktopUa = NexoraUserAgents.buildDesktopChromeUserAgent(rawDeviceUa);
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
      ('com.nexora.miniapp.whatsapp', 'nexora-miniapps/apps/whatsapp-web/whatsapp-web.nexora', '1.1.3'),
      ('com.nexora.miniapp.telegram', 'nexora-miniapps/apps/telegram-web/telegram-web.nexora', '1.1.1'),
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

  test('Crash recovery preserves Recents URL while closeSession removes it', () async {
    final db = createTestDatabase();
    final tmp = await Directory.systemTemp.createTemp('nexora_crash_rec_');
    addTearDown(() async {
      await db.close();
      if (await tmp.exists()) await tmp.delete(recursive: true);
    });

    final mgr = MiniAppSessionManager(
      database: db,
      snapshotRootProvider: () async => tmp,
    );
    var disposed = false;
    await mgr.registerOrTouchSession(
      MiniAppSession(
        appId: 'com.nexora.miniapp.whatsapp',
        appName: 'WhatsApp Web',
        appType: 'webapp',
        currentUrl: 'https://web.whatsapp.com/',
        onDispose: () async => disposed = true,
      ),
    );

    await mgr.recoverCrashedSession('com.nexora.miniapp.whatsapp');
    expect(disposed, isTrue);
    expect(mgr.getLiveSession('com.nexora.miniapp.whatsapp'), isNull);
    final savedRecent = await db.getMiniAppRecent('com.nexora.miniapp.whatsapp');
    expect(savedRecent, isNotNull);
    expect(savedRecent!.lastUrl, 'https://web.whatsapp.com/');
  });

  test('FloatingHandlePosition encodes, decodes, clamps, and snaps to nearest edge', () {
    const pos = FloatingHandlePosition(snapRight: false, dyFraction: 0.99);
    final decoded = FloatingHandlePosition.decode(pos.encode());
    expect(decoded.snapRight, isFalse);
    expect(decoded.dyFraction, 0.84);

    final leftSnap = computeEdgeSnapPosition(
      offset: const Offset(40, 200),
      areaSize: const Size(360, 780),
    );
    expect(leftSnap.snapRight, isFalse);

    final rightSnap = computeEdgeSnapPosition(
      offset: const Offset(300, 200),
      areaSize: const Size(360, 780),
    );
    expect(rightSnap.snapRight, isTrue);
  });

  testWidgets('NexoraEdgeFloatingControl starts collapsed, expands actions, and hides when visible=false',
      (tester) async {
    var backTapped = false;
    var menuTapped = false;
    var hideTapped = false;

    Widget buildHarness({required bool visible, required bool dimmed}) {
      return MaterialApp(
        home: Scaffold(
          body: NexoraEdgeFloatingControl(
            visible: visible,
            dimmed: dimmed,
            position: const FloatingHandlePosition(snapRight: true, dyFraction: 0.25),
            appearance: MiniAppShellAppearance.original,
            useLightweightFallback: true,
            onPositionChanged: (_) {},
            onBack: () => backTapped = true,
            onMinimizeHome: () {},
            onOpenMenu: () => menuTapped = true,
            onHideHandle: () => hideTapped = true,
          ),
        ),
      );
    }

    await tester.pumpWidget(buildHarness(visible: true, dimmed: false));
    expect(find.byTooltip('Options & Appearance'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Expand NEXORA handle'));
    await tester.pump();
    expect(find.byTooltip('Options & Appearance'), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);
    expect(find.byTooltip('Hide Handle'), findsOneWidget);

    await tester.tap(find.byTooltip('Options & Appearance'));
    await tester.pump();
    expect(menuTapped, isTrue);
    expect(find.byTooltip('Options & Appearance'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Expand NEXORA handle'));
    await tester.pump();
    await tester.tap(find.byTooltip('Hide Handle'));
    await tester.pump();
    expect(hideTapped, isTrue);
    expect(backTapped, isFalse);

    // Hidden state disables hit testing cleanly (e.g. keyboard open)
    await tester.pumpWidget(buildHarness(visible: false, dimmed: false));
    await tester.pump(const Duration(milliseconds: 220));
    final opacity = tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity));
    expect(opacity.opacity, 0.0);

    // Outer MediaQuery viewInsets check above Scaffold.resizeToAvoidBottomInset
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 780),
          viewInsets: EdgeInsets.only(bottom: 280),
        ),
        child: MaterialApp(
          home: Builder(
            builder: (outerCtx) {
              final kbOpen = MediaQuery.viewInsetsOf(outerCtx).bottom > 60;
              return Scaffold(
                resizeToAvoidBottomInset: true,
                body: SafeArea(
                  child: NexoraEdgeFloatingControl(
                    visible: !kbOpen,
                    dimmed: false,
                    position: const FloatingHandlePosition(),
                    appearance: MiniAppShellAppearance.original,
                    useLightweightFallback: true,
                    onPositionChanged: (_) {},
                    onBack: () {},
                    onMinimizeHome: () {},
                    onOpenMenu: () {},
                    onHideHandle: () {},
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 220));
    final kbOpacity = tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity));
    expect(kbOpacity.opacity, 0.0);
  });
}
