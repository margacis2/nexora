import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora/app/providers/core_providers.dart';
import 'package:nexora/app/theme/nexora_theme.dart';
import 'package:nexora/core/database/app_database.dart';
import 'package:nexora/core/miniapp_installer/miniapp_installer_service.dart';
import 'package:nexora/core/miniapp_installer/miniapp_manifest.dart';
import 'package:nexora/core/miniapp_runtime/miniapp_navigation_policy.dart';
import 'package:nexora/core/security/security_service.dart';
import 'package:nexora/features/miniapp_runtime/miniapp_runtime_screen.dart';
import 'package:nexora/features/miniapp_store/miniapp_import_helper.dart';
import 'package:nexora/features/miniapp_store/miniapp_store_screen.dart';
import 'package:nexora/features/settings/settings_screen.dart';
import 'package:nexora/platform/android/nexora_webview_bridge.dart';

import '../helpers/test_db.dart';

void main() {
  late AppDatabase db;
  late Directory sandboxDir;
  late MiniAppInstallerService installer;

  setUp(() async {
    db = createTestDatabase();
    sandboxDir = await Directory.systemTemp.createTemp('nexora_ig_import_');
    installer = MiniAppInstallerService(
      database: db,
      securityService: SecurityService(),
      storageRootProvider: () async => sandboxDir,
    );
  });

  tearDown(() async {
    await db.close();
    if (await sandboxDir.exists()) {
      await sandboxDir.delete(recursive: true);
    }
  });

  test('nexora-miniapps/apps/instagram manifest validates cleanly and is not bundled in APK',
      () {
    expect(File('assets/miniapps/instagram.nexora').existsSync(), isFalse);
    final raw =
        File('nexora-miniapps/apps/instagram/manifest.json').readAsStringSync();
    final m = MiniAppManifest.parseJson(raw);

    expect(m.id, 'com.nexora.web.instagram');
    expect(m.name, 'Instagram Web');
    expect(m.type, MiniAppType.webapp);
    expect(m.startUrl, 'https://www.instagram.com/');
    expect(m.version, '1.2.9');
    expect(m.userAgent, MiniAppUserAgentMode.mobile);
    expect(m.cssVersion, '12');
    expect(NexoraUserAgents.mobileChromeMatchedSentinel, isNotEmpty);
    expect(m.injectCssFiles, [
      'css/instagram-tweaks.css',
      'css/instagram-controls.css',
    ]);
    expect(m.injectJsFiles, [
      'js/instagram-settings.js',
      'js/instagram-core.js',
      'js/instagram-media.js',
      'js/instagram-navigation.js',
      'js/instagram-reels.js',
      'js/instagram-discovery.js',
      'js/instagram-comments-layout.js',
      'js/instagram-panel.js',
    ]);
    // Verify toJson() round-trip preserves multi-file injectCss and injectJs arrays!
    final roundTripped = MiniAppManifest.parseJson(jsonEncode(m.toJson()));
    expect(roundTripped.injectCssFiles, m.injectCssFiles);
    expect(roundTripped.injectJsFiles, m.injectJsFiles);
    expect(m.exposeBridge, isFalse);
    expect(m.permissions, containsAll([
      'camera',
      'microphone',
      'notifications',
      'downloads',
      'media picker',
    ]));
    expect(File('nexora-miniapps/apps/instagram/assets/icon.svg').existsSync(), isTrue);
    for (final rel in [...m.injectCssFiles, ...m.injectJsFiles]) {
      final f = File('nexora-miniapps/apps/instagram/$rel');
      expect(f.existsSync(), isTrue, reason: 'Missing $rel');
      expect(
        f.lengthSync(),
        lessThanOrEqualTo(MiniAppManifest.maxInjectAssetBytes),
      );
    }
    // Security hygiene: no cookie/password harvesting or private Instagram API URLs.
    for (final rel in m.injectJsFiles) {
      final content = File('nexora-miniapps/apps/instagram/$rel').readAsStringSync();
      expect(content, isNot(contains('document.cookie')));
      expect(content, isNot(contains('i.instagram.com/api')));
      expect(content, isNot(contains('innerHTML')));
    }
    expect(File('nexora-miniapps/apps/instagram/README.md').existsSync(), isTrue);
    expect(File('nexora-miniapps/apps/instagram/LICENSE').existsSync(), isTrue);
    expect(File('nexora-miniapps/apps/instagram/CHANGELOG.md').existsSync(), isTrue);
  });

  test('webapp manifest validation rejects http, empty allowedHosts, "*", and bridge:true',
      () {
    Map<String, dynamic> baseMap() => {
          'id': 'com.nexora.miniapp.instagram',
          'name': 'Instagram',
          'version': '1.0.0',
          'developer': 'Test',
          'description': 'Test webapp',
          'type': 'webapp',
          'startUrl': 'https://www.instagram.com/',
          'allowedHosts': ['instagram.com', '*.instagram.com'],
          'bridge': false,
          'license': 'MIT',
        };

    // 1. Rejects plaintext http:// startUrl
    final httpMap = baseMap()..['startUrl'] = 'http://www.instagram.com/';
    expect(
      () => MiniAppManifest.parseJson(jsonEncode(httpMap)),
      throwsFormatException,
    );

    // 2. Rejects empty allowedHosts
    final emptyHosts = baseMap()..['allowedHosts'] = <String>[];
    expect(
      () => MiniAppManifest.parseJson(jsonEncode(emptyHosts)),
      throwsFormatException,
    );

    // 3. Rejects "*" wildcard
    final starWildcard = baseMap()..['allowedHosts'] = ['*'];
    expect(
      () => MiniAppManifest.parseJson(jsonEncode(starWildcard)),
      throwsFormatException,
    );

    // 4. Rejects bridge: true on remote origin
    final withBridge = baseMap()..['bridge'] = true;
    expect(
      () => MiniAppManifest.parseJson(jsonEncode(withBridge)),
      throwsFormatException,
    );
  });

  test('navigation policy & back stack enforce custom-scheme blocking and history priority',
      () {
    final m = MiniAppManifest.parseJson(
      File('nexora-miniapps/apps/instagram/manifest.json').readAsStringSync(),
    );

    // Custom schemes blocked cleanly
    for (final raw in [
      'intent://instagram.com/#Intent;scheme=https;end',
      'market://details?id=com.instagram.android',
      'instagram://user?username=nexora',
      'fb://profile',
    ]) {
      expect(
        MiniAppNavigationPolicy.evaluateNavigation(
          manifest: m,
          uri: Uri.parse(raw),
        ),
        MiniAppNavDecision.blockCustomScheme,
      );
    }

    // Allowed hosts stay in WebView
    for (final raw in [
      'https://www.instagram.com/reels/123/',
      'https://scontent.cdninstagram.com/v/t51.2885-15/img.jpg',
      'https://m.facebook.com/login.php',
      'https://edge-chat.fbcdn.net/data',
      'https://www.google.com/recaptcha/enterprise/anchor',
      'https://www.gstatic.com/recaptcha/releases/v1/recaptcha.js',
      'https://www.recaptcha.net/recaptcha/api.js',
    ]) {
      expect(
        MiniAppNavigationPolicy.evaluateNavigation(
          manifest: m,
          uri: Uri.parse(raw),
        ),
        MiniAppNavDecision.allowInWebView,
      );
    }

    // Off-allowlist hosts go to confirm sheet / in-app browser
    expect(
      MiniAppNavigationPolicy.evaluateNavigation(
        manifest: m,
        uri: Uri.parse('https://example.org/link'),
      ),
      MiniAppNavDecision.openInBrowserOrConfirm,
    );

    // Bridge never exposed for webapp with bridge: false
    expect(
      MiniAppNavigationPolicy.isBridgeOriginAllowed(
        manifest: m,
        currentPageUrl: 'https://www.instagram.com/',
      ),
      isFalse,
    );

    // 3-tier back action priority: dismissOverlay -> webViewGoBack -> minimizeToRecents
    expect(
      MiniAppNavigationPolicy.resolveBackAction(
        hasOpenOverlay: true,
        canGoBack: true,
      ),
      MiniAppBackAction.dismissOverlay,
    );
    expect(
      MiniAppNavigationPolicy.resolveBackAction(
        hasOpenOverlay: false,
        canGoBack: true,
      ),
      MiniAppBackAction.webViewGoBack,
    );
    expect(
      MiniAppNavigationPolicy.resolveBackAction(
        hasOpenOverlay: false,
        canGoBack: false,
      ),
      MiniAppBackAction.minimizeToRecents,
    );
  });

  test('packDirectoryBytes, inspectPackageBytes, zip-slip defense & installFromDirectory work end-to-end',
      () async {
    final igDir = Directory('nexora-miniapps/apps/instagram');
    final bytes = await installer.packDirectoryBytes(igDir);
    final inspection = await installer.inspectPackageBytes(bytes);

    expect(inspection.manifest.id, 'com.nexora.web.instagram');
    expect(inspection.isSignedAndTrusted, isFalse);

    final installed = await installer.installFromDirectory(sourceDir: igDir);
    expect(installed.id, 'com.nexora.web.instagram');
    expect(installed.type, 'webapp');
    expect(
      File('${installed.installPath}/css/instagram-tweaks.css').existsSync(),
      isTrue,
    );
    expect(
      File('${installed.installPath}/js/instagram-panel.js').existsSync(),
      isTrue,
    );

    // Also verify the built build/miniapps/instagram.nexora archive if present
    final builtPkg = File('build/miniapps/instagram.nexora');
    if (builtPkg.existsSync()) {
      final pkgBytes = builtPkg.readAsBytesSync();
      final pkgInspect = await installer.inspectPackageBytes(pkgBytes);
      expect(pkgInspect.manifest.id, 'com.nexora.web.instagram');
      final pkgInstalled = await installer.installFromBytes(
        packageBytes: pkgBytes,
        expectedSha256: pkgInspect.sha256Hex,
        sourceUrl: 'local:instagram.nexora',
      );
      expect(pkgInstalled.version, pkgInspect.manifest.version);
    }

    // Zip-Slip path traversal must still reject cleanly on inspect
    final badArchive = Archive()
      ..addFile(ArchiveFile('../escape.txt', 3, utf8.encode('bad')));
    final badBytes = Uint8List.fromList(ZipEncoder().encode(badArchive));
    await expectLater(
      () => installer.inspectPackageBytes(badBytes),
      throwsA(isA<MiniAppInstallException>()),
    );
  });

  testWidgets('Review dialog shows unsigned warning + permissions, and Store & Settings expose Import at 320px/1.3x',
      (tester) async {
    final inspection = await tester.runAsync(() async {
      final bytes = await installer
          .packDirectoryBytes(Directory('nexora-miniapps/apps/instagram'));
      return installer.inspectPackageBytes(bytes);
    });
    expect(inspection, isNotNull);

    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    // 1. Pre-install review confirmation dialog displays unsigned warning & permissions
    bool? dialogChoice;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: MaterialApp(
          theme: NexoraTheme.dark(reduceMotion: true),
          home: Builder(
            builder: (ctx) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    dialogChoice = await MiniAppImportHelper
                        .showReviewAndConfirmDialog(
                      context: ctx,
                      inspection: inspection!,
                      sourceLabel: 'local:instagram.nexora',
                    );
                  },
                  child: const Text('Review'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Review'));
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Install Instagram Web?'), findsOneWidget);
    expect(find.textContaining('Unsigned / unverified source'), findsOneWidget);
    expect(find.textContaining('Camera Access'), findsOneWidget);
    expect(find.textContaining('Media Picker'), findsOneWidget);
    expect(find.textContaining('NexoraBridge JS APIs are disabled'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(dialogChoice, isFalse);
    expect(tester.takeException(), isNull);

    // 2. Store & Settings expose Import button cleanly without overflow
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: NexoraTheme.dark(reduceMotion: true),
          home: const MiniAppStoreScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Import'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: NexoraTheme.light(reduceMotion: true),
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Import Mini-App (.nexora)'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 3));
  });

  test('NexoraUserAgents.buildMobileChromeUserAgent strips wv and Version/4.0 tokens',
      () {
    const rawWebViewUa =
        'Mozilla/5.0 (Linux; Android 14; SM-S918B Build/UP1A.231005.007; wv) '
        'AppleWebKit/537.36 (KHTML, like Gecko) Version/4.0 Chrome/134.0.6998.135 Mobile Safari/537.36';
    final cleaned = NexoraUserAgents.buildMobileChromeUserAgent(rawWebViewUa);

    expect(cleaned, isNot(contains('; wv')));
    expect(cleaned, isNot(contains('wv)')));
    expect(cleaned, isNot(contains('Version/4.0')));
    expect(cleaned, contains('Chrome/134.0.6998.135 Mobile Safari/537.36'));

    final fallback = NexoraUserAgents.buildMobileChromeUserAgent(null);
    expect(fallback, NexoraUserAgents.mobileChromeAndroid);
    expect(fallback, isNot(contains('wv')));
    expect(fallback, isNot(contains('Version/4.0')));
  });

  testWidgets(
      'Cookie flush is invoked on AppLifecycleState.paused and MiniAppWebViewDebugScreen',
      (tester) async {
    final flushCalls = <int?>[];
    NexoraWebViewBridge.instance.testFlushOverride = (id) async {
      flushCalls.add(id);
      return true;
    };
    addTearDown(() {
      NexoraWebViewBridge.instance.testFlushOverride = null;
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          home: MiniAppRuntimeScreen(appId: 'com.nexora.miniapp.missing'),
        ),
      ),
    );
    await tester.pump();

    // Simulate Android onPause lifecycle event, then resume frame scheduling.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(flushCalls.length, 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    // Verify debug screen renders cookie count, 3P cookie state, UA, and flush button.
    await tester.pumpWidget(
      MaterialApp(
        home: MiniAppWebViewDebugScreen(
          webViewId: 42,
          appName: 'Instagram',
          initialInfoOverride: WebViewDebugInfo(
            cookieCount: 7,
            acceptCookies: true,
            acceptThirdPartyCookies: true,
            userAgent: NexoraUserAgents.mobileChromeAndroid,
            profileName: 'nexora_app_com.nexora.miniapp.instagram',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('7'), findsOneWidget);
    expect(find.text('Enabled'), findsNWidgets(2));
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is SelectableText &&
            w.data == NexoraUserAgents.mobileChromeAndroid,
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Flush Cookies Now'));
    await tester.pump();
    expect(flushCalls, contains(42));
  });
}
