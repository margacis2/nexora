import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/providers/core_providers.dart';
import '../../core/database/app_database.dart';
import 'location_service.dart';
import 'maps_engine.dart';

final Uint8List _transparentPngBytes = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

/// Disk-backed OpenStreetMap tile provider with optional offline-only mode.
class CachingOsmTileProvider extends TileProvider {
  CachingOsmTileProvider({
    required this.cacheDir,
    this.offlineOnly = false,
  });

  final Directory cacheDir;
  final bool offlineOnly;

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    final tileFile = File(
      p.join(
        cacheDir.path,
        '${coordinates.z}',
        '${coordinates.x}',
        '${coordinates.y}.png',
      ),
    );
    if (tileFile.existsSync()) {
      return FileImage(tileFile);
    }
    if (offlineOnly) {
      return MemoryImage(_transparentPngBytes);
    }
    final url =
        'https://tile.openstreetmap.org/${coordinates.z}/${coordinates.x}/${coordinates.y}.png';
    return NetworkImage(
      url,
      headers: const {'User-Agent': 'NEXORA-Android/0.1.0 (com.nexora.app)'},
    );
  }
}

/// Interactive Maps & Explore module built on `flutter_map` + OpenStreetMap
/// data, foreground high-accuracy Android location tracking, multi-engine
/// routing (OSRM/Valhalla/OpenRouteService), turn-by-turn guidance, Plus Codes,
/// saved places, search history, and offline tile cache controls.
class MapsScreen extends ConsumerStatefulWidget {
  const MapsScreen({
    super.key,
    this.locationService = const LocationService(),
    this.offlineMapForTesting = false,
  });

  final LocationService locationService;
  final bool offlineMapForTesting;

  @override
  ConsumerState<MapsScreen> createState() => _MapsScreenState();
}

enum _AutocompleteTarget { explore, start, destination }

class _MapsScreenState extends ConsumerState<MapsScreen> {
  static const _routingEngineKey = 'maps_routing_engine_v1';
  static const _geocodingEngineKey = 'maps_geocoding_engine_v1';
  static const _customRoutingUrlKey = 'maps_custom_routing_url_v1';
  static const _orsSecretRef = 'maps_ors_api_key_v1';
  static const _offlineOnlyKey = 'maps_offline_only_v1';

  final MapController _mapCtrl = MapController();
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _startCtrl = TextEditingController();
  final TextEditingController _destCtrl = TextEditingController();

  final GeocodingService _geocoder = GeocodingService();
  final RoutingService _router = RoutingService();

  LatLng _center = const LatLng(37.7749, -122.4194);
  double _zoom = 13.0;

  // Selected / target marker state
  LatLng? _selectedTarget;
  String? _selectedName;
  String? _selectedAddress;

  // Live location & tracking state
  LiveLocationReading? _liveLocation;
  StreamSubscription<LiveLocationReading>? _locSub;
  bool _trackingActive = false;
  bool _followMe = true;
  bool _poorAccuracyDismissed = false;

  // Search & Directions state
  bool _directionsOpen = false;
  LatLng? _routeStartPoint;
  String _routeStartLabel = '';
  LatLng? _routeDestPoint;
  String _routeDestLabel = '';
  TravelMode _travelMode = TravelMode.drive;
  List<ComputedRoute> _routes = const [];
  int _selectedRouteIdx = 0;
  bool _routingBusy = false;

  // Navigation guidance state
  bool _navigating = false;
  int _navStepIndex = 0;
  double? _distToNextManeuverM;
  bool _offRouteAlert = false;

  // Autocomplete suggestions
  Timer? _debounce;
  _AutocompleteTarget? _activeInputTarget;
  List<GeocodingResult> _suggestions = const [];
  bool _searching = false;

  // Settings & cache state
  RoutingEngineKind _routingEngine = RoutingEngineKind.osrmPublic;
  GeocodingEngineKind _geocodingEngine = GeocodingEngineKind.nominatim;
  String _customRoutingUrl = '';
  String _orsApiKey = '';
  bool _offlineOnlyTiles = false;
  Directory? _tileCacheDir;
  int _cachedTileCount = 0;
  int _cachedTileBytes = 0;
  bool _cachingTiles = false;
  List<MapsSearchHistoryItem> _history = const [];

  @override
  void initState() {
    super.initState();
    _offlineOnlyTiles = widget.offlineMapForTesting;
    _initStateAsync();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _locSub?.cancel();
    widget.locationService.stopTracking();
    _searchCtrl.dispose();
    _startCtrl.dispose();
    _destCtrl.dispose();
    _mapCtrl.dispose();
    super.dispose();
  }

  Future<void> _initStateAsync() async {
    await _initCacheDir();
    final history = await MapsHistoryStore.load();
    final db = ref.read(appDatabaseProvider);
    final sec = ref.read(securityServiceProvider);

    final rKindRaw = await db.getSetting(_routingEngineKey);
    final gKindRaw = await db.getSetting(_geocodingEngineKey);
    final customUrl = await db.getSetting(_customRoutingUrlKey) ?? '';
    final offRaw = await db.getSetting(_offlineOnlyKey);
    final orsKey = await sec.readSecret(_orsSecretRef) ?? '';

    if (!mounted) return;
    setState(() {
      _history = history;
      if (rKindRaw != null) {
        _routingEngine = RoutingEngineKind.values.firstWhere(
          (e) => e.name == rKindRaw,
          orElse: () => RoutingEngineKind.osrmPublic,
        );
      }
      if (gKindRaw != null) {
        _geocodingEngine = GeocodingEngineKind.values.firstWhere(
          (e) => e.name == gKindRaw,
          orElse: () => GeocodingEngineKind.nominatim,
        );
      }
      _customRoutingUrl = customUrl;
      _orsApiKey = orsKey;
      if (!widget.offlineMapForTesting && offRaw != null) {
        _offlineOnlyTiles = offRaw == 'true';
      }
    });
  }

  Future<void> _initCacheDir() async {
    final cache = await getApplicationCacheDirectory();
    final dir = Directory(p.join(cache.path, 'osm_tiles'));
    await dir.create(recursive: true);
    var count = 0;
    var bytes = 0;
    await for (final entity in dir.list(recursive: true, followLinks: false)) {
      if (entity is File) {
        count++;
        try {
          bytes += entity.lengthSync();
        } catch (_) {}
      }
    }
    if (mounted) {
      setState(() {
        _tileCacheDir = dir;
        _cachedTileCount = count;
        _cachedTileBytes = bytes;
      });
    }
  }

  // ---------------------------------------------------------------------------
  // Live Location & Tracking
  // ---------------------------------------------------------------------------

  Future<void> _toggleMyLocation() async {
    if (_trackingActive) {
      if (_liveLocation != null) {
        _followMe = true;
        _center = _liveLocation!.latLng;
        _zoom = _zoom < 15 ? 16 : _zoom;
        _mapCtrl.move(_center, _zoom);
      }
      return;
    }

    final bridge = ref.read(androidPlatformBridgeProvider);
    final status =
        await widget.locationService.requestForegroundPermissionWithRationale(
      context,
      bridge,
    );
    if (!status.hasAny) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Location permission is needed to show live GPS.'),
          ),
        );
      }
      return;
    }

    setState(() {
      _trackingActive = true;
      _followMe = true;
      _poorAccuracyDismissed = false;
    });

    final single = await widget.locationService.getCurrentLocation();
    if (single != null && mounted) {
      _handleLocationReading(single, forceMove: true);
    }

    await _locSub?.cancel();
    _locSub = widget.locationService.watchLocation().listen(
      (reading) {
        if (!mounted) return;
        _handleLocationReading(reading);
      },
      onError: (_) {
        if (mounted) setState(() => _trackingActive = false);
      },
    );
  }

  Future<void> _stopTracking() async {
    await _locSub?.cancel();
    _locSub = null;
    await widget.locationService.stopTracking();
    if (mounted) {
      setState(() {
        _trackingActive = false;
        _navigating = false;
      });
    }
  }

  void _handleLocationReading(
    LiveLocationReading reading, {
    bool forceMove = false,
  }) {
    setState(() {
      _liveLocation = reading;
      if (_followMe || forceMove) {
        _center = reading.latLng;
      }
      if (_navigating && _routes.isNotEmpty) {
        final activeRoute = _routes[_selectedRouteIdx];
        final nextIdx = RouteGeoMath.nextStepIndex(
          reading.latLng,
          activeRoute.steps,
          _navStepIndex,
        );
        _navStepIndex = nextIdx;
        if (nextIdx < activeRoute.steps.length) {
          _distToNextManeuverM = RouteGeoMath.haversineMeters(
            reading.latLng,
            activeRoute.steps[nextIdx].maneuverLocation,
          );
        }
        final offDist = RouteGeoMath.distanceToPolylineMeters(
          reading.latLng,
          activeRoute.geometry,
        );
        _offRouteAlert = offDist > 80.0;
      }
    });
    if (_followMe || forceMove) {
      _mapCtrl.move(reading.latLng, _zoom < 15 ? 16 : _zoom);
    }
  }

  // ---------------------------------------------------------------------------
  // Autocomplete, Search & History
  // ---------------------------------------------------------------------------

  void _onQueryChanged(_AutocompleteTarget target, String text) {
    _activeInputTarget = target;
    _debounce?.cancel();
    final trimmed = text.trim();
    if (trimmed.length < 2) {
      setState(() => _suggestions = const []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 550), () async {
      await _runAutocomplete(trimmed);
    });
  }

  Future<void> _runAutocomplete(String q) async {
    final db = ref.read(appDatabaseProvider);
    final localMatches = <GeocodingResult>[];
    final bookmarks = await db.select(db.mapBookmarks).get();
    for (final b in bookmarks) {
      if (b.name.toLowerCase().contains(q.toLowerCase())) {
        localMatches.add(
          GeocodingResult(
            label: b.name,
            subtitle: 'Saved Bookmark',
            point: LatLng(b.latitude, b.longitude),
          ),
        );
      }
    }
    for (final h in _history) {
      if (h.label.toLowerCase().contains(q.toLowerCase()) &&
          !localMatches.any((m) => m.label == h.label)) {
        localMatches.add(
          GeocodingResult(
            label: h.label,
            subtitle: 'Recent Search',
            point: h.point,
          ),
        );
      }
    }

    if (mounted) {
      setState(() {
        _suggestions = localMatches.take(4).toList();
        _searching = !_offlineOnlyTiles;
      });
    }

    if (_offlineOnlyTiles) return;
    try {
      final online = await _geocoder.autocomplete(
        q,
        engine: _geocodingEngine,
        biasCenter: _liveLocation?.latLng ?? _center,
      );
      if (!mounted) return;
      final merged = <GeocodingResult>[...localMatches];
      for (final item in online) {
        if (!merged.any(
          (m) =>
              RouteGeoMath.haversineMeters(m.point, item.point) < 40 &&
              m.label == item.label,
        )) {
          merged.add(item);
        }
      }
      setState(() {
        _suggestions = merged.take(8).toList();
      });
    } catch (_) {
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _selectSuggestion(GeocodingResult res) async {
    final target = _activeInputTarget ?? _AutocompleteTarget.explore;
    setState(() {
      _suggestions = const [];
      _activeInputTarget = null;
    });

    final nextHist = await MapsHistoryStore.addEntry(
      MapsSearchHistoryItem(
        label: res.label,
        subtitle: res.subtitle,
        latitude: res.point.latitude,
        longitude: res.point.longitude,
        searchedAt: DateTime.now().toUtc(),
      ),
    );
    if (mounted) setState(() => _history = nextHist);

    if (target == _AutocompleteTarget.start) {
      setState(() {
        _routeStartPoint = res.point;
        _routeStartLabel = res.label;
        _startCtrl.text = res.label;
      });
      return;
    }
    if (target == _AutocompleteTarget.destination) {
      setState(() {
        _routeDestPoint = res.point;
        _routeDestLabel = res.label;
        _destCtrl.text = res.label;
      });
      return;
    }

    _selectMapLocation(
      res.point,
      name: res.label,
      address: res.subtitle.isEmpty ? null : res.subtitle,
      moveCamera: true,
    );
  }

  Future<void> _submitExploreSearch() async {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return;
    _activeInputTarget = _AutocompleteTarget.explore;
    await _runAutocomplete(q);
    if (_suggestions.isNotEmpty) {
      await _selectSuggestion(_suggestions.first);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No location found for "$q".')),
      );
    }
  }

  void _selectMapLocation(
    LatLng point, {
    String? name,
    String? address,
    bool moveCamera = false,
  }) {
    setState(() {
      _followMe = false;
      _selectedTarget = point;
      _selectedName = name ??
          '${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)}';
      _selectedAddress = address;
      if (moveCamera) {
        _center = point;
        _zoom = 15.0;
      }
    });
    if (moveCamera) {
      _mapCtrl.move(point, 15.0);
    }
    if (address == null && !_offlineOnlyTiles) {
      _geocoder.reverseGeocode(point).then((resolved) {
        if (!mounted || resolved == null) return;
        if (_selectedTarget == point) {
          setState(() => _selectedAddress = resolved);
        }
      });
    }
  }

  // ---------------------------------------------------------------------------
  // Directions & Turn-by-Turn Navigation
  // ---------------------------------------------------------------------------

  void _openDirectionsWithTarget(LatLng? target, String? label) {
    setState(() {
      _directionsOpen = true;
      _suggestions = const [];
      if (_routeStartPoint == null && _liveLocation != null) {
        _routeStartPoint = _liveLocation!.latLng;
        _routeStartLabel = 'My Location';
        _startCtrl.text = 'My Location';
      }
      if (target != null) {
        _routeDestPoint = target;
        _routeDestLabel = label ??
            '${target.latitude.toStringAsFixed(4)}, ${target.longitude.toStringAsFixed(4)}';
        _destCtrl.text = _routeDestLabel;
      }
    });
  }

  Future<void> _useMyLocationAsStart() async {
    if (_liveLocation == null) {
      await _toggleMyLocation();
    }
    final loc = _liveLocation;
    if (loc == null) return;
    setState(() {
      _routeStartPoint = loc.latLng;
      _routeStartLabel = 'My Location';
      _startCtrl.text = 'My Location';
      _suggestions = const [];
    });
  }

  void _swapStartAndDestination() {
    setState(() {
      final tmpPt = _routeStartPoint;
      final tmpLbl = _routeStartLabel;
      final tmpTxt = _startCtrl.text;

      _routeStartPoint = _routeDestPoint;
      _routeStartLabel = _routeDestLabel;
      _startCtrl.text = _destCtrl.text;

      _routeDestPoint = tmpPt;
      _routeDestLabel = tmpLbl;
      _destCtrl.text = tmpTxt;
    });
  }

  Future<void> _calculateRoutes() async {
    if (_travelMode == TravelMode.transit) {
      await _openExternalNavigation(
        _routeDestPoint ?? _selectedTarget ?? _center,
        _routeDestLabel.isNotEmpty ? _routeDestLabel : _selectedName,
      );
      return;
    }

    // Resolve text queries if user typed an address without tapping suggestion
    if (_routeStartPoint == null && _startCtrl.text.trim().isNotEmpty) {
      final hits = await _geocoder.autocomplete(
        _startCtrl.text.trim(),
        engine: _geocodingEngine,
      );
      if (hits.isNotEmpty) {
        _routeStartPoint = hits.first.point;
        _routeStartLabel = hits.first.label;
      }
    }
    if (_routeDestPoint == null && _destCtrl.text.trim().isNotEmpty) {
      final hits = await _geocoder.autocomplete(
        _destCtrl.text.trim(),
        engine: _geocodingEngine,
      );
      if (hits.isNotEmpty) {
        _routeDestPoint = hits.first.point;
        _routeDestLabel = hits.first.label;
      }
    }

    final start = _routeStartPoint ?? _liveLocation?.latLng ?? _center;
    final end = _routeDestPoint ?? _selectedTarget;
    if (end == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pick or enter a destination first.')),
        );
      }
      return;
    }

    setState(() {
      _routingBusy = true;
      _suggestions = const [];
    });

    try {
      final computed = await _router.computeRoutes(
        start: start,
        end: end,
        mode: _travelMode,
        engine: _routingEngine,
        customBaseUrl: _customRoutingUrl,
        orsApiKey: _orsApiKey,
      );
      if (!mounted) return;
      if (computed.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No route returned by routing server.')),
        );
      } else {
        setState(() {
          _routes = computed;
          _selectedRouteIdx = 0;
          _navigating = false;
          _navStepIndex = 0;
          _offRouteAlert = false;
          _followMe = false;
        });
        if (computed.first.geometry.isNotEmpty) {
          final mid = computed.first.geometry[computed.first.geometry.length ~/ 2];
          _mapCtrl.move(mid, 13.0);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Routing failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _routingBusy = false);
    }
  }

  Future<void> _startNavigationFlow() async {
    if (_routes.isEmpty) return;
    final modeChoice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Start Navigation',
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.navigation_rounded),
                title: const Text('In-App Step Guidance'),
                subtitle: const Text(
                  'Tracks your live GPS position along steps & warns if off-route.',
                ),
                onTap: () => Navigator.pop(ctx, 'inapp'),
              ),
              ListTile(
                leading: const Icon(Icons.open_in_new_rounded),
                title: const Text('Handoff to External Nav App'),
                subtitle: const Text(
                  'Organic Maps, OsmAnd, Google Maps (voice & offline routing).',
                ),
                onTap: () => Navigator.pop(ctx, 'external'),
              ),
            ],
          ),
        ),
      ),
    );

    if (modeChoice == 'external') {
      await _openExternalNavigation(
        _routeDestPoint ?? _selectedTarget ?? _center,
        _routeDestLabel.isNotEmpty ? _routeDestLabel : _selectedName,
      );
      return;
    }
    if (modeChoice != 'inapp') return;

    if (!_trackingActive) {
      await _toggleMyLocation();
    }
    if (!mounted) return;
    setState(() {
      _navigating = true;
      _directionsOpen = false;
      _navStepIndex = 0;
      _followMe = true;
      if (_liveLocation != null && _routes[_selectedRouteIdx].steps.isNotEmpty) {
        _distToNextManeuverM = RouteGeoMath.haversineMeters(
          _liveLocation!.latLng,
          _routes[_selectedRouteIdx].steps.first.maneuverLocation,
        );
      }
    });
  }

  Future<void> _openExternalNavigation(LatLng target, String? label) async {
    final encoded = Uri.encodeQueryComponent(label ?? 'Destination');
    final geoUri =
        'geo:${target.latitude},${target.longitude}?q=${target.latitude},${target.longitude}($encoded)';
    final bridge = ref.read(androidPlatformBridgeProvider);
    final launched = await bridge.launchExternalIntent(geoUri);
    if (!launched) {
      await launchUrl(
        Uri.parse(
          'https://www.openstreetmap.org/?mlat=${target.latitude}&mlon=${target.longitude}#map=15/${target.latitude}/${target.longitude}',
        ),
        mode: LaunchMode.externalApplication,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Bookmarks, Location Detail Sheet, Steps & Settings Sheets
  // ---------------------------------------------------------------------------

  Future<void> _saveBookmark(LatLng target, [String? suggestedName]) async {
    final ctrl = TextEditingController(
      text: suggestedName ?? _selectedName ?? 'Pinned Place',
    );
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Save Place Bookmark'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'Place name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (name == null || name.isEmpty) return;

    final db = ref.read(appDatabaseProvider);
    await db.into(db.mapBookmarks).insert(
          MapBookmarksCompanion.insert(
            name: name,
            latitude: target.latitude,
            longitude: target.longitude,
            createdAt: DateTime.now().toUtc(),
          ),
        );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved "$name" to Bookmarks.')),
      );
    }
  }

  Future<void> _openLocationDetailSheet({
    required LatLng point,
    required String title,
    LiveLocationReading? reading,
  }) async {
    final plusCode = PlusCodeEncoder.encode(point.latitude, point.longitude);
    final coordsStr =
        '${point.latitude.toStringAsFixed(6)}, ${point.longitude.toStringAsFixed(6)}';
    var resolvedAddress = _selectedAddress;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title, style: Theme.of(ctx).textTheme.titleMedium),
                if (resolvedAddress != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    resolvedAddress!,
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: SelectableText('Coords: $coordsStr'),
                            ),
                            IconButton(
                              tooltip: 'Copy coordinates',
                              icon: const Icon(Icons.copy_rounded, size: 18),
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: coordsStr));
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  const SnackBar(
                                    content: Text('Coordinates copied'),
                                  ),
                                );
                              },
                            ),
                            IconButton(
                              tooltip: 'Share coordinates',
                              icon: const Icon(Icons.share_outlined, size: 18),
                              onPressed: () => SharePlus.instance.share(
                                ShareParams(
                                  text:
                                      '$title\nCoordinates: $coordsStr\nPlus Code: $plusCode\nhttps://www.openstreetmap.org/?mlat=${point.latitude}&mlon=${point.longitude}#map=16/${point.latitude}/${point.longitude}',
                                ),
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: SelectableText('Plus Code: $plusCode'),
                            ),
                            IconButton(
                              tooltip: 'Copy Plus Code',
                              icon: const Icon(Icons.copy_rounded, size: 18),
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: plusCode));
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  const SnackBar(
                                    content: Text('Plus Code copied'),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                        if (reading != null) ...[
                          const Divider(),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              Chip(
                                label: Text(
                                  'Accuracy ±${reading.accuracyMeters.round()} m',
                                ),
                              ),
                              Chip(
                                label: Text(
                                  'Speed ${reading.speedKmh.toStringAsFixed(1)} km/h',
                                ),
                              ),
                              Chip(
                                label: Text(
                                  'Alt ${reading.altitudeMeters.round()} m',
                                ),
                              ),
                              Chip(
                                label: Text(
                                  'Heading ${reading.bearingDeg.round()}° ${RouteGeoMath.cardinalDirection(reading.bearingDeg)}',
                                ),
                              ),
                              Chip(label: Text('Provider: ${reading.provider}')),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (!_offlineOnlyTiles)
                      OutlinedButton.icon(
                        onPressed: () async {
                          final addr = await _geocoder.reverseGeocode(point);
                          if (addr != null) {
                            setSheetState(() => resolvedAddress = addr);
                            if (mounted) {
                              setState(() => _selectedAddress = addr);
                            }
                          }
                        },
                        icon: const Icon(Icons.home_work_outlined, size: 18),
                        label: const Text('Lookup Address'),
                      ),
                    FilledButton.tonalIcon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _saveBookmark(point, title);
                      },
                      icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                      label: const Text('Save'),
                    ),
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openDirectionsWithTarget(point, title);
                      },
                      icon: const Icon(Icons.directions_rounded, size: 18),
                      label: const Text('Directions'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _openExternalNavigation(point, title),
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      label: const Text('Open App'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openSavedAndHistorySheet() async {
    final db = ref.read(appDatabaseProvider);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => DefaultTabController(
        length: 2,
        child: SizedBox(
          height: math.min(MediaQuery.of(ctx).size.height * 0.72, 520),
          child: Column(
            children: [
              const TabBar(
                tabs: [
                  Tab(text: 'Saved Places'),
                  Tab(text: 'Search History'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    StreamBuilder<List<MapBookmark>>(
                      stream: db.select(db.mapBookmarks).watch(),
                      builder: (c, snap) {
                        final list = snap.data ?? const [];
                        if (list.isEmpty) {
                          return const Center(
                            child: Text('No saved bookmarks yet.'),
                          );
                        }
                        return ListView.builder(
                          itemCount: list.length,
                          itemBuilder: (_, idx) {
                            final b = list[idx];
                            return ListTile(
                              leading: const Icon(Icons.bookmark_rounded),
                              title: Text(b.name),
                              subtitle: Text(
                                '${b.latitude.toStringAsFixed(4)}, ${b.longitude.toStringAsFixed(4)} • ${PlusCodeEncoder.encode(b.latitude, b.longitude)}',
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () => (db.delete(db.mapBookmarks)
                                      ..where((t) => t.id.equals(b.id)))
                                    .go(),
                              ),
                              onTap: () {
                                Navigator.pop(ctx);
                                _selectMapLocation(
                                  LatLng(b.latitude, b.longitude),
                                  name: b.name,
                                  moveCamera: true,
                                );
                              },
                            );
                          },
                        );
                      },
                    ),
                    StatefulBuilder(
                      builder: (c, setHistState) {
                        if (_history.isEmpty) {
                          return const Center(
                            child: Text('No recent map searches yet.'),
                          );
                        }
                        return Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 4,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton.icon(
                                    onPressed: () async {
                                      await MapsHistoryStore.clearAll();
                                      if (mounted) setState(() => _history = const []);
                                      setHistState(() {});
                                    },
                                    icon: const Icon(Icons.delete_sweep_outlined),
                                    label: const Text('Clear History'),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: ListView.builder(
                                itemCount: _history.length,
                                itemBuilder: (_, idx) {
                                  final h = _history[idx];
                                  return ListTile(
                                    leading: const Icon(Icons.history_rounded),
                                    title: Text(h.label),
                                    subtitle: Text(h.subtitle),
                                    trailing: IconButton(
                                      icon: const Icon(Icons.close_rounded),
                                      onPressed: () async {
                                        final next =
                                            await MapsHistoryStore.deleteAt(idx);
                                        if (mounted) setState(() => _history = next);
                                        setHistState(() {});
                                      },
                                    ),
                                    onTap: () {
                                      Navigator.pop(ctx);
                                      _selectMapLocation(
                                        h.point,
                                        name: h.label,
                                        address: h.subtitle,
                                        moveCamera: true,
                                      );
                                    },
                                  );
                                },
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openRouteStepsSheet() async {
    if (_routes.isEmpty) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final active = _routes[_selectedRouteIdx];
          return SafeArea(
            child: SizedBox(
              height: math.min(MediaQuery.of(ctx).size.height * 0.75, 540),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${RouteGeoMath.formatDistance(active.distanceMeters)} • ${RouteGeoMath.formatDuration(active.durationSeconds)}',
                          style: Theme.of(ctx).textTheme.titleMedium,
                        ),
                        Text(
                          'Engine: ${active.engineName} (${_travelMode.label})',
                          style: Theme.of(ctx).textTheme.bodySmall,
                        ),
                        if (_routes.length > 1) ...[
                          const SizedBox(height: 8),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (var i = 0; i < _routes.length; i++)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: ChoiceChip(
                                      selected: _selectedRouteIdx == i,
                                      label: Text(
                                        '${_routes[i].summaryLabel} (${RouteGeoMath.formatDistance(_routes[i].distanceMeters)})',
                                      ),
                                      onSelected: (_) {
                                        setState(() => _selectedRouteIdx = i);
                                        setSheetState(() {});
                                      },
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const Divider(),
                  Expanded(
                    child: active.steps.isEmpty
                        ? const Center(child: Text('No step details provided.'))
                        : ListView.builder(
                            itemCount: active.steps.length,
                            itemBuilder: (_, i) {
                              final st = active.steps[i];
                              return ListTile(
                                leading: CircleAvatar(
                                  radius: 14,
                                  child: Icon(
                                    _maneuverIcon(st.maneuverType, st.modifier),
                                    size: 16,
                                  ),
                                ),
                                title: Text(st.instruction),
                                subtitle: Text(
                                  '${RouteGeoMath.formatDistance(st.distanceMeters)} • ${RouteGeoMath.formatDuration(st.durationSeconds)}',
                                ),
                                onTap: () {
                                  Navigator.pop(ctx);
                                  _followMe = false;
                                  _mapCtrl.move(st.maneuverLocation, 16);
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _downloadSmallAreaTiles() async {
    final dir = _tileCacheDir;
    if (dir == null || _cachingTiles) return;
    setState(() => _cachingTiles = true);
    try {
      const zooms = [12, 13];
      final dio = Dio(
        BaseOptions(
          headers: const {'User-Agent': 'NEXORA-Android/0.1.0 (com.nexora.app)'},
        ),
      );
      var downloaded = 0;
      for (final z in zooms) {
        final n = 1 << z;
        final xTile = ((_center.longitude + 180.0) / 360.0 * n).floor();
        final latRad = _center.latitude * math.pi / 180.0;
        final yTile = ((1.0 -
                    math.log(math.tan(latRad) + 1.0 / math.cos(latRad)) /
                        math.pi) /
                2.0 *
                n)
            .floor();
        for (var dx = -1; dx <= 1; dx++) {
          for (var dy = -1; dy <= 1; dy++) {
            final x = (xTile + dx).clamp(0, n - 1);
            final y = (yTile + dy).clamp(0, n - 1);
            final targetFile = File(p.join(dir.path, '$z', '$x', '$y.png'));
            if (!targetFile.existsSync()) {
              await targetFile.parent.create(recursive: true);
              await dio.download(
                'https://tile.openstreetmap.org/$z/$x/$y.png',
                targetFile.path,
              );
              downloaded++;
              await Future<void>.delayed(const Duration(milliseconds: 120));
            }
          }
        }
      }
      await _initCacheDir();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Cached $downloaded offline viewport tile(s) (z12–13).'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Tile caching paused/failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _cachingTiles = false);
    }
  }

  Future<void> _openSettingsSheet() async {
    final db = ref.read(appDatabaseProvider);
    final sec = ref.read(securityServiceProvider);
    final customCtrl = TextEditingController(text: _customRoutingUrl);
    final orsKeyCtrl = TextEditingController(text: _orsApiKey);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final sizeMb = (_cachedTileBytes / (1024 * 1024)).toStringAsFixed(2);
          return SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                16,
                4,
                16,
                20 + MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Maps, Routing & Offline Cache',
                    style: Theme.of(ctx).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<GeocodingEngineKind>(
                    initialValue: _geocodingEngine,
                    decoration: const InputDecoration(
                      labelText: 'Search & Autocomplete Provider',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final g in GeocodingEngineKind.values)
                        DropdownMenuItem(value: g, child: Text(g.label)),
                    ],
                    onChanged: (v) async {
                      if (v == null) return;
                      await db.setSetting(_geocodingEngineKey, v.name);
                      setState(() => _geocodingEngine = v);
                      setSheetState(() {});
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<RoutingEngineKind>(
                    initialValue: _routingEngine,
                    decoration: const InputDecoration(
                      labelText: 'Routing Engine',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final r in RoutingEngineKind.values)
                        DropdownMenuItem(value: r, child: Text(r.label)),
                    ],
                    onChanged: (v) async {
                      if (v == null) return;
                      await db.setSetting(_routingEngineKey, v.name);
                      setState(() => _routingEngine = v);
                      setSheetState(() {});
                    },
                  ),
                  if (_routingEngine == RoutingEngineKind.customOsrm ||
                      _routingEngine == RoutingEngineKind.openRouteService) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: customCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Custom Routing Endpoint Base URL',
                        hintText: 'https://your-osrm-server.example',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                  if (_routingEngine == RoutingEngineKind.openRouteService) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: orsKeyCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'OpenRouteService API Key (Keystore)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                  if (_routingEngine == RoutingEngineKind.customOsrm ||
                      _routingEngine == RoutingEngineKind.openRouteService) ...[
                    const SizedBox(height: 8),
                    FilledButton.tonal(
                      onPressed: () async {
                        final u = customCtrl.text.trim();
                        final k = orsKeyCtrl.text.trim();
                        await db.setSetting(_customRoutingUrlKey, u);
                        if (k.isEmpty) {
                          await sec.deleteSecret(_orsSecretRef);
                        } else {
                          await sec.writeSecret(_orsSecretRef, k);
                        }
                        setState(() {
                          _customRoutingUrl = u;
                          _orsApiKey = k;
                        });
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(
                              content: Text('Saved routing endpoint settings.'),
                            ),
                          );
                        }
                      },
                      child: const Text('Save Endpoint Settings'),
                    ),
                  ],
                  const Divider(height: 22),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Offline-Only Map Mode'),
                    subtitle: const Text(
                      'Uses only cached tiles and saved bookmarks; disables online requests.',
                    ),
                    value: _offlineOnlyTiles,
                    onChanged: (v) async {
                      await db.setSetting(_offlineOnlyKey, v.toString());
                      setState(() => _offlineOnlyTiles = v);
                      setSheetState(() {});
                    },
                  ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Cached OSM Tiles: $_cachedTileCount files ($sizeMb MB)',
                            style: Theme.of(ctx).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Respects OSM tile policy: caches only small current viewport windows (z12–13, max 18 tiles per batch) rather than bulk downloads.',
                            style: Theme.of(ctx).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.tonalIcon(
                                onPressed: _cachingTiles
                                    ? null
                                    : () async {
                                        await _downloadSmallAreaTiles();
                                        setSheetState(() {});
                                      },
                                icon: const Icon(
                                  Icons.download_for_offline_outlined,
                                  size: 18,
                                ),
                                label: Text(
                                  _cachingTiles
                                      ? 'Caching...'
                                      : 'Cache Viewport Tiles',
                                ),
                              ),
                              if (_cachedTileCount > 0)
                                OutlinedButton.icon(
                                  onPressed: () async {
                                    if (_tileCacheDir?.existsSync() == true) {
                                      await _tileCacheDir!
                                          .delete(recursive: true);
                                    }
                                    await _initCacheDir();
                                    setSheetState(() {});
                                  },
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                  ),
                                  label: const Text('Clear Cache'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Free endpoint limits: Public OSM Nominatim allows max 1 req/s, OSRM demo / FOSSGIS Valhalla have no SLA for heavy routing, and transit requires external app handoff.',
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    customCtrl.dispose();
    orsKeyCtrl.dispose();
  }

  IconData _maneuverIcon(String type, String modifier) {
    if (type == 'arrive') return Icons.flag_rounded;
    if (type == 'depart') return Icons.trip_origin_rounded;
    if (type == 'roundabout' || type == 'rotary') {
      return Icons.roundabout_right_rounded;
    }
    if (modifier.contains('left')) return Icons.turn_left_rounded;
    if (modifier.contains('right')) return Icons.turn_right_rounded;
    return Icons.straight_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final activeRoute = _routes.isNotEmpty ? _routes[_selectedRouteIdx] : null;
    final live = _liveLocation;
    final hasInternalBack =
        _suggestions.isNotEmpty || _navigating || _directionsOpen;

    return PopScope(
      canPop: !hasInternalBack,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_suggestions.isNotEmpty) {
          setState(() => _suggestions = const []);
        } else if (_navigating) {
          setState(() => _navigating = false);
        } else if (_directionsOpen) {
          setState(() => _directionsOpen = false);
        }
      },
      child: Scaffold(
      appBar: AppBar(
        title: const Text(
          'Maps & Explore',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'Directions',
            onPressed: () {
              if (_directionsOpen) {
                setState(() {
                  _directionsOpen = false;
                  _suggestions = const [];
                });
              } else {
                _openDirectionsWithTarget(_selectedTarget, _selectedName);
              }
            },
            icon: Icon(
              _directionsOpen
                  ? Icons.directions_rounded
                  : Icons.directions_outlined,
            ),
          ),
          IconButton(
            tooltip: 'Saved Places & Search History',
            onPressed: _openSavedAndHistorySheet,
            icon: const Icon(Icons.bookmarks_outlined),
          ),
          IconButton(
            tooltip: 'Map Settings & Offline Tiles',
            onPressed: _openSettingsSheet,
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search or Directions Header Panel
            if (_directionsOpen)
              _buildDirectionsPanel(cs)
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (v) =>
                            _onQueryChanged(_AutocompleteTarget.explore, v),
                        onSubmitted: (_) => _submitExploreSearch(),
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: 'Search places, saved bookmarks...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _searchCtrl.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.close_rounded),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    setState(() => _suggestions = const []);
                                  },
                                )
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    FilledButton.tonal(
                      onPressed: _searching ? null : _submitExploreSearch,
                      child: const Text('Go'),
                    ),
                  ],
                ),
              ),

            // Autocomplete Suggestions Dropdown
            if (_suggestions.isNotEmpty)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 190),
                child: Material(
                  color: cs.surfaceContainerHigh,
                  elevation: 3,
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _suggestions.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final s = _suggestions[i];
                      return ListTile(
                        dense: true,
                        leading: const Icon(Icons.place_outlined, size: 18),
                        title: Text(
                          s.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: s.subtitle.isEmpty
                            ? null
                            : Text(
                                s.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                        onTap: () => _selectSuggestion(s),
                      );
                    },
                  ),
                ),
              ),

            // Active Route Summary Strip
            if (activeRoute != null && !_navigating)
              Container(
                width: double.infinity,
                color: cs.surfaceContainerLow,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (var i = 0; i < _routes.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            selected: _selectedRouteIdx == i,
                            label: Text(
                              '${RouteGeoMath.formatDistance(_routes[i].distanceMeters)} • ${RouteGeoMath.formatDuration(_routes[i].durationSeconds)}',
                            ),
                            onSelected: (_) =>
                                setState(() => _selectedRouteIdx = i),
                          ),
                        ),
                      FilledButton.tonalIcon(
                        onPressed: _openRouteStepsSheet,
                        icon: const Icon(Icons.list_alt_rounded, size: 16),
                        label: const Text('Steps'),
                      ),
                      const SizedBox(width: 6),
                      FilledButton.icon(
                        onPressed: _startNavigationFlow,
                        icon: const Icon(Icons.navigation_rounded, size: 16),
                        label: const Text('Start Navigation'),
                      ),
                    ],
                  ),
                ),
              ),

            // In-App Turn-by-Turn Guidance Banner
            if (_navigating && activeRoute != null)
              _buildActiveNavBanner(cs, activeRoute),

            // Poor Accuracy Warning (> 50 m or coarse-only)
            if (live != null && live.isPoorAccuracy && !_poorAccuracyDismissed)
              Material(
                color: cs.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.gps_not_fixed_rounded,
                        color: cs.onErrorContainer,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          live.coarseOnly
                              ? 'Coarse location active — grant Precise GPS for turn-by-turn accuracy.'
                              : 'Low GPS accuracy (±${live.accuracyMeters.round()} m > 50 m). Move outdoors or turn on Precise Location.',
                          style: TextStyle(
                            color: cs.onErrorContainer,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            widget.locationService.openLocationSettings(),
                        child: const Text('GPS'),
                      ),
                      IconButton(
                        iconSize: 18,
                        onPressed: () =>
                            setState(() => _poorAccuracyDismissed = true),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
              ),

            // Interactive Map Canvas
            Expanded(
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapCtrl,
                    options: MapOptions(
                      initialCenter: _center,
                      initialZoom: _zoom,
                      onPositionChanged: (pos, hasGesture) {
                        if (hasGesture && _followMe) {
                          setState(() => _followMe = false);
                        }
                        _center = pos.center;
                        _zoom = pos.zoom;
                      },
                      onTap: (_, point) => _selectMapLocation(point),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.nexora.app',
                        tileProvider: _offlineOnlyTiles && _tileCacheDir == null
                            ? _OfflineEmptyTileProvider()
                            : (_tileCacheDir != null
                                ? CachingOsmTileProvider(
                                    cacheDir: _tileCacheDir!,
                                    offlineOnly: _offlineOnlyTiles,
                                  )
                                : null),
                      ),
                      if (live != null)
                        CircleLayer(
                          circles: [
                            CircleMarker(
                              point: live.latLng,
                              radius: live.accuracyMeters.clamp(5.0, 2000.0),
                              useRadiusInMeter: true,
                              color: cs.primary.withValues(alpha: 0.16),
                              borderColor: cs.primary.withValues(alpha: 0.55),
                              borderStrokeWidth: 1.5,
                            ),
                          ],
                        ),
                      if (_routes.isNotEmpty)
                        PolylineLayer(
                          polylines: [
                            for (var i = 0; i < _routes.length; i++)
                              if (i != _selectedRouteIdx)
                                Polyline(
                                  points: _routes[i].geometry,
                                  strokeWidth: 4.0,
                                  color: cs.outline.withValues(alpha: 0.7),
                                ),
                            if (activeRoute != null)
                              Polyline(
                                points: activeRoute.geometry,
                                strokeWidth: 5.5,
                                color: cs.primary,
                              ),
                          ],
                        ),
                      MarkerLayer(
                        markers: [
                          if (_selectedTarget != null)
                            Marker(
                              point: _selectedTarget!,
                              width: 40,
                              height: 40,
                              child: Icon(
                                Icons.location_on_rounded,
                                size: 36,
                                color: cs.error,
                              ),
                            ),
                          if (_routeStartPoint != null && _directionsOpen)
                            Marker(
                              point: _routeStartPoint!,
                              width: 32,
                              height: 32,
                              child: Icon(
                                Icons.trip_origin_rounded,
                                size: 24,
                                color: cs.tertiary,
                              ),
                            ),
                          if (_routeDestPoint != null && _directionsOpen)
                            Marker(
                              point: _routeDestPoint!,
                              width: 36,
                              height: 36,
                              child: Icon(
                                Icons.flag_rounded,
                                size: 28,
                                color: cs.error,
                              ),
                            ),
                          if (live != null)
                            Marker(
                              point: live.latLng,
                              width: 36,
                              height: 36,
                              child: Transform.rotate(
                                angle: live.hasBearing
                                    ? (live.bearingDeg * math.pi / 180.0)
                                    : 0.0,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: cs.primary,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: cs.onPrimary,
                                      width: 2.5,
                                    ),
                                  ),
                                  child: Icon(
                                    live.hasBearing
                                        ? Icons.navigation_rounded
                                        : Icons.my_location_rounded,
                                    size: 18,
                                    color: cs.onPrimary,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),

                  // Visible OpenStreetMap Attribution Badge (always visible)
                  Positioned(
                    left: 8,
                    bottom: 8,
                    child: InkWell(
                      onTap: () => launchUrl(
                        Uri.parse('https://www.openstreetmap.org/copyright'),
                        mode: LaunchMode.externalApplication,
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: cs.surface.withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '© OpenStreetMap contributors',
                          style: TextStyle(
                            fontSize: 11,
                            color: cs.onSurface,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Right Map Controls (Zoom + My Location)
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Column(
                      children: [
                        FloatingActionButton.small(
                          heroTag: 'maps_zoom_in',
                          onPressed: () {
                            setState(
                              () => _zoom = (_zoom + 1).clamp(2.0, 18.0),
                            );
                            _mapCtrl.move(_center, _zoom);
                          },
                          child: const Icon(Icons.add),
                        ),
                        const SizedBox(height: 6),
                        FloatingActionButton.small(
                          heroTag: 'maps_zoom_out',
                          onPressed: () {
                            setState(
                              () => _zoom = (_zoom - 1).clamp(2.0, 18.0),
                            );
                            _mapCtrl.move(_center, _zoom);
                          },
                          child: const Icon(Icons.remove),
                        ),
                        const SizedBox(height: 10),
                        FloatingActionButton.small(
                          heroTag: 'maps_my_location',
                          backgroundColor: _trackingActive
                              ? cs.primaryContainer
                              : cs.surfaceContainerHigh,
                          onPressed: _toggleMyLocation,
                          child: Icon(
                            _followMe && _trackingActive
                                ? Icons.my_location_rounded
                                : Icons.location_searching_rounded,
                            color: _trackingActive
                                ? cs.onPrimaryContainer
                                : cs.onSurface,
                          ),
                        ),
                        if (_trackingActive) ...[
                          const SizedBox(height: 6),
                          FloatingActionButton.small(
                            heroTag: 'maps_stop_location',
                            tooltip: 'Stop tracking',
                            onPressed: _stopTracking,
                            child: const Icon(Icons.location_disabled_rounded),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Bottom Compact Place / Live Telemetry Bar
            _buildBottomInfoBar(cs, live),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildDirectionsPanel(ColorScheme cs) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
      color: cs.surfaceContainerLow,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    TextField(
                      controller: _startCtrl,
                      onChanged: (v) {
                        _routeStartPoint = null;
                        _onQueryChanged(_AutocompleteTarget.start, v);
                      },
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: 'Start',
                        hintText: 'Choose starting point',
                        suffixIcon: IconButton(
                          tooltip: 'Use my location',
                          icon: const Icon(Icons.my_location_rounded, size: 18),
                          onPressed: _useMyLocationAsStart,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _destCtrl,
                      onChanged: (v) {
                        _routeDestPoint = null;
                        _onQueryChanged(_AutocompleteTarget.destination, v);
                      },
                      decoration: const InputDecoration(
                        isDense: true,
                        labelText: 'Destination',
                        hintText: 'Search destination',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Swap start & destination',
                onPressed: _swapStartAndDestination,
                icon: const Icon(Icons.swap_vert_rounded),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final mode in TravelMode.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      selected: _travelMode == mode,
                      label: Text(mode.label),
                      onSelected: (_) => setState(() => _travelMode = mode),
                    ),
                  ),
                const SizedBox(width: 4),
                FilledButton.icon(
                  onPressed: _routingBusy ? null : _calculateRoutes,
                  icon: Icon(
                    _travelMode == TravelMode.transit
                        ? Icons.open_in_new_rounded
                        : Icons.alt_route_rounded,
                    size: 16,
                  ),
                  label: Text(
                    _travelMode == TravelMode.transit
                        ? 'Transit App'
                        : (_routingBusy ? 'Routing...' : 'Get Route'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveNavBanner(ColorScheme cs, ComputedRoute route) {
    final step = route.steps.isNotEmpty
        ? route.steps[_navStepIndex.clamp(0, route.steps.length - 1)]
        : null;
    return Material(
      color: _offRouteAlert ? cs.errorContainer : cs.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Row(
          children: [
            Icon(
              _offRouteAlert
                  ? Icons.warning_amber_rounded
                  : _maneuverIcon(
                      step?.maneuverType ?? 'straight',
                      step?.modifier ?? '',
                    ),
              color: _offRouteAlert ? cs.onErrorContainer : cs.onPrimaryContainer,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _offRouteAlert
                        ? 'Off route — recalculate or return to path'
                        : (step?.instruction ?? 'Follow route to destination'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _offRouteAlert
                          ? cs.onErrorContainer
                          : cs.onPrimaryContainer,
                    ),
                  ),
                  if (_distToNextManeuverM != null)
                    Text(
                      'Next turn in ${RouteGeoMath.formatDistance(_distToNextManeuverM!)} • Step ${_navStepIndex + 1}/${math.max(1, route.steps.length)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: _offRouteAlert
                            ? cs.onErrorContainer
                            : cs.onPrimaryContainer,
                      ),
                    ),
                ],
              ),
            ),
            if (route.steps.length > 1)
              IconButton(
                tooltip: 'Next step',
                icon: const Icon(Icons.skip_next_rounded),
                onPressed: () {
                  setState(() {
                    _navStepIndex =
                        (_navStepIndex + 1).clamp(0, route.steps.length - 1);
                  });
                },
              ),
            TextButton(
              onPressed: () => setState(() => _navigating = false),
              child: const Text('End'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomInfoBar(ColorScheme cs, LiveLocationReading? live) {
    final point = _selectedTarget ?? live?.latLng ?? _center;
    final plus = PlusCodeEncoder.encode(point.latitude, point.longitude);
    final label = _selectedName ??
        (live != null
            ? 'Live ±${live.accuracyMeters.round()} m • ${live.speedKmh.toStringAsFixed(1)} km/h • Alt ${live.altitudeMeters.round()} m'
            : 'Tap map or search • $plus');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: cs.surfaceContainer,
        border: Border(top: BorderSide(color: cs.outlineVariant)),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => _openLocationDetailSheet(
                point: point,
                title: _selectedName ?? 'Current Map Location',
                reading: _selectedTarget == null ? live : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  Text(
                    'Plus Code: $plus • Cached tiles: $_cachedTileCount',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Location Details & Plus Code',
            onPressed: () => _openLocationDetailSheet(
              point: point,
              title: _selectedName ?? 'Current Map Location',
              reading: _selectedTarget == null ? live : null,
            ),
            icon: const Icon(Icons.info_outline_rounded),
          ),
          IconButton(
            tooltip: 'Directions Here',
            onPressed: () =>
                _openDirectionsWithTarget(point, _selectedName ?? 'Pinned'),
            icon: const Icon(Icons.directions_rounded),
          ),
        ],
      ),
    );
  }
}

class _OfflineEmptyTileProvider extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(_transparentPngBytes);
}
