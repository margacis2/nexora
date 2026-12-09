import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../platform/android/android_platform_bridge.dart';

/// Snapshot of device foreground location & compass heading from Android.
class LiveLocationReading {
  const LiveLocationReading({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.altitudeMeters,
    required this.speedMps,
    required this.bearingDeg,
    required this.hasBearing,
    required this.coarseOnly,
    required this.provider,
    required this.timestamp,
  });

  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final double altitudeMeters;
  final double speedMps;
  final double bearingDeg;
  final bool hasBearing;
  final bool coarseOnly;
  final String provider;
  final DateTime timestamp;

  LatLng get latLng => LatLng(latitude, longitude);

  double get speedKmh => speedMps * 3.6;

  /// Mirrors Section 11 threshold: accuracy > 50 m or coarse-only grant.
  bool get isPoorAccuracy => coarseOnly || accuracyMeters > 50.0;

  factory LiveLocationReading.fromMap(Map<dynamic, dynamic> map) {
    final tsMs = (map['timestampMs'] as num?)?.toInt();
    return LiveLocationReading(
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      accuracyMeters: (map['accuracyMeters'] as num?)?.toDouble() ?? 999.0,
      altitudeMeters: (map['altitudeMeters'] as num?)?.toDouble() ?? 0.0,
      speedMps: (map['speedMps'] as num?)?.toDouble() ?? 0.0,
      bearingDeg: (map['bearingDeg'] as num?)?.toDouble() ?? 0.0,
      hasBearing: (map['hasBearing'] as bool?) ?? false,
      coarseOnly: (map['coarseOnly'] as bool?) ?? false,
      provider: (map['provider'] as String?) ?? 'unknown',
      timestamp: tsMs != null
          ? DateTime.fromMillisecondsSinceEpoch(tsMs, isUtc: true)
          : DateTime.now().toUtc(),
    );
  }
}

class LocationPermissionStatus {
  const LocationPermissionStatus({
    required this.fineGranted,
    required this.coarseGranted,
    required this.locationServicesEnabled,
  });

  final bool fineGranted;
  final bool coarseGranted;
  final bool locationServicesEnabled;

  bool get hasAny => fineGranted || coarseGranted;
}

/// Bridges Flutter to `NexoraLocationPlugin.kt` (Android foreground GPS/Fused).
class LocationService {
  const LocationService();

  static const MethodChannel _method = MethodChannel('com.nexora.app/location');
  static const EventChannel _events =
      EventChannel('com.nexora.app/location_updates');

  static const _finePerm = 'android.permission.ACCESS_FINE_LOCATION';
  static const _coarsePerm = 'android.permission.ACCESS_COARSE_LOCATION';

  bool get isAndroid => !kIsWeb && Platform.isAndroid;

  Future<LocationPermissionStatus> checkStatus() async {
    if (!isAndroid) {
      return const LocationPermissionStatus(
        fineGranted: false,
        coarseGranted: false,
        locationServicesEnabled: false,
      );
    }
    try {
      final perms =
          await _method.invokeMapMethod<String, bool>('hasLocationPermission');
      final enabled =
          await _method.invokeMethod<bool>('isLocationEnabled') ?? false;
      return LocationPermissionStatus(
        fineGranted: perms?['fine'] ?? false,
        coarseGranted: perms?['coarse'] ?? false,
        locationServicesEnabled: enabled,
      );
    } on PlatformException {
      return const LocationPermissionStatus(
        fineGranted: false,
        coarseGranted: false,
        locationServicesEnabled: false,
      );
    } on MissingPluginException {
      return const LocationPermissionStatus(
        fineGranted: false,
        coarseGranted: false,
        locationServicesEnabled: false,
      );
    }
  }

  /// Displays a clear foreground rationale dialog before prompting Android OS
  /// for `ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION`. Never requests
  /// background location.
  Future<LocationPermissionStatus> requestForegroundPermissionWithRationale(
    BuildContext context,
    AndroidPlatformBridge bridge,
  ) async {
    var current = await checkStatus();
    if (!current.fineGranted && context.mounted) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.my_location_rounded),
          title: const Text('Foreground Location Access'),
          content: const Text(
            'NEXORA uses high-accuracy foreground location only while you '
            'track your position or run turn-by-turn guidance on the Maps '
            'screen.\n\n'
            '• Background location is never requested.\n'
            '• Coordinates stay on-device unless you initiate a search or '
            'route request.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Not Now'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(current.coarseGranted
                  ? 'Upgrade to Precise'
                  : 'Allow Location'),
            ),
          ],
        ),
      );
      if (proceed != true) {
        return current;
      }
      await bridge.requestPermissions(const [_finePerm, _coarsePerm]);
      current = await checkStatus();
    }

    if (current.hasAny && !current.locationServicesEnabled && context.mounted) {
      final openSettings = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Location Services Off'),
          content: const Text(
            'Device GPS / Location services appear disabled. Open Android '
            'Location settings to enable precise positioning?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Open Settings'),
            ),
          ],
        ),
      );
      if (openSettings == true) {
        await openLocationSettings();
      }
      current = await checkStatus();
    }
    return current;
  }

  Future<LiveLocationReading?> getCurrentLocation() async {
    if (!isAndroid) return null;
    try {
      final raw =
          await _method.invokeMapMethod<dynamic, dynamic>('getCurrentLocation');
      if (raw == null) return null;
      return LiveLocationReading.fromMap(raw);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Stream<LiveLocationReading> watchLocation() {
    if (!isAndroid) {
      return const Stream<LiveLocationReading>.empty();
    }
    return _events.receiveBroadcastStream().map((event) {
      if (event is Map) {
        return LiveLocationReading.fromMap(event);
      }
      throw const FormatException('Invalid location event');
    });
  }

  Future<void> stopTracking() async {
    if (!isAndroid) return;
    try {
      await _method.invokeMethod<void>('stopTracking');
    } catch (_) {}
  }

  Future<bool> openLocationSettings() async {
    if (!isAndroid) return false;
    try {
      return await _method.invokeMethod<bool>('openLocationSettings') ?? false;
    } catch (_) {
      return false;
    }
  }
}
