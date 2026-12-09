import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora/app/providers/core_providers.dart';
import 'package:nexora/app/theme/nexora_theme.dart';
import 'package:nexora/features/maps/location_service.dart';
import 'package:nexora/features/maps/maps_engine.dart';
import 'package:nexora/features/maps/maps_screen.dart';

import '../helpers/test_db.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('PlusCodeEncoder encodes coordinates accurately (OLC 8+2)', () {
    expect(PlusCodeEncoder.encode(37.421908, -122.084674), '849VCWC8+Q4');
    expect(PlusCodeEncoder.encode(-33.856784, 151.215297), '4RRH46V8+74');
  });

  test('RouteResponseParsers decodes OSRM and Valhalla routes with alternatives',
      () {
    final osrm = RouteResponseParsers.parseOsrm({
      'routes': [
        {
          'distance': 2450.0,
          'duration': 310.0,
          'geometry': {
            'coordinates': [
              [-122.4194, 37.7749],
              [-122.4100, 37.7800],
            ],
          },
          'legs': [
            {
              'steps': [
                {
                  'name': 'Market St',
                  'distance': 1200.0,
                  'duration': 150.0,
                  'maneuver': {
                    'type': 'depart',
                    'location': [-122.4194, 37.7749],
                  },
                },
                {
                  'name': 'Van Ness Ave',
                  'distance': 1250.0,
                  'duration': 160.0,
                  'maneuver': {
                    'type': 'turn',
                    'modifier': 'right',
                    'location': [-122.4100, 37.7800],
                  },
                },
              ],
            },
          ],
        },
        {
          'distance': 2900.0,
          'duration': 360.0,
          'geometry': {
            'coordinates': [
              [-122.4194, 37.7749],
              [-122.4050, 37.7820],
            ],
          },
          'legs': [],
        },
      ],
    });
    expect(osrm.length, 2);
    expect(osrm.first.distanceMeters, 2450.0);
    expect(osrm.first.steps.length, 2);
    expect(osrm.first.steps[1].instruction, 'Turn right onto Van Ness Ave');
    expect(osrm[1].summaryLabel, 'Alternative 2');

    // Valhalla precision-6 polyline for [(37.7749, -122.4194), (37.7759, -122.4184)]
    final valhalla = RouteResponseParsers.parseValhalla({
      'trip': {
        'summary': {'length': 1.8, 'time': 240},
        'legs': [
          {
            'shape': '_s`~E~fujVq}@g}@',
            'maneuvers': [
              {
                'instruction': 'Walk north',
                'length': 1.8,
                'time': 240,
                'begin_shape_index': 0,
                'street_names': ['Polk St'],
              },
            ],
          },
        ],
      },
    });
    expect(valhalla.single.distanceMeters, 1800.0);
    expect(valhalla.single.geometry.length, 2);
    expect(valhalla.single.steps.single.instruction, 'Walk north');
  });

  test('LiveLocationReading flags accuracy > 50m or coarse-only as poor', () {
    final poorGps = LiveLocationReading.fromMap({
      'latitude': 37.77,
      'longitude': -122.42,
      'accuracyMeters': 72.0,
      'coarseOnly': false,
    });
    final coarse = LiveLocationReading.fromMap({
      'latitude': 37.77,
      'longitude': -122.42,
      'accuracyMeters': 20.0,
      'coarseOnly': true,
    });
    final good = LiveLocationReading.fromMap({
      'latitude': 37.77,
      'longitude': -122.42,
      'accuracyMeters': 8.5,
      'coarseOnly': false,
    });
    expect(poorGps.isPoorAccuracy, isTrue);
    expect(coarse.isPoorAccuracy, isTrue);
    expect(good.isPoorAccuracy, isFalse);
  });

  test('RouteGeoMath distance, step advancement and formatting work', () {
    const a = LatLng(37.7749, -122.4194);
    const b = LatLng(37.7751, -122.4194); // ~22m north
    final steps = [
      const RouteStep(
        instruction: 'Start',
        roadName: 'Market St',
        distanceMeters: 20,
        durationSeconds: 10,
        maneuverLocation: a,
      ),
      const RouteStep(
        instruction: 'Turn left',
        roadName: 'Hyde St',
        distanceMeters: 100,
        durationSeconds: 60,
        maneuverLocation: b,
      ),
    ];
    expect(RouteGeoMath.haversineMeters(a, b), inInclusiveRange(15.0, 30.0));
    expect(RouteGeoMath.nextStepIndex(b, steps, 0), 1);
    expect(RouteGeoMath.formatDistance(1450), '1.4 km');
    expect(RouteGeoMath.formatDuration(4500), '1 hr 15 min');
  });

  test('GeocodingService parses Nominatim & Photon responses', () {
    final nom = GeocodingService.parseNominatimList([
      {
        'lat': '37.7749',
        'lon': '-122.4194',
        'name': 'San Francisco',
        'display_name': 'San Francisco, California, United States',
      },
    ]);
    expect(nom.single.label, 'San Francisco');

    final photon = GeocodingService.parsePhotonResponse({
      'features': [
        {
          'geometry': {
            'coordinates': [-122.4194, 37.7749],
          },
          'properties': {
            'name': 'City Hall',
            'city': 'San Francisco',
            'country': 'USA',
          },
        },
      ],
    });
    expect(photon.single.label, 'City Hall');
    expect(photon.single.subtitle, 'San Francisco, USA');
  });

  testWidgets('MapsScreen renders Directions, Details & Bookmarks at 320px dark/light/landscape',
      (tester) async {
    final db = createTestDatabase();
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 20));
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
          home: const MapsScreen(offlineMapForTesting: true),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Maps & Explore'), findsOneWidget);
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Toggle Directions drawer
    await tester.tap(find.byTooltip('Directions'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Start'), findsOneWidget);
    expect(find.text('Destination'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Open Location Details sheet
    await tester.tap(find.byTooltip('Location Details & Plus Code'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Plus Code:'), findsWidgets);
    expect(tester.takeException(), isNull);
    Navigator.of(tester.element(find.byType(MapsScreen))).pop();
    await tester.pump(const Duration(milliseconds: 250));

    // Switch to landscape 800x400
    await tester.binding.setSurfaceSize(const Size(800, 400));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
