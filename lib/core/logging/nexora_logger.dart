import 'dart:developer' as dev;

import 'package:flutter/foundation.dart';

/// Structured application logger that redacts sensitive fields before emitting
/// diagnostics in debug builds and suppresses verbose traces in release mode.
class NexoraLogger {
  const NexoraLogger._();

  static final RegExp _secretPattern = RegExp(
    r'(api[_-]?key|token|secret|password|authorization|bearer|private[_-]?key)\s*[:=]\s*[^\s,;]+',
    caseSensitive: false,
  );

  static final RegExp _bearerPattern = RegExp(
    r'Bearer\s+[A-Za-z0-9\-._~+/]+=*',
    caseSensitive: false,
  );

  /// Sanitizes [message] by masking common secret and token patterns.
  static String sanitize(String message) {
    var cleaned = message.replaceAll(_bearerPattern, 'Bearer [REDACTED]');
    cleaned = cleaned.replaceAllMapped(_secretPattern, (match) {
      final key = match.group(1) ?? 'secret';
      return '$key=[REDACTED]';
    });
    return cleaned;
  }

  /// Logs an informational event when running in debug or profile builds.
  static void info(String tag, String message) {
    if (!kReleaseMode) {
      dev.log(sanitize(message), name: 'NEXORA/$tag');
    }
  }

  /// Logs a warning with optional error metadata (redacted).
  static void warn(String tag, String message, [Object? error]) {
    final sanitizedMsg = sanitize(message);
    final sanitizedErr = error == null ? '' : ' | ${sanitize(error.toString())}';
    dev.log('$sanitizedMsg$sanitizedErr', name: 'NEXORA/$tag', level: 900);
  }

  /// Logs an error without exposing secrets or raw stack payloads in release.
  static void error(String tag, String message, [Object? error]) {
    final sanitizedMsg = sanitize(message);
    final sanitizedErr = error == null ? '' : ' | ${sanitize(error.toString())}';
    dev.log('$sanitizedMsg$sanitizedErr', name: 'NEXORA/$tag', level: 1000);
  }
}
