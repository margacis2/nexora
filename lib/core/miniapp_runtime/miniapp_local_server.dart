import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

/// Serves a single verified mini-app directory over a dedicated loopback origin
/// (`http://127.0.0.1:<ephemeralPort>`) so each mini-app gets browser Same-Origin
/// Policy isolation for `localStorage`/cookies without enabling `file://` access.
class MiniAppLocalOriginServer {
  MiniAppLocalOriginServer({
    required this.appRootDir,
    required this.networkAllowed,
    this.sdkScriptOverride,
  }) : sessionToken = _generateSessionToken();

  final Directory appRootDir;
  final bool networkAllowed;
  final String? sdkScriptOverride;
  final String sessionToken;

  HttpServer? _server;
  String? _cachedSdkScript;

  int get port {
    final s = _server;
    if (s == null) {
      throw StateError('MiniAppLocalOriginServer not started');
    }
    return s.port;
  }

  /// Dedicated loopback HTTP origin for this mini-app session.
  String get origin => 'http://127.0.0.1:$port';

  /// Builds the start URL for [entryRelativePath] inside [appRootDir].
  Uri entryUri(String entryRelativePath) {
    final clean = entryRelativePath.replaceFirst(RegExp(r'^/+'), '');
    return Uri.parse('$origin/$clean');
  }

  /// Starts listening on `127.0.0.1:0` (OS-assigned ephemeral port).
  Future<void> start() async {
    if (_server != null) return;
    _cachedSdkScript = sdkScriptOverride ?? await _loadSdkAsset();
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server!.listen(_handleRequest);
  }

  /// Stops the loopback origin server and frees socket resources.
  Future<void> stop() async {
    final s = _server;
    _server = null;
    await s?.close(force: true);
  }

  Future<String> _loadSdkAsset() async {
    try {
      return await rootBundle.loadString('miniapp-sdk/javascript/nexora-sdk.js');
    } catch (_) {
      return '// NEXORA SDK unavailable';
    }
  }

  Future<void> _handleRequest(HttpRequest request) async {
    final response = request.response;
    try {
      if (request.method != 'GET' && request.method != 'HEAD') {
        response.statusCode = HttpStatus.methodNotAllowed;
        await response.close();
        return;
      }

      // Apply strict security headers to every asset served on this origin.
      response.headers
        ..set('X-Content-Type-Options', 'nosniff')
        ..set('Referrer-Policy', 'no-referrer')
        ..set('Cache-Control', 'no-store')
        ..set('Content-Security-Policy', _buildCspHeader());

      final rawPath = request.uri.path;
      if (rawPath == '/__nexora_sdk.js') {
        response.headers.contentType =
            ContentType('application', 'javascript', charset: 'utf-8');
        final bootstrap =
            'window.__NEXORA_SESSION_TOKEN__ = ${jsonEncode(sessionToken)};\n'
            '${_cachedSdkScript ?? ''}';
        response.write(bootstrap);
        await response.close();
        return;
      }

      final relPath =
          rawPath == '/' ? 'index.html' : Uri.decodeComponent(rawPath.substring(1));
      if (relPath.contains('\x00') ||
          relPath.contains('\\') ||
          relPath.contains('..')) {
        response.statusCode = HttpStatus.forbidden;
        response.write('Forbidden');
        await response.close();
        return;
      }

      final canonicalRoot = p.canonicalize(appRootDir.path);
      final targetPath = p.canonicalize(p.join(canonicalRoot, relPath));
      if (!p.isWithin(canonicalRoot, targetPath)) {
        response.statusCode = HttpStatus.forbidden;
        response.write('Forbidden');
        await response.close();
        return;
      }

      final file = File(targetPath);
      if (!await file.exists()) {
        response.statusCode = HttpStatus.notFound;
        response.write('Not found');
        await response.close();
        return;
      }

      response.headers.contentType = _contentTypeForPath(targetPath);
      if (request.method == 'GET') {
        await response.addStream(file.openRead());
      }
      await response.close();
    } catch (_) {
      try {
        response.statusCode = HttpStatus.internalServerError;
        await response.close();
      } catch (_) {}
    }
  }

  String _buildCspHeader() {
    if (networkAllowed) {
      return "default-src 'self' https: 'unsafe-inline'; "
          "connect-src 'self' https:; "
          "img-src 'self' https: data: blob:; "
          "font-src 'self' https: data:; "
          "object-src 'none'; frame-ancestors 'none'";
    }
    return "default-src 'self' 'unsafe-inline'; "
        "connect-src 'self'; "
        "img-src 'self' data: blob:; "
        "font-src 'self' data:; "
        "object-src 'none'; frame-ancestors 'none'";
  }

  ContentType _contentTypeForPath(String filePath) {
    final ext = p.extension(filePath).toLowerCase();
    return switch (ext) {
      '.html' || '.htm' => ContentType.html,
      '.css' => ContentType('text', 'css', charset: 'utf-8'),
      '.js' || '.mjs' =>
        ContentType('application', 'javascript', charset: 'utf-8'),
      '.json' => ContentType.json,
      '.svg' => ContentType('image', 'svg+xml'),
      '.png' => ContentType('image', 'png'),
      '.jpg' || '.jpeg' => ContentType('image', 'jpeg'),
      '.webp' => ContentType('image', 'webp'),
      '.woff2' => ContentType('font', 'woff2'),
      _ => ContentType.binary,
    };
  }

  static String _generateSessionToken() {
    final rng = Random.secure();
    final bytes = List<int>.generate(24, (_) => rng.nextInt(256));
    return base64UrlEncode(bytes);
  }
}
