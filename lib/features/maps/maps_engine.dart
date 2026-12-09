import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:latlong2/latlong.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Pure-Dart Open Location Code (Plus Code) encoder (Apache-2.0 spec).
/// Produces standard 10-character codes (`8+2` around `+`, ~14 m grid).
class PlusCodeEncoder {
  static const String _alphabet = '23456789CFGHJMPQRVWX';
  static const int _base = 20;
  static const int _gridResolution = 8000; // 1 / 0.000125°

  static String encode(double latitude, double longitude) {
    var lat = latitude.clamp(-90.0, 90.0);
    if (lat == 90.0) {
      lat = 89.999999;
    }
    var lon = longitude;
    while (lon < -180.0) {
      lon += 360.0;
    }
    while (lon >= 180.0) {
      lon -= 360.0;
    }

    var latInt = ((lat + 90.0) * _gridResolution).floor().clamp(
          0,
          180 * _gridResolution - 1,
        );
    var lonInt = ((lon + 180.0) * _gridResolution).floor().clamp(
          0,
          360 * _gridResolution - 1,
        );

    final latDigits = List<String>.filled(5, '');
    final lonDigits = List<String>.filled(5, '');
    for (var i = 4; i >= 0; i--) {
      latDigits[i] = _alphabet[latInt % _base];
      lonDigits[i] = _alphabet[lonInt % _base];
      latInt ~/= _base;
      lonInt ~/= _base;
    }

    final buf = StringBuffer();
    for (var i = 0; i < 4; i++) {
      buf
        ..write(latDigits[i])
        ..write(lonDigits[i]);
    }
    buf
      ..write('+')
      ..write(latDigits[4])
      ..write(lonDigits[4]);
    return buf.toString();
  }
}

enum TravelMode {
  drive('Drive', 'driving', 'auto', 'driving-car'),
  walk('Walk', 'foot', 'pedestrian', 'foot-walking'),
  cycle('Cycle', 'cycling', 'bicycle', 'cycling-regular'),
  transit('Transit', 'transit', 'transit', 'transit');

  const TravelMode(
    this.label,
    this.osrmProfile,
    this.valhallaCosting,
    this.orsProfile,
  );

  final String label;
  final String osrmProfile;
  final String valhallaCosting;
  final String orsProfile;
}

enum RoutingEngineKind {
  osrmPublic('OSRM Public Demo', 'https://router.project-osrm.org'),
  valhallaPublic('Valhalla (FOSSGIS)', 'https://valhalla1.openstreetmap.de'),
  customOsrm('Custom OSRM Server', ''),
  openRouteService('OpenRouteService', 'https://api.openrouteservice.org');

  const RoutingEngineKind(this.label, this.defaultBaseUrl);
  final String label;
  final String defaultBaseUrl;
}

enum GeocodingEngineKind {
  nominatim('Nominatim (OSM)', 'https://nominatim.openstreetmap.org'),
  photon('Photon (Komoot OSM)', 'https://photon.komoot.io');

  const GeocodingEngineKind(this.label, this.baseUrl);
  final String label;
  final String baseUrl;
}

class GeocodingResult {
  const GeocodingResult({
    required this.label,
    required this.subtitle,
    required this.point,
  });

  final String label;
  final String subtitle;
  final LatLng point;

  Map<String, dynamic> toJson() => {
        'label': label,
        'subtitle': subtitle,
        'lat': point.latitude,
        'lon': point.longitude,
      };

  factory GeocodingResult.fromJson(Map<String, dynamic> json) => GeocodingResult(
        label: (json['label'] as String?) ?? '',
        subtitle: (json['subtitle'] as String?) ?? '',
        point: LatLng(
          (json['lat'] as num).toDouble(),
          (json['lon'] as num).toDouble(),
        ),
      );
}

class RouteStep {
  const RouteStep({
    required this.instruction,
    required this.roadName,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.maneuverLocation,
    this.maneuverType = 'turn',
    this.modifier = '',
  });

  final String instruction;
  final String roadName;
  final double distanceMeters;
  final double durationSeconds;
  final LatLng maneuverLocation;
  final String maneuverType;
  final String modifier;
}

class ComputedRoute {
  const ComputedRoute({
    required this.summaryLabel,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.geometry,
    required this.steps,
    required this.engineName,
  });

  final String summaryLabel;
  final double distanceMeters;
  final double durationSeconds;
  final List<LatLng> geometry;
  final List<RouteStep> steps;
  final String engineName;
}

class TransitHandoffRequiredException implements Exception {
  const TransitHandoffRequiredException();

  @override
  String toString() =>
      'No free global public transit routing API is built in; open an external maps app for transit schedules.';
}

class RouteGeoMath {
  static const double _earthRadiusM = 6371000.0;

  static double haversineMeters(LatLng a, LatLng b) {
    final dLat = _rad(b.latitude - a.latitude);
    final dLon = _rad(b.longitude - a.longitude);
    final lat1 = _rad(a.latitude);
    final lat2 = _rad(b.latitude);
    final sinHalfLat = math.sin(dLat / 2);
    final sinHalfLon = math.sin(dLon / 2);
    final h = sinHalfLat * sinHalfLat +
        math.cos(lat1) * math.cos(lat2) * sinHalfLon * sinHalfLon;
    return 2 * _earthRadiusM * math.asin(math.sqrt(h.clamp(0.0, 1.0)));
  }

  /// Distance in meters from point [p] to polyline [line] using equirectangular
  /// local projection around [p].
  static double distanceToPolylineMeters(LatLng p, List<LatLng> line) {
    if (line.isEmpty) return double.infinity;
    if (line.length == 1) return haversineMeters(p, line.first);
    var best = double.infinity;
    for (var i = 0; i < line.length - 1; i++) {
      final d = _pointToSegmentMeters(p, line[i], line[i + 1]);
      if (d < best) best = d;
    }
    return best;
  }

  static double _pointToSegmentMeters(LatLng p, LatLng a, LatLng b) {
    final cosLat = math.cos(_rad(p.latitude));
    const degToM = 111319.9;
    final ax = (a.longitude - p.longitude) * cosLat * degToM;
    final ay = (a.latitude - p.latitude) * degToM;
    final bx = (b.longitude - p.longitude) * cosLat * degToM;
    final by = (b.latitude - p.latitude) * degToM;
    final dx = bx - ax;
    final dy = by - ay;
    final lenSq = dx * dx + dy * dy;
    if (lenSq <= 1e-6) {
      return math.sqrt(ax * ax + ay * ay);
    }
    final t = (-(ax * dx + ay * dy) / lenSq).clamp(0.0, 1.0);
    final cx = ax + t * dx;
    final cy = ay + t * dy;
    return math.sqrt(cx * cx + cy * cy);
  }

  /// Advances step index when user reaches within 35 m of next maneuver.
  static int nextStepIndex(
    LatLng currentPos,
    List<RouteStep> steps,
    int currentIdx,
  ) {
    if (steps.isEmpty) return 0;
    final clamped = currentIdx.clamp(0, steps.length - 1);
    if (clamped + 1 < steps.length) {
      final distNext = haversineMeters(
        currentPos,
        steps[clamped + 1].maneuverLocation,
      );
      if (distNext <= 35.0) {
        return clamped + 1;
      }
    }
    return clamped;
  }

  static String cardinalDirection(double deg) {
    const dirs = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    final idx = (((deg % 360) + 360) % 360 / 45.0).round() % 8;
    return dirs[idx];
  }

  static String formatDistance(double meters) {
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    final km = meters / 1000.0;
    return km >= 100 ? '${km.round()} km' : '${km.toStringAsFixed(1)} km';
  }

  static String formatDuration(double seconds) {
    final mins = (seconds / 60).round().clamp(1, 99999);
    if (mins < 60) return '$mins min';
    final h = mins ~/ 60;
    final m = mins % 60;
    return m == 0 ? '$h hr' : '$h hr $m min';
  }

  static double _rad(double deg) => deg * math.pi / 180.0;
}

/// Decodes Google/Valhalla/OSRM encoded polylines (precision 5 or 6).
List<LatLng> decodeEncodedPolyline(String encoded, {int precision = 5}) {
  final factor = math.pow(10, precision).toDouble();
  final points = <LatLng>[];
  var index = 0;
  var lat = 0;
  var lng = 0;

  while (index < encoded.length) {
    var b = 0;
    var shift = 0;
    var result = 0;
    do {
      b = encoded.codeUnitAt(index++) - 63;
      result |= (b & 0x1f) << shift;
      shift += 5;
    } while (b >= 0x20 && index < encoded.length);
    final dlat = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
    lat += dlat;

    shift = 0;
    result = 0;
    if (index >= encoded.length) break;
    do {
      b = encoded.codeUnitAt(index++) - 63;
      result |= (b & 0x1f) << shift;
      shift += 5;
    } while (b >= 0x20 && index < encoded.length);
    final dlng = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
    lng += dlng;

    points.add(LatLng(lat / factor, lng / factor));
  }
  return points;
}

class RouteResponseParsers {
  static List<ComputedRoute> parseOsrm(
    Map<String, dynamic> json, {
    String engineName = 'OSRM',
  }) {
    final routesRaw = json['routes'] as List<dynamic>? ?? const [];
    final out = <ComputedRoute>[];
    for (var idx = 0; idx < routesRaw.length; idx++) {
      final r = routesRaw[idx] as Map<String, dynamic>;
      final dist = (r['distance'] as num?)?.toDouble() ?? 0.0;
      final dur = (r['duration'] as num?)?.toDouble() ?? 0.0;

      final geomPoints = <LatLng>[];
      final geom = r['geometry'];
      if (geom is Map<String, dynamic>) {
        final coords = geom['coordinates'] as List<dynamic>? ?? const [];
        for (final c in coords) {
          if (c is List && c.length >= 2) {
            geomPoints.add(
              LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()),
            );
          }
        }
      } else if (geom is String && geom.isNotEmpty) {
        geomPoints.addAll(decodeEncodedPolyline(geom, precision: 5));
      }

      final steps = <RouteStep>[];
      final legs = r['legs'] as List<dynamic>? ?? const [];
      for (final legRaw in legs) {
        final leg = legRaw as Map<String, dynamic>;
        final rawSteps = leg['steps'] as List<dynamic>? ?? const [];
        for (final sRaw in rawSteps) {
          final s = sRaw as Map<String, dynamic>;
          final man = s['maneuver'] as Map<String, dynamic>? ?? const {};
          final mType = (man['type'] as String?) ?? 'turn';
          final mMod = (man['modifier'] as String?) ?? '';
          final loc = man['location'] as List<dynamic>? ?? const [];
          final mLatLng = loc.length >= 2
              ? LatLng((loc[1] as num).toDouble(), (loc[0] as num).toDouble())
              : (geomPoints.isNotEmpty
                  ? geomPoints.first
                  : const LatLng(0, 0));
          final road = (s['name'] as String?)?.trim() ?? '';
          final instruction = _buildOsrmInstruction(mType, mMod, road);
          steps.add(
            RouteStep(
              instruction: instruction,
              roadName: road,
              distanceMeters: (s['distance'] as num?)?.toDouble() ?? 0.0,
              durationSeconds: (s['duration'] as num?)?.toDouble() ?? 0.0,
              maneuverLocation: mLatLng,
              maneuverType: mType,
              modifier: mMod,
            ),
          );
        }
      }

      out.add(
        ComputedRoute(
          summaryLabel: idx == 0 ? 'Recommended Route' : 'Alternative ${idx + 1}',
          distanceMeters: dist,
          durationSeconds: dur,
          geometry: geomPoints,
          steps: steps,
          engineName: engineName,
        ),
      );
    }
    return out;
  }

  static String _buildOsrmInstruction(
    String type,
    String modifier,
    String road,
  ) {
    final onto = road.isNotEmpty ? ' onto $road' : '';
    switch (type) {
      case 'depart':
        return road.isNotEmpty ? 'Start on $road' : 'Start route';
      case 'arrive':
        return 'Arrive at destination';
      case 'roundabout':
      case 'rotary':
        return 'Take roundabout$onto';
      case 'fork':
        return 'Keep ${modifier.isEmpty ? "ahead" : modifier}$onto';
      case 'continue':
      case 'new name':
        return 'Continue${modifier.isEmpty ? "" : " $modifier"}$onto';
      default:
        final turn = modifier.isEmpty ? type : 'Turn $modifier';
        return '${turn[0].toUpperCase()}${turn.substring(1)}$onto';
    }
  }

  static List<ComputedRoute> parseValhalla(Map<String, dynamic> json) {
    final results = <ComputedRoute>[];
    void parseTrip(Map<String, dynamic> trip, int index) {
      final summary = trip['summary'] as Map<String, dynamic>? ?? const {};
      // With units=kilometers, Valhalla returns length in km and time in seconds.
      final distM = ((summary['length'] as num?)?.toDouble() ?? 0.0) * 1000.0;
      final durS = (summary['time'] as num?)?.toDouble() ?? 0.0;
      final geom = <LatLng>[];
      final steps = <RouteStep>[];

      final legs = trip['legs'] as List<dynamic>? ?? const [];
      for (final legRaw in legs) {
        final leg = legRaw as Map<String, dynamic>;
        final shape = leg['shape'] as String? ?? '';
        final decoded = shape.isNotEmpty
            ? decodeEncodedPolyline(shape, precision: 6)
            : const <LatLng>[];
        geom.addAll(decoded);
        final maneuvers = leg['maneuvers'] as List<dynamic>? ?? const [];
        for (final mRaw in maneuvers) {
          final m = mRaw as Map<String, dynamic>;
          final bIdx = (m['begin_shape_index'] as num?)?.toInt() ?? 0;
          final pt = (bIdx >= 0 && bIdx < decoded.length)
              ? decoded[bIdx]
              : (decoded.isNotEmpty ? decoded.first : const LatLng(0, 0));
          final names = m['street_names'] as List<dynamic>? ?? const [];
          steps.add(
            RouteStep(
              instruction: (m['instruction'] as String?) ?? 'Continue',
              roadName: names.isNotEmpty ? names.first.toString() : '',
              distanceMeters: ((m['length'] as num?)?.toDouble() ?? 0.0) * 1000.0,
              durationSeconds: (m['time'] as num?)?.toDouble() ?? 0.0,
              maneuverLocation: pt,
            ),
          );
        }
      }

      results.add(
        ComputedRoute(
          summaryLabel:
              index == 0 ? 'Recommended Route' : 'Alternative ${index + 1}',
          distanceMeters: distM,
          durationSeconds: durS,
          geometry: geom,
          steps: steps,
          engineName: 'Valhalla',
        ),
      );
    }

    final trip = json['trip'] as Map<String, dynamic>?;
    if (trip != null) parseTrip(trip, 0);
    final alts = json['alternates'] as List<dynamic>? ?? const [];
    for (var i = 0; i < alts.length; i++) {
      final altTrip = (alts[i] as Map<String, dynamic>)['trip']
          as Map<String, dynamic>?;
      if (altTrip != null) parseTrip(altTrip, i + 1);
    }
    return results;
  }

  static List<ComputedRoute> parseOpenRouteService(Map<String, dynamic> json) {
    final features = json['features'] as List<dynamic>? ?? const [];
    final routes = <ComputedRoute>[];
    for (var i = 0; i < features.length; i++) {
      final feat = features[i] as Map<String, dynamic>;
      final geomObj = feat['geometry'] as Map<String, dynamic>? ?? const {};
      final coords = geomObj['coordinates'] as List<dynamic>? ?? const [];
      final pts = <LatLng>[
        for (final c in coords)
          if (c is List && c.length >= 2)
            LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()),
      ];
      final props = feat['properties'] as Map<String, dynamic>? ?? const {};
      final summary = props['summary'] as Map<String, dynamic>? ?? const {};
      final steps = <RouteStep>[];
      final segments = props['segments'] as List<dynamic>? ?? const [];
      for (final segRaw in segments) {
        final seg = segRaw as Map<String, dynamic>;
        final rawSteps = seg['steps'] as List<dynamic>? ?? const [];
        for (final sRaw in rawSteps) {
          final s = sRaw as Map<String, dynamic>;
          final wp = s['way_points'] as List<dynamic>? ?? const [];
          final idx = wp.isNotEmpty ? (wp.first as num).toInt() : 0;
          final pt = (idx >= 0 && idx < pts.length)
              ? pts[idx]
              : (pts.isNotEmpty ? pts.first : const LatLng(0, 0));
          steps.add(
            RouteStep(
              instruction: (s['instruction'] as String?) ?? 'Continue',
              roadName: (s['name'] as String?) ?? '',
              distanceMeters: (s['distance'] as num?)?.toDouble() ?? 0.0,
              durationSeconds: (s['duration'] as num?)?.toDouble() ?? 0.0,
              maneuverLocation: pt,
            ),
          );
        }
      }
      routes.add(
        ComputedRoute(
          summaryLabel: i == 0 ? 'Recommended Route' : 'Alternative ${i + 1}',
          distanceMeters: (summary['distance'] as num?)?.toDouble() ?? 0.0,
          durationSeconds: (summary['duration'] as num?)?.toDouble() ?? 0.0,
          geometry: pts,
          steps: steps,
          engineName: 'OpenRouteService',
        ),
      );
    }
    return routes;
  }
}

/// Rate-limited, cached geocoding & reverse-geocoding client respecting
/// OpenStreetMap Nominatim (max 1 req/s, User-Agent) and Photon policies.
class GeocodingService {
  GeocodingService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 8),
                receiveTimeout: const Duration(seconds: 8),
                headers: const {
                  'User-Agent': 'NEXORA-Android/0.1.0 (com.nexora.app)',
                },
              ),
            );

  final Dio _dio;
  final Map<String, List<GeocodingResult>> _searchCache = {};
  final Map<String, String> _reverseCache = {};
  DateTime _lastNominatimCall = DateTime.fromMillisecondsSinceEpoch(0);

  Future<void> _respectRateLimit(GeocodingEngineKind engine) async {
    if (engine != GeocodingEngineKind.nominatim) return;
    final elapsed = DateTime.now().difference(_lastNominatimCall);
    const minInterval = Duration(milliseconds: 1100);
    if (elapsed < minInterval) {
      await Future<void>.delayed(minInterval - elapsed);
    }
    _lastNominatimCall = DateTime.now();
  }

  Future<List<GeocodingResult>> autocomplete(
    String query, {
    required GeocodingEngineKind engine,
    LatLng? biasCenter,
    int limit = 6,
  }) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return const [];
    final key = '${engine.name}:${trimmed.toLowerCase()}';
    final cached = _searchCache[key];
    if (cached != null) return cached;

    await _respectRateLimit(engine);
    if (engine == GeocodingEngineKind.photon) {
      final res = await _dio.get<dynamic>(
        '${engine.baseUrl}/api/',
        queryParameters: {
          'q': trimmed,
          'limit': limit,
          if (biasCenter != null) 'lat': biasCenter.latitude,
          if (biasCenter != null) 'lon': biasCenter.longitude,
        },
      );
      final map = res.data is String
          ? jsonDecode(res.data as String) as Map<String, dynamic>
          : res.data as Map<String, dynamic>;
      final parsed = parsePhotonResponse(map);
      _rememberSearch(key, parsed);
      return parsed;
    }

    final res = await _dio.get<dynamic>(
      '${engine.baseUrl}/search',
      queryParameters: {
        'q': trimmed,
        'format': 'jsonv2',
        'limit': limit,
      },
    );
    final list = res.data is String
        ? jsonDecode(res.data as String) as List<dynamic>
        : res.data as List<dynamic>;
    final parsed = parseNominatimList(list);
    _rememberSearch(key, parsed);
    return parsed;
  }

  Future<String?> reverseGeocode(LatLng point) async {
    final key =
        '${point.latitude.toStringAsFixed(4)},${point.longitude.toStringAsFixed(4)}';
    final cached = _reverseCache[key];
    if (cached != null) return cached;

    await _respectRateLimit(GeocodingEngineKind.nominatim);
    try {
      final res = await _dio.get<dynamic>(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'lat': point.latitude,
          'lon': point.longitude,
          'format': 'jsonv2',
        },
      );
      final map = res.data is String
          ? jsonDecode(res.data as String) as Map<String, dynamic>
          : res.data as Map<String, dynamic>;
      final display = (map['display_name'] as String?)?.trim();
      if (display != null && display.isNotEmpty) {
        if (_reverseCache.length > 64) {
          _reverseCache.remove(_reverseCache.keys.first);
        }
        _reverseCache[key] = display;
        return display;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  void _rememberSearch(String key, List<GeocodingResult> items) {
    if (_searchCache.length > 48) {
      _searchCache.remove(_searchCache.keys.first);
    }
    _searchCache[key] = items;
  }

  static List<GeocodingResult> parseNominatimList(List<dynamic> list) {
    final out = <GeocodingResult>[];
    for (final raw in list) {
      final item = raw as Map<String, dynamic>;
      final lat = double.tryParse(item['lat']?.toString() ?? '');
      final lon = double.tryParse(item['lon']?.toString() ?? '');
      if (lat == null || lon == null) continue;
      final full = (item['display_name'] as String?) ?? '';
      final parts = full.split(',').map((e) => e.trim()).toList();
      final label = (item['name'] as String?)?.trim().isNotEmpty == true
          ? (item['name'] as String).trim()
          : (parts.isNotEmpty ? parts.first : full);
      final subtitle = parts.length > 1 ? parts.skip(1).take(3).join(', ') : '';
      out.add(
        GeocodingResult(
          label: label,
          subtitle: subtitle,
          point: LatLng(lat, lon),
        ),
      );
    }
    return out;
  }

  static List<GeocodingResult> parsePhotonResponse(Map<String, dynamic> map) {
    final features = map['features'] as List<dynamic>? ?? const [];
    final out = <GeocodingResult>[];
    for (final raw in features) {
      final f = raw as Map<String, dynamic>;
      final geom = f['geometry'] as Map<String, dynamic>? ?? const {};
      final coords = geom['coordinates'] as List<dynamic>? ?? const [];
      if (coords.length < 2) continue;
      final lon = (coords[0] as num).toDouble();
      final lat = (coords[1] as num).toDouble();
      final props = f['properties'] as Map<String, dynamic>? ?? const {};
      final name = (props['name'] as String?)?.trim() ??
          (props['street'] as String?) ??
          '${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)}';
      final subtitle = [
        props['city'],
        props['state'],
        props['country'],
      ].whereType<String>().where((s) => s.isNotEmpty).join(', ');
      out.add(
        GeocodingResult(
          label: name,
          subtitle: subtitle,
          point: LatLng(lat, lon),
        ),
      );
    }
    return out;
  }
}

class RoutingService {
  RoutingService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 12),
                receiveTimeout: const Duration(seconds: 12),
                headers: const {
                  'User-Agent': 'NEXORA-Android/0.1.0 (com.nexora.app)',
                },
              ),
            );

  final Dio _dio;

  Future<List<ComputedRoute>> computeRoutes({
    required LatLng start,
    required LatLng end,
    required TravelMode mode,
    required RoutingEngineKind engine,
    String customBaseUrl = '',
    String orsApiKey = '',
  }) async {
    if (mode == TravelMode.transit) {
      throw const TransitHandoffRequiredException();
    }

    switch (engine) {
      case RoutingEngineKind.osrmPublic:
      case RoutingEngineKind.customOsrm:
        final base = (engine == RoutingEngineKind.customOsrm &&
                customBaseUrl.trim().isNotEmpty)
            ? customBaseUrl.trim().replaceAll(RegExp(r'/+$'), '')
            : RoutingEngineKind.osrmPublic.defaultBaseUrl;
        final url =
            '$base/route/v1/${mode.osrmProfile}/${start.longitude},${start.latitude};${end.longitude},${end.latitude}';
        final res = await _dio.get<dynamic>(
          url,
          queryParameters: const {
            'overview': 'full',
            'geometries': 'geojson',
            'steps': 'true',
            'alternatives': 'true',
          },
        );
        final json = res.data is String
            ? jsonDecode(res.data as String) as Map<String, dynamic>
            : res.data as Map<String, dynamic>;
        return RouteResponseParsers.parseOsrm(json, engineName: engine.label);

      case RoutingEngineKind.valhallaPublic:
        final base = customBaseUrl.trim().isNotEmpty
            ? customBaseUrl.trim().replaceAll(RegExp(r'/+$'), '')
            : RoutingEngineKind.valhallaPublic.defaultBaseUrl;
        final res = await _dio.post<dynamic>(
          '$base/route',
          data: {
            'locations': [
              {'lat': start.latitude, 'lon': start.longitude},
              {'lat': end.latitude, 'lon': end.longitude},
            ],
            'costing': mode.valhallaCosting,
            'alternates': 2,
            'directions_options': {'units': 'kilometers'},
          },
        );
        final json = res.data is String
            ? jsonDecode(res.data as String) as Map<String, dynamic>
            : res.data as Map<String, dynamic>;
        return RouteResponseParsers.parseValhalla(json);

      case RoutingEngineKind.openRouteService:
        final base = customBaseUrl.trim().isNotEmpty
            ? customBaseUrl.trim().replaceAll(RegExp(r'/+$'), '')
            : RoutingEngineKind.openRouteService.defaultBaseUrl;
        final res = await _dio.post<dynamic>(
          '$base/v2/directions/${mode.orsProfile}/geojson',
          options: Options(
            headers: {
              if (orsApiKey.trim().isNotEmpty)
                'Authorization': orsApiKey.trim(),
            },
          ),
          data: {
            'coordinates': [
              [start.longitude, start.latitude],
              [end.longitude, end.latitude],
            ],
            'instructions': true,
          },
        );
        final json = res.data is String
            ? jsonDecode(res.data as String) as Map<String, dynamic>
            : res.data as Map<String, dynamic>;
        return RouteResponseParsers.parseOpenRouteService(json);
    }
  }
}

class MapsSearchHistoryItem {
  const MapsSearchHistoryItem({
    required this.label,
    required this.subtitle,
    required this.latitude,
    required this.longitude,
    required this.searchedAt,
  });

  final String label;
  final String subtitle;
  final double latitude;
  final double longitude;
  final DateTime searchedAt;

  LatLng get point => LatLng(latitude, longitude);

  Map<String, dynamic> toJson() => {
        'label': label,
        'subtitle': subtitle,
        'lat': latitude,
        'lon': longitude,
        'ts': searchedAt.toIso8601String(),
      };

  factory MapsSearchHistoryItem.fromJson(Map<String, dynamic> json) =>
      MapsSearchHistoryItem(
        label: (json['label'] as String?) ?? 'Place',
        subtitle: (json['subtitle'] as String?) ?? '',
        latitude: (json['lat'] as num).toDouble(),
        longitude: (json['lon'] as num).toDouble(),
        searchedAt: DateTime.tryParse((json['ts'] as String?) ?? '') ??
            DateTime.now().toUtc(),
      );
}

class MapsHistoryStore {
  static Future<File> _file() async {
    final dir = await getApplicationSupportDirectory();
    return File(p.join(dir.path, 'maps_search_history.json'));
  }

  static Future<List<MapsSearchHistoryItem>> load() async {
    try {
      final f = await _file();
      if (!f.existsSync()) return const [];
      final raw = jsonDecode(await f.readAsString()) as List<dynamic>;
      return raw
          .map((e) => MapsSearchHistoryItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<List<MapsSearchHistoryItem>> addEntry(
    MapsSearchHistoryItem item,
  ) async {
    final current = List<MapsSearchHistoryItem>.from(await load());
    current.removeWhere(
      (e) =>
          (e.latitude - item.latitude).abs() < 0.0005 &&
          (e.longitude - item.longitude).abs() < 0.0005,
    );
    current.insert(0, item);
    if (current.length > 30) {
      current.removeRange(30, current.length);
    }
    try {
      final f = await _file();
      await f.writeAsString(jsonEncode(current.map((e) => e.toJson()).toList()));
    } catch (_) {}
    return current;
  }

  static Future<List<MapsSearchHistoryItem>> deleteAt(int index) async {
    final current = List<MapsSearchHistoryItem>.from(await load());
    if (index >= 0 && index < current.length) {
      current.removeAt(index);
      try {
        final f = await _file();
        await f.writeAsString(jsonEncode(current.map((e) => e.toJson()).toList()));
      } catch (_) {}
    }
    return current;
  }

  static Future<void> clearAll() async {
    try {
      final f = await _file();
      if (f.existsSync()) await f.delete();
    } catch (_) {}
  }
}
