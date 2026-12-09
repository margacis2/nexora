import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Supported DNS-over-HTTPS presets for NEXORA Browser WebViews.
enum DohPreset {
  system('System Default', '', 'Uses device system DNS resolver'),
  cloudflare(
    'Cloudflare (1.1.1.1)',
    'https://cloudflare-dns.com/dns-query',
    'Fast privacy-first DoH resolver',
  ),
  cloudflareFamily(
    'Cloudflare Family (1.1.1.3)',
    'https://family.cloudflare-dns.com/dns-query',
    'Blocks malware & adult content via DoH',
  ),
  google(
    'Google DNS (8.8.8.8)',
    'https://dns.google/dns-query',
    'Google Public DNS over HTTPS',
  ),
  quad9(
    'Quad9 (9.9.9.9)',
    'https://dns.quad9.net/dns-query',
    'Security-focused threat blocking DoH',
  ),
  adguard(
    'AdGuard DNS',
    'https://dns.adguard-dns.com/dns-query',
    'DNS-level ad & tracker blocking',
  ),
  nextDns(
    'NextDNS (Custom ID)',
    'https://dns.nextdns.io/',
    'Personalized NextDNS profile endpoint',
  ),
  custom(
    'Custom DoH URL',
    '',
    'Any RFC 8484 https://.../dns-query resolver',
  );

  const DohPreset(this.label, this.baseUrl, this.description);
  final String label;
  final String baseUrl;
  final String description;
}

class DohSettings {
  const DohSettings({
    this.preset = DohPreset.system,
    this.nextDnsId = '',
    this.customUrl = '',
    this.fallbackToSystem = true,
  });

  final DohPreset preset;
  final String nextDnsId;
  final String customUrl;
  final bool fallbackToSystem;

  String? get resolvedDohUrl {
    switch (preset) {
      case DohPreset.system:
        return null;
      case DohPreset.cloudflare:
      case DohPreset.cloudflareFamily:
      case DohPreset.google:
      case DohPreset.quad9:
      case DohPreset.adguard:
        return preset.baseUrl;
      case DohPreset.nextDns:
        final cleanId = nextDnsId.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '');
        if (cleanId.isEmpty) return null;
        return '${DohPreset.nextDns.baseUrl}$cleanId';
      case DohPreset.custom:
        final u = customUrl.trim();
        return u.startsWith('https://') ? u : null;
    }
  }

  Map<String, dynamic> toJson() => {
        'preset': preset.name,
        'nextDnsId': nextDnsId,
        'customUrl': customUrl,
        'fallbackToSystem': fallbackToSystem,
      };

  factory DohSettings.fromJson(Map<String, dynamic> map) {
    final presetName = map['preset'] as String?;
    final preset = DohPreset.values.firstWhere(
      (e) => e.name == presetName,
      orElse: () => DohPreset.system,
    );
    return DohSettings(
      preset: preset,
      nextDnsId: (map['nextDnsId'] as String?) ?? '',
      customUrl: (map['customUrl'] as String?) ?? '',
      fallbackToSystem: (map['fallbackToSystem'] as bool?) ?? true,
    );
  }
}

/// Live-verified reverse visual search engines.
///
/// Brave Search & DuckDuckGo lack public reverse-image-by-URL query endpoints,
/// and TinEye blocks automated requests with HTTP 403 anti-bot challenges;
/// see `docs/KNOWN_LIMITATIONS.md`.
enum VisualSearchEngine {
  googleLens(
    'Google Lens',
    'Supports URL lookup + multipart upload for data/blob images',
  ),
  bingVisual(
    'Bing Visual Search',
    'Reverse visual match by image URL',
  ),
  yandexImages(
    'Yandex Images',
    'Reverse image similarity by image URL',
  );

  const VisualSearchEngine(this.label, this.note);
  final String label;
  final String note;

  String? buildUrlForImageUrl(String imageUrl) {
    final encoded = Uri.encodeComponent(imageUrl);
    return switch (this) {
      VisualSearchEngine.googleLens =>
        'https://lens.google.com/uploadbyurl?url=$encoded',
      VisualSearchEngine.bingVisual =>
        'https://www.bing.com/images/search?view=detailv2&iss=sbi&q=imgurl:$encoded',
      VisualSearchEngine.yandexImages =>
        'https://yandex.com/images/search?rpt=imageview&url=$encoded',
    };
  }
}

class VisualSearchHelper {
  const VisualSearchHelper._();

  static const _ua =
      'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36';

  static List<VisualSearchEngine> defaultOrderForTextEngine(String engineName) {
    // All text engines default cleanly with Google Lens first (supports multipart + URL),
    // followed by Bing Visual Search and Yandex Images.
    return const [
      VisualSearchEngine.googleLens,
      VisualSearchEngine.bingVisual,
      VisualSearchEngine.yandexImages,
    ];
  }

  /// Uploads raw image bytes (e.g., decoded `data:` or `blob:` image) to Google Lens `/v3/upload`
  /// and resolves the redirect URL without bypassing anti-bot challenges.
  static Future<({String? resultUrl, String? error})> uploadBytesToGoogleLens(
    Uint8List imageBytes, {
    String mimeType = 'image/png',
    Dio? dio,
  }) async {
    final client = dio ??
        Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 12),
            receiveTimeout: const Duration(seconds: 20),
            followRedirects: false,
            validateStatus: (code) => code != null && code < 500,
          ),
        );
    try {
      final form = FormData.fromMap({
        'encoded_image': MultipartFile.fromBytes(
          imageBytes,
          filename: 'image.${mimeType.contains('jpeg') ? 'jpg' : 'png'}',
          contentType: DioMediaType.parse(mimeType),
        ),
      });
      final resp = await client.post<dynamic>(
        'https://lens.google.com/v3/upload',
        data: form,
        options: Options(headers: {'User-Agent': _ua}),
      );
      final loc = resp.headers.value('location');
      if (loc != null && loc.startsWith('https://')) {
        return (resultUrl: loc, error: null);
      }
      if (resp.statusCode == 200 && resp.realUri.toString().startsWith('https://')) {
        return (resultUrl: resp.realUri.toString(), error: null);
      }
      return (
        resultUrl: null,
        error: 'Google Lens upload returned status ${resp.statusCode}.',
      );
    } catch (e) {
      return (resultUrl: null, error: e.toString());
    }
  }

  /// Decodes a `data:image/...;base64,...` URI into bytes and MIME type.
  static ({Uint8List bytes, String mimeType})? decodeDataUri(String dataUri) {
    if (!dataUri.startsWith('data:')) return null;
    final commaIdx = dataUri.indexOf(',');
    if (commaIdx < 0) return null;
    final meta = dataUri.substring(5, commaIdx);
    final payload = dataUri.substring(commaIdx + 1);
    final mime = meta.split(';').firstWhere(
          (s) => s.contains('/'),
          orElse: () => 'image/png',
        );
    try {
      if (meta.contains(';base64')) {
        return (bytes: base64Decode(payload), mimeType: mime);
      }
      return (
        bytes: Uint8List.fromList(utf8.encode(Uri.decodeComponent(payload))),
        mimeType: mime,
      );
    } catch (_) {
      return null;
    }
  }
}

class BrowserTabGroup {
  const BrowserTabGroup({
    required this.id,
    required this.name,
    required this.colorArgb,
  });

  final String id;
  final String name;
  final int colorArgb;
}
