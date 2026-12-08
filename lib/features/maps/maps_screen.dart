import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/providers/core_providers.dart';
import '../../app/theme/nexora_theme.dart';
import '../../core/database/app_database.dart';
import '../../shared/widgets/nexora_ui_components.dart';

/// Lightweight disk-backed OpenStreetMap tile provider supporting explicit
/// offline tile caching without embedding heavy MapLibre C++ native binaries.
class CachingOsmTileProvider extends TileProvider {
  CachingOsmTileProvider({required this.cacheDir});

  final Directory cacheDir;

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    final tileFile = File(
      p.join(cacheDir.path, '${coordinates.z}', '${coordinates.x}', '${coordinates.y}.png'),
    );
    if (tileFile.existsSync()) {
      return FileImage(tileFile);
    }
    final url =
        'https://tile.openstreetmap.org/${coordinates.z}/${coordinates.x}/${coordinates.y}.png';
    return NetworkImage(
      url,
      headers: const {'User-Agent': 'NEXORA-Android/0.1.0 (com.nexora.app)'},
    );
  }
}

/// Maps & Explore powered by `flutter_map` + OpenStreetMap data, saved
/// bookmarks, Nominatim opt-in search, route polyline preview, optional tile
/// caching, and external `geo:` navigation app handoff.
class MapsScreen extends ConsumerStatefulWidget {
  const MapsScreen({super.key});

  @override
  ConsumerState<MapsScreen> createState() => _MapsScreenState();
}

class _MapsScreenState extends ConsumerState<MapsScreen> {
  final MapController _mapCtrl = MapController();
  final TextEditingController _searchCtrl = TextEditingController();

  LatLng _center = const LatLng(37.7749, -122.4194);
  double _zoom = 12.0;
  LatLng? _selectedTarget;
  String? _selectedName;
  Directory? _tileCacheDir;
  int _cachedTileCount = 0;
  bool _searching = false;
  bool _cachingTiles = false;

  @override
  void initState() {
    super.initState();
    _initCacheDir();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _mapCtrl.dispose();
    super.dispose();
  }

  Future<void> _initCacheDir() async {
    final cache = await getApplicationCacheDirectory();
    final dir = Directory(p.join(cache.path, 'osm_tiles'));
    await dir.create(recursive: true);
    var count = 0;
    await for (final entity in dir.list(recursive: true)) {
      if (entity is File) count++;
    }
    if (mounted) {
      setState(() {
        _tileCacheDir = dir;
        _cachedTileCount = count;
      });
    }
  }

  Future<void> _searchPlace() async {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return;

    // 1. Search saved offline bookmarks first
    final db = ref.read(appDatabaseProvider);
    final saved = await db.select(db.mapBookmarks).get();
    final localHit = saved
        .where((b) => b.name.toLowerCase().contains(q.toLowerCase()))
        .firstOrNull;
    if (localHit != null) {
      final pos = LatLng(localHit.latitude, localHit.longitude);
      setState(() {
        _center = pos;
        _selectedTarget = pos;
        _selectedName = localHit.name;
      });
      _mapCtrl.move(pos, 14);
      return;
    }

    // 2. Opt-in online Nominatim geocoding query
    setState(() => _searching = true);
    try {
      final res = await Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 8),
          headers: const {'User-Agent': 'NEXORA-Android/0.1.0 (com.nexora.app)'},
        ),
      ).get<dynamic>(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: {'q': q, 'format': 'json', 'limit': 1},
      );
      final list = res.data is String
          ? jsonDecode(res.data as String) as List<dynamic>
          : res.data as List<dynamic>;
      if (list.isNotEmpty) {
        final item = list.first as Map<String, dynamic>;
        final lat = double.parse(item['lat'] as String);
        final lon = double.parse(item['lon'] as String);
        final pos = LatLng(lat, lon);
        setState(() {
          _center = pos;
          _selectedTarget = pos;
          _selectedName = (item['display_name'] as String?) ?? q;
        });
        _mapCtrl.move(pos, 14);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No location found for "$q".')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Search unavailable offline (no saved match).'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _saveBookmark() async {
    final target = _selectedTarget ?? _center;
    final ctrl = TextEditingController(text: _selectedName ?? 'Pinned Place');
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Save Map Bookmark'),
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

    await ref.read(appDatabaseProvider).into(
          ref.read(appDatabaseProvider).mapBookmarks,
        ).insert(
          MapBookmarksCompanion.insert(
            name: name,
            latitude: target.latitude,
            longitude: target.longitude,
            createdAt: DateTime.now().toUtc(),
          ),
        );
  }

  Future<void> _downloadSmallAreaTiles() async {
    final dir = _tileCacheDir;
    if (dir == null || _cachingTiles) return;
    setState(() => _cachingTiles = true);
    try {
      // Respectful small 3x3 viewport tile cache around current center at zoom 12
      const z = 12;
      final n = 1 << z;
      final xTile = ((_center.longitude + 180.0) / 360.0 * n).floor();
      final latRad = _center.latitude * math.pi / 180.0;
      final yTile = ((1.0 -
                  math.log(math.tan(latRad) + 1.0 / math.cos(latRad)) /
                      math.pi) /
              2.0 *
              n)
          .floor();
      final dio = Dio(
        BaseOptions(
          headers: const {'User-Agent': 'NEXORA-Android/0.1.0 (com.nexora.app)'},
        ),
      );
      var downloaded = 0;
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
          }
        }
      }
      await _initCacheDir();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Cached $downloaded offline tile(s) at zoom $z.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Tile caching skipped/failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _cachingTiles = false);
    }
  }

  Future<void> _openExternalNav() async {
    final target = _selectedTarget ?? _center;
    final label = Uri.encodeQueryComponent(_selectedName ?? 'Location');
    final geoUri =
        'geo:${target.latitude},${target.longitude}?q=${target.latitude},${target.longitude}($label)';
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

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    final bookmarksStream = db.select(db.mapBookmarks).watch();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Maps & Explore'),
        actions: [
          IconButton(
            tooltip: 'Save bookmark',
            onPressed: _saveBookmark,
            icon: const Icon(Icons.bookmark_add_outlined),
          ),
          IconButton(
            tooltip: 'Cache viewport tiles',
            onPressed: _cachingTiles ? null : _downloadSmallAreaTiles,
            icon: const Icon(Icons.download_for_offline_outlined),
          ),
          IconButton(
            tooltip: 'Open in external navigation app',
            onPressed: _openExternalNav,
            icon: const Icon(Icons.directions_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(NexoraTokens.spaceSm),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      onSubmitted: (_) => _searchPlace(),
                      decoration: const InputDecoration(
                        isDense: true,
                        hintText: 'Search saved places or OpenStreetMap...',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    onPressed: _searching ? null : _searchPlace,
                    child: const Text('Go'),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 3,
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapCtrl,
                    options: MapOptions(
                      initialCenter: _center,
                      initialZoom: _zoom,
                      onTap: (_, point) {
                        setState(() {
                          _selectedTarget = point;
                          _selectedName =
                              '${point.latitude.toStringAsFixed(4)}, ${point.longitude.toStringAsFixed(4)}';
                        });
                      },
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.nexora.app',
                        tileProvider: _tileCacheDir != null
                            ? CachingOsmTileProvider(cacheDir: _tileCacheDir!)
                            : null,
                      ),
                      if (_selectedTarget != null)
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: [_center, _selectedTarget!],
                              strokeWidth: 3.5,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ],
                        ),
                      if (_selectedTarget != null)
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: _selectedTarget!,
                              width: 40,
                              height: 40,
                              child: Icon(
                                Icons.location_on_rounded,
                                size: 36,
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ],
                        ),
                      SimpleAttributionLayer.singleLink(
                        text: '© OpenStreetMap contributors',
                        onTap: () => launchUrl(
                          Uri.parse('https://www.openstreetmap.org/copyright'),
                          mode: LaunchMode.externalApplication,
                        ),
                      ),
                    ],
                  ),
                  Positioned(
                    right: 12,
                    top: 12,
                    child: Column(
                      children: [
                        FloatingActionButton.small(
                          heroTag: 'zoom_in',
                          onPressed: () {
                            setState(() => _zoom = (_zoom + 1).clamp(2.0, 18.0));
                            _mapCtrl.move(_center, _zoom);
                          },
                          child: const Icon(Icons.add),
                        ),
                        const SizedBox(height: 6),
                        FloatingActionButton.small(
                          heroTag: 'zoom_out',
                          onPressed: () {
                            setState(() => _zoom = (_zoom - 1).clamp(2.0, 18.0));
                            _mapCtrl.move(_center, _zoom);
                          },
                          child: const Icon(Icons.remove),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: ResponsivePageContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _selectedName == null
                                ? 'Tap map to mark place • Cached tiles: $_cachedTileCount'
                                : 'Selected: $_selectedName',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        if (_cachedTileCount > 0)
                          TextButton(
                            onPressed: () async {
                              if (_tileCacheDir?.existsSync() == true) {
                                await _tileCacheDir!.delete(recursive: true);
                              }
                              await _initCacheDir();
                            },
                            child: const Text('Clear Cache'),
                          ),
                      ],
                    ),
                    Expanded(
                      child: StreamBuilder<List<MapBookmark>>(
                        stream: bookmarksStream,
                        builder: (ctx, snap) {
                          final list = snap.data ?? const [];
                          if (list.isEmpty) {
                            return const Center(
                              child: Text('No saved map bookmarks yet.'),
                            );
                          }
                          return ListView.builder(
                            itemCount: list.length,
                            itemBuilder: (c, i) {
                              final b = list[i];
                              return ListTile(
                                dense: true,
                                leading: const Icon(Icons.place_outlined),
                                title: Text(b.name),
                                subtitle: Text(
                                  '${b.latitude.toStringAsFixed(4)}, ${b.longitude.toStringAsFixed(4)}',
                                ),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () => (db.delete(db.mapBookmarks)
                                        ..where((t) => t.id.equals(b.id)))
                                      .go(),
                                ),
                                onTap: () {
                                  final pos = LatLng(b.latitude, b.longitude);
                                  setState(() {
                                    _center = pos;
                                    _selectedTarget = pos;
                                    _selectedName = b.name;
                                  });
                                  _mapCtrl.move(pos, 15);
                                },
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
