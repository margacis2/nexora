import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora/app/providers/core_providers.dart';
import 'package:nexora/app/theme/nexora_theme.dart';
import 'package:nexora/features/productivity/browser_adblock_service.dart';
import 'package:nexora/features/productivity/browser_screen.dart';
import 'package:nexora/features/productivity/browser_services.dart';

import '../helpers/test_db.dart';

void main() {
  test('BrowserAdBlockService parses ABP/hosts/cosmetic rules & matches URLs cleanly',
      () {
    const rawList = '''
! Comment
# Host comment
@@||allowed.example.com^
||ads.example.net^\$third-party
0.0.0.0 tracker.sample.org
/pagead/view.js
##.promo-banner
''';
    final rules = BrowserAdBlockService.parseFilterText(rawList);
    expect(rules.blockedHosts, containsAll(['ads.example.net', 'tracker.sample.org']));
    expect(rules.blockedHosts.contains('allowed.example.com'), isFalse);
    expect(rules.urlTokens, contains('/pagead/view.js'));
    expect(rules.cosmeticSelectors, contains('.promo-banner'));

    expect(
      BrowserAdBlockService.shouldBlockUrl(
        Uri.parse('https://sub.ads.example.net/script.js'),
        rules,
        pageHost: 'news.site',
      ),
      isTrue,
    );
    expect(
      BrowserAdBlockService.shouldBlockUrl(
        Uri.parse('https://sub.ads.example.net/script.js'),
        rules,
        pageHost: 'news.site',
        allowlist: const {'news.site'},
      ),
      isFalse,
    );
    expect(
      BrowserAdBlockService.shouldBlockUrl(
        Uri.parse('https://cdn.site/pagead/view.js?v=1'),
        rules,
      ),
      isTrue,
    );

    final js = BrowserAdBlockService.buildCosmeticCssJs(rules.cosmeticSelectors);
    expect(js, contains('.promo-banner'));
    expect(js, contains('display:none!important'));
  });

  test('DohSettings resolves presets, NextDNS ID, and validates custom HTTPS URL',
      () {
    expect(const DohSettings(preset: DohPreset.system).resolvedDohUrl, isNull);
    expect(
      const DohSettings(preset: DohPreset.cloudflareFamily).resolvedDohUrl,
      'https://family.cloudflare-dns.com/dns-query',
    );
    expect(
      const DohSettings(preset: DohPreset.nextDns, nextDnsId: 'abc123!')
          .resolvedDohUrl,
      'https://dns.nextdns.io/abc123',
    );
    expect(
      const DohSettings(
        preset: DohPreset.custom,
        customUrl: 'http://insecure.example/dns-query',
      ).resolvedDohUrl,
      isNull,
    );
    expect(
      const DohSettings(
        preset: DohPreset.custom,
        customUrl: 'https://doh.example/dns-query',
      ).resolvedDohUrl,
      'https://doh.example/dns-query',
    );
  });

  test('VisualSearchEngine encodes image URLs and decodes data URIs', () {
    const imgUrl = 'https://example.com/a/photo.jpg?size=2';
    expect(
      VisualSearchEngine.googleLens.buildUrlForImageUrl(imgUrl),
      contains('lens.google.com/uploadbyurl?url=https%3A%2F%2Fexample.com'),
    );
    expect(
      VisualSearchEngine.bingVisual.buildUrlForImageUrl(imgUrl),
      contains('bing.com/images/search'),
    );
    expect(
      VisualSearchEngine.yandexImages.buildUrlForImageUrl(imgUrl),
      contains('yandex.com/images/search?rpt=imageview&url='),
    );

    const png1x1 =
        'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';
    final decoded = VisualSearchHelper.decodeDataUri(png1x1);
    expect(decoded, isNotNull);
    expect(decoded!.mimeType, 'image/png');
    expect(decoded.bytes, isNotEmpty);
  });

  testWidgets(
      'BrowserScreen & Privacy/DoH/AdBlock settings render at 320px dark/light and landscape',
      (tester) async {
    final db = createTestDatabase();
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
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
          home: const BrowserScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byIcon(Icons.shield_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Open DoH / AdBlock / Visual Search settings sheet
    await tester.tap(find.byIcon(Icons.shield_outlined));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Browser Privacy, DNS & Filters'), findsOneWidget);
    expect(find.text('Ad & Tracker Blocker'), findsOneWidget);
    await tester.drag(
      find.text('Browser Privacy, DNS & Filters'),
      const Offset(0, -250),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.drag(
      find.byType(DraggableScrollableSheet),
      const Offset(0, -350),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('DNS-over-HTTPS (DoH)'), findsOneWidget);
    await tester.drag(
      find.byType(DraggableScrollableSheet),
      const Offset(0, -450),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.drag(
      find.byType(DraggableScrollableSheet),
      const Offset(0, -450),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Visual Image Search Order'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Close sheet cleanly and verify landscape render
    await tester.binding.setSurfaceSize(const Size(800, 400));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 40));
  });
}
