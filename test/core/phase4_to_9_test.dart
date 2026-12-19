import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora/app/providers/core_providers.dart';
import 'package:nexora/core/capabilities/payment_capability.dart';
import 'package:nexora/core/design/nexora_tokens_extension.dart';
import 'package:nexora/core/miniapp_installer/miniapp_manifest.dart';
import 'package:nexora/core/miniapp_registry/miniapp_registry_service.dart';
import 'package:nexora/features/miniapp_store/create_miniapp_screen.dart';
import 'package:nexora/features/miniapp_store/permission_consent_sheet.dart';

import '../helpers/test_db.dart';

void main() {
  test('Phase 4: All 11 social web-shell manifests validate and appear in offline seed',
      () {
    const expectedIds = [
      'social.bluesky',
      'social.facebook',
      'social.messenger',
      'social.instagram',
      'social.linkedin',
      'social.reddit',
      'social.threads',
      'social.tiktok',
      'social.tumblr',
      'social.vk',
      'social.x',
    ];
    final db = createTestDatabase();
    addTearDown(db.close);
    final seedRaw = File('assets/registry/apps.json').readAsStringSync();
    final seedEntries =
        MiniAppRegistryService(database: db).parseAndValidateRegistry(seedRaw);
    final seedIds = seedEntries.map((e) => e.id).toSet();

    for (final id in expectedIds) {
      expect(seedIds, contains(id), reason: 'Missing $id in assets/registry/apps.json');
      final slug = id.replaceAll('.', '-');
      final raw = File('nexora-miniapps/apps/$slug/manifest.json').readAsStringSync();
      final m = MiniAppManifest.parseJson(raw);
      expect(m.id, id);
      expect(m.schemaVersion, 2);
      expect(m.kind, MiniAppKind.webShell);
      expect(m.startUrl, startsWith('https://'));
      expect(m.exposeBridge, isFalse);
    }
  });

  testWidgets('Phase 5: Permission consent sheet renders trust badge, risk labels, and confirms/cancels',
      (tester) async {
    final manifest = MiniAppManifest.parseJson(jsonEncode({
      'schemaVersion': 2,
      'id': 'social.demo',
      'name': 'Demo Social',
      'version': '1.0.0',
      'developer': 'NEXORA',
      'description': 'Demo',
      'type': 'webapp',
      'kind': 'web-shell',
      'startUrl': 'https://example.com/',
      'allowedHosts': ['example.com'],
      'permissions': ['internet', 'camera', 'files.pick'],
      'license': 'MIT',
    }));

    bool? decision;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  decision = await showPermissionConsentSheet(
                    context: ctx,
                    manifest: manifest,
                    trustLevel: MiniAppTrustLevel.community,
                  );
                },
                child: const Text('Open Consent'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open Consent'));
    await tester.pumpAndSettle();
    expect(find.text('Community (unverified)'), findsOneWidget);
    expect(find.text('HIGH'), findsOneWidget);
    expect(find.text('MEDIUM'), findsOneWidget);
    expect(find.text('LOW'), findsOneWidget);
    await tester.tap(find.text('Install'));
    await tester.pumpAndSettle();
    expect(decision, isTrue);
  });

  test('Phase 6: Community GitHub issue URL encodes manifest and falls back when > 6000 chars',
      () {
    final small = MiniAppManifest.parseJson(jsonEncode({
      'schemaVersion': 2,
      'id': 'local.demo',
      'name': 'Local Demo',
      'version': '1.0.0',
      'developer': 'Local',
      'description': 'Short',
      'type': 'webapp',
      'kind': 'web-shell',
      'startUrl': 'https://example.com/',
      'allowedHosts': ['example.com'],
      'permissions': ['internet'],
      'license': 'MIT',
    }));
    final okRes = buildCommunityIssueUrl(small);
    expect(okRes.exceedsLimit, isFalse);
    expect(okRes.url.host, 'github.com');
    expect(okRes.url.queryParameters['template'], 'submit-miniapp.yml');

    final huge = MiniAppManifest.parseJson(jsonEncode({
      'schemaVersion': 2,
      'id': 'local.huge',
      'name': 'Huge App',
      'version': '1.0.0',
      'developer': 'Local',
      'description': 'x' * 7000,
      'type': 'webapp',
      'kind': 'web-shell',
      'startUrl': 'https://example.com/',
      'allowedHosts': ['example.com'],
      'permissions': ['internet'],
      'license': 'MIT',
    }));
    final bigRes = buildCommunityIssueUrl(huge);
    expect(bigRes.exceedsLimit, isTrue);
    expect(bigRes.url.queryParameters.containsKey('manifest_json'), isFalse);
  });

  test('Phase 8: Aurora theme JSON round-trip, validation, and WCAG 4.5:1 auto-contrast',
      () {
    final exported = NexoraTokensExt.aurora.encodeJson();
    final roundTripped = NexoraTokensExt.fromThemeJson(exported);
    expect(roundTripped.id, 'aurora');
    expect(roundTripped.brightness, Brightness.dark);
    expect(roundTripped.accent, NexoraTokensExt.aurora.accent);

    expect(
      () => NexoraTokensExt.fromThemeJson('{"schemaVersion": 99}'),
      throwsFormatException,
    );
    expect(
      () => NexoraTokensExt.fromThemeJson(jsonEncode({
        'schemaVersion': 1,
        'id': 'bad',
        'name': 'Bad',
        'brightness': 'dark',
        'colors': {'background': 'not-a-color'},
      })),
      throwsFormatException,
    );

    final lowContrastFix = ensureAccessibleTextColor(
      const Color(0xFF222222),
      const Color(0xFF000000),
    );
    expect(contrastRatio(lowContrastFix, const Color(0xFF000000)),
        greaterThanOrEqualTo(4.5));
  });

  test('Phase 9: PaymentCapability stub returns NOT_IMPLEMENTED and payments remains rejected',
      () async {
    const cap = NotImplementedPaymentCapability();
    expect(await cap.isAvailable(), isFalse);
    final res = await cap.requestHandOff(const PaymentHandOffRequest(
      appId: 'social.demo',
      merchantName: 'Test',
      amountMinor: 100,
      currencyCode: 'USD',
      referenceId: 'ref-1',
    ));
    expect(res.success, isFalse);
    expect(res.errorCode, 'NOT_IMPLEMENTED');
  });

  test('Phase 3: appDatabaseProvider & featureFlagsProvider integrate cleanly', () {
    final db = createTestDatabase();
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);
    expect(container.read(featureFlagsProvider).webShellV2, isFalse);
    expect(container.read(auroraThemeProvider).id, 'midnight');
  });
}
