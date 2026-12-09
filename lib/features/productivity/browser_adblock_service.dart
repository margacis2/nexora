import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/database/app_database.dart';
import '../../platform/android/nexora_webview_bridge.dart';

class AdBlockRuleSet {
  const AdBlockRuleSet({
    required this.blockedHosts,
    required this.urlTokens,
    required this.cosmeticSelectors,
  });

  final Set<String> blockedHosts;
  final List<String> urlTokens;
  final List<String> cosmeticSelectors;

  int get totalRules =>
      blockedHosts.length + urlTokens.length + cosmeticSelectors.length;
}

/// Offline-first filter-list AdBlocker inspired by EasyList / AdGuard ABP syntax.
class BrowserAdBlockService {
  BrowserAdBlockService({
    required AppDatabase database,
    Future<Directory> Function()? supportDirProvider,
    Dio? dio,
  })  : _db = database,
        _supportDir = supportDirProvider ?? getApplicationSupportDirectory,
        _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 12),
                receiveTimeout: const Duration(seconds: 20),
              ),
            );

  static const _enabledKey = 'browser_adblock_enabled';
  static const _allowlistKey = 'browser_adblock_allowlist';
  static const _updatedAtKey = 'browser_adblock_updated_ms';
  static const filterListEndpoint =
      'https://pgl.yoyo.org/adservers/serverlist.php?hostformat=adblockplus&showintro=0&mimetype=plaintext';

  final AppDatabase _db;
  final Future<Directory> Function() _supportDir;
  final Dio _dio;

  AdBlockRuleSet _activeRules = parseFilterText(_builtinSeedRules);
  Set<String> _allowlistHosts = <String>{};
  bool _enabled = true;
  DateTime? _lastUpdatedAt;

  AdBlockRuleSet get activeRules => _activeRules;
  bool get enabled => _enabled;
  Set<String> get allowlistHosts => Set.unmodifiable(_allowlistHosts);
  DateTime? get lastUpdatedAt => _lastUpdatedAt;

  static const String _builtinSeedRules = '''
! NEXORA Offline Ad & Tracker Seed List (ABP / hosts compatible syntax)
||doubleclick.net^
||googlesyndication.com^
||googleadservices.com^
||googletagmanager.com^
||google-analytics.com^
||adservice.google.com^
||pagead2.googlesyndication.com^
||tpc.googlesyndication.com^
||ads.pubmatic.com^
||adnxs.com^
||rubiconproject.com^
||openx.net^
||criteo.com^
||criteo.net^
||taboola.com^
||outbrain.com^
||scorecardresearch.com^
||quantserve.com^
||amazon-adsystem.com^
||adcolony.com^
||applovin.com^
||chartboost.com^
||inmobi.com^
||mopub.com^
||unityads.unity3d.com^
||facebook.net^
||connect.facebook.net^
||pixel.facebook.com^
||an.facebook.com^
||ads.twitter.com^
||ads-api.twitter.com^
||analytics.twitter.com^
||ads.tiktok.com^
||analytics.tiktok.com^
||ads.linkedin.com^
||px.ads.linkedin.com^
||ads.yahoo.com^
||advertising.com^
||gemius.pl^
||hotjar.com^
||mixpanel.com^
||segment.io^
||segment.com^
||amplitude.com^
||branch.io^
||appsflyer.com^
||adjust.com^
||bugsnag.com^
||sentry-cdn.com^
||revcontent.com^
||mgid.com^
||propellerads.com^
||popads.net^
||popcash.net^
||exoclick.com^
||adsterra.com^
||mediavine.com^
||raptive.com^
||smartadserver.com^
||casalemedia.com^
||33across.com^
||sharethrough.com^
||yieldmo.com^
||spotxchange.com^
||spotx.tv^
||teads.tv^
||bidswitch.net^
||indexexchange.com^
||lijit.com^
||sovrn.com^
||contextweb.com^
/pagead/
/adservice/
/ads/banner
##.adsbygoogle
##ins.adsbygoogle
##[id^="google_ads_"]
##[id^="div-gpt-ad"]
##[class*="sponsored-ad"]
##.ad-container
''';

  Future<void> initialize({bool syncNative = true}) async {
    final enabledRaw = await _db.getSetting(_enabledKey);
    _enabled = enabledRaw == null ? true : enabledRaw == 'true';

    final allowRaw = await _db.getSetting(_allowlistKey);
    if (allowRaw != null && allowRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(allowRaw);
        if (decoded is List) {
          _allowlistHosts =
              decoded.map((e) => e.toString().toLowerCase()).toSet();
        }
      } catch (_) {}
    }

    final updMs = int.tryParse((await _db.getSetting(_updatedAtKey)) ?? '');
    if (updMs != null && updMs > 0) {
      _lastUpdatedAt = DateTime.fromMillisecondsSinceEpoch(updMs);
    }

    try {
      final cacheFile = await _cacheFile();
      if (await cacheFile.exists()) {
        final txt = await cacheFile.readAsString();
        final parsed = parseFilterText('$_builtinSeedRules\n$txt');
        _activeRules = parsed;
      }
    } catch (_) {}

    if (syncNative) {
      await pushRulesToNative();
    }
  }

  Future<File> _cacheFile() async {
    final root = await _supportDir();
    final dir = Directory(p.join(root.path, 'browser'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return File(p.join(dir.path, 'adblock_cache.txt'));
  }

  Future<void> setEnabled(bool enabled) async {
    _enabled = enabled;
    await _db.setSetting(_enabledKey, enabled ? 'true' : 'false');
  }

  bool isHostAllowlisted(String host) {
    final clean = host.toLowerCase().trim();
    if (clean.isEmpty) return false;
    return _allowlistHosts.contains(clean);
  }

  Future<void> toggleHostAllowlist(String host) async {
    final clean = host.toLowerCase().trim();
    if (clean.isEmpty) return;
    if (_allowlistHosts.contains(clean)) {
      _allowlistHosts.remove(clean);
    } else {
      _allowlistHosts.add(clean);
    }
    await _db.setSetting(_allowlistKey, jsonEncode(_allowlistHosts.toList()));
    await pushRulesToNative();
  }

  Future<void> pushRulesToNative() async {
    await NexoraWebViewBridge.instance.updateAdBlockRules(
      blockedHosts: _activeRules.blockedHosts.take(12000).toList(),
      urlTokens: _activeRules.urlTokens.take(300).toList(),
      allowlistedHosts: _allowlistHosts.toList(),
    );
  }

  Future<({bool success, int ruleCount, String? error})> refreshFilterList({
    String? customUrl,
  }) async {
    try {
      final res = await _dio.get<String>(
        customUrl ?? filterListEndpoint,
        options: Options(responseType: ResponseType.plain),
      );
      final body = res.data ?? '';
      if (body.trim().length < 64) {
        return (
          success: false,
          ruleCount: _activeRules.totalRules,
          error: 'Empty filter list response.',
        );
      }
      final file = await _cacheFile();
      await file.writeAsString(body);
      _activeRules = parseFilterText('$_builtinSeedRules\n$body');
      _lastUpdatedAt = DateTime.now();
      await _db.setSetting(
        _updatedAtKey,
        _lastUpdatedAt!.millisecondsSinceEpoch.toString(),
      );
      await pushRulesToNative();
      return (success: true, ruleCount: _activeRules.totalRules, error: null);
    } catch (e) {
      return (
        success: false,
        ruleCount: _activeRules.totalRules,
        error: e.toString(),
      );
    }
  }

  /// Parses EasyList/ABP domain rules (`||domain^`), hosts lines (`0.0.0.0 domain`),
  /// simple path tokens (`/pagead/`), and generic cosmetic selectors (`##.ad-box`).
  static AdBlockRuleSet parseFilterText(String raw) {
    final hosts = <String>{};
    final tokens = <String>[];
    final selectors = <String>[];

    for (final rawLine in raw.split(RegExp(r'\r?\n'))) {
      final line = rawLine.trim();
      if (line.isEmpty ||
          line.startsWith('!') ||
          line.startsWith('# ') ||
          line == '#' ||
          line.startsWith('[Adblock') ||
          line.startsWith('@@')) {
        continue;
      }

      if (line.startsWith('##')) {
        final sel = line.substring(2).trim();
        if (sel.isNotEmpty &&
            sel.length <= 80 &&
            !sel.contains('{') &&
            !sel.contains('}')) {
          selectors.add(sel);
        }
        continue;
      }

      if (line.startsWith('||')) {
        var rest = line.substring(2);
        final dollarIdx = rest.indexOf(r'$');
        if (dollarIdx >= 0) rest = rest.substring(0, dollarIdx);
        final sepIdx = rest.indexOf('^');
        if (sepIdx >= 0) rest = rest.substring(0, sepIdx);
        final slashIdx = rest.indexOf('/');
        if (slashIdx >= 0) rest = rest.substring(0, slashIdx);
        final candidate = rest.trim().toLowerCase();
        if (_looksLikeDomain(candidate)) {
          hosts.add(candidate);
        }
        continue;
      }

      // Hosts file format: `0.0.0.0 ads.example.com` or `127.0.0.1 tracker.net`
      if (line.startsWith('0.0.0.0 ') || line.startsWith('127.0.0.1 ')) {
        final parts = line.split(RegExp(r'\s+'));
        if (parts.length >= 2) {
          final candidate = parts[1].toLowerCase().trim();
          if (candidate != 'localhost' && _looksLikeDomain(candidate)) {
            hosts.add(candidate);
          }
        }
        continue;
      }

      // Path/URL substring rule e.g. `/pagead/`
      if (line.startsWith('/') &&
          !line.contains(r'$') &&
          !line.contains('*') &&
          line.length >= 5 &&
          line.length <= 64) {
        tokens.add(line.toLowerCase());
      }
    }

    return AdBlockRuleSet(
      blockedHosts: hosts,
      urlTokens: tokens,
      cosmeticSelectors: selectors.take(150).toList(growable: false),
    );
  }

  static bool shouldBlockUrl(
    Uri uri,
    AdBlockRuleSet rules, {
    String? pageHost,
    Set<String> allowlist = const {},
  }) {
    if (pageHost != null && allowlist.contains(pageHost.toLowerCase())) {
      return false;
    }
    var host = uri.host.toLowerCase();
    while (host.isNotEmpty) {
      if (rules.blockedHosts.contains(host)) return true;
      final dot = host.indexOf('.');
      if (dot < 0 || dot >= host.length - 1) break;
      host = host.substring(dot + 1);
    }
    final full = uri.toString().toLowerCase();
    for (final tok in rules.urlTokens) {
      if (full.contains(tok)) return true;
    }
    return false;
  }

  /// Builds safe JS snippet injecting cosmetic hiding CSS rules into current page.
  static String buildCosmeticCssJs(List<String> selectors) {
    if (selectors.isEmpty) return '';
    final joined = selectors.join(',');
    final escaped = jsonEncode('$joined{display:none!important;}');
    return '(function(){try{var id="nexora-ab-css";var s=document.getElementById(id);if(!s){s=document.createElement("style");s.id=id;(document.head||document.documentElement).appendChild(s);}s.textContent=$escaped;}catch(e){}})();';
  }

  static bool _looksLikeDomain(String value) {
    if (value.length < 3 || value.length > 253) return false;
    if (!value.contains('.') || value.contains('*') || value.contains(' ')) {
      return false;
    }
    return RegExp(r'^[a-z0-9.-]+$').hasMatch(value);
  }
}
