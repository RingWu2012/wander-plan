import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import 'package:flutter_plan/core/services/map_style_service.dart';
import 'package:flutter_plan/core/services/route_planning_service.dart';
import 'package:flutter_plan/core/theme/theme_provider.dart';
import 'package:flutter_plan/features/plan/domain/models/travel_plan.dart';
import '../widgets/day_timeline.dart';

/// Full-screen route planning result page.
///
/// Shows a [MaplibreMap] in the upper portion and a day-by-day [DayTimeline]
/// in the bottom panel.
class RoutePlanPage extends ConsumerStatefulWidget {
  const RoutePlanPage({
    required this.plan,
    required this.vroomResponse,
    super.key,
  });

  final TravelPlan plan;
  final VroomResponse? vroomResponse;

  @override
  ConsumerState<RoutePlanPage> createState() => _RoutePlanPageState();
}

class _RoutePlanPageState extends ConsumerState<RoutePlanPage> {
  String? _styleString;
  bool _styleLoading = true;

  MapLibreMapController? _mapController;
  int _selectedDay = 0;

  // Whether we have already rendered the map layers
  bool _layersRendered = false;

  @override
  void initState() {
    super.initState();
    _loadStyle();
  }

  Future<void> _loadStyle() async {
    final isDark = _computeIsDark();
    try {
      final style = await MapStyleService.instance.getStyle(isDark: isDark);
      if (mounted) {
        setState(() {
          _styleString = style;
          _styleLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _styleLoading = false);
      }
    }
  }

  bool _computeIsDark() {
    final mode = ref.read(appThemeModeProvider);
    if (mode == AppThemeMode.dark) return true;
    if (mode == AppThemeMode.light) return false;
    return WidgetsBinding.instance.platformDispatcher.platformBrightness ==
        Brightness.dark;
  }

  // ── Map callbacks ─────────────────────────────────────────

  void _onMapCreated(MapLibreMapController controller) {
    _mapController = controller;
  }

  Future<void> _onStyleLoaded() async {
    if (_layersRendered) return;
    _layersRendered = true;

    await _renderRoutes();
    _fitAllLocations();
  }

  // ── Route rendering ───────────────────────────────────────

  /// Adds GeoJSON sources and style layers for all routes and waypoints.
  Future<void> _renderRoutes() async {
    final ctrl = _mapController;
    if (ctrl == null) return;
    final locations = widget.plan.locations.where((l) => !l.isDeleted).toList();
    if (locations.isEmpty) return;

    final vroom = widget.vroomResponse;

    // ── Route lines per day ──────────────────────────────────
    if (vroom != null) {
      for (final route in vroom.routes) {
        final dayIdx = route.vehicleId - 1;
        final coords = extractVroomRouteCoordinates(route);

        if (coords.length < 2) continue;

        final geojson = {
          'type': 'FeatureCollection',
          'features': [
            {
              'type': 'Feature',
              'geometry': {'type': 'LineString', 'coordinates': coords},
              'properties': {'day': dayIdx},
            }
          ],
        };

        final sourceId = 'route-day-$dayIdx';
        try {
          await ctrl.addSource(
            sourceId,
            GeojsonSourceProperties(data: geojson),
          );
          await ctrl.addLineLayer(
            sourceId,
            'route-line-$dayIdx',
            LineLayerProperties(
              lineColor: _dayHex(dayIdx),
              lineWidth: 3.5,
              lineOpacity: 0.85,
              lineJoin: 'round',
              lineCap: 'round',
            ),
          );
        } catch (e) {
          debugPrint('[RoutePlanPage] Failed to add route layer $dayIdx: $e');
        }
      }
    }

    // ── Waypoint circles ─────────────────────────────────────
    final waypointFeatures = locations.asMap().entries.map((entry) {
      final index = entry.key;
      final loc = entry.value;
      final dayIdx = _getDayForLocation(loc.id);
      return {
        'type': 'Feature',
        'geometry': {
          'type': 'Point',
          'coordinates': [loc.longitude, loc.latitude],
        },
        'properties': {
          'id': loc.id,
          'name': loc.name,
          'day': dayIdx,
          'label': '${index + 1}',
        },
      };
    }).toList();

    final waypointsGeoJson = {
      'type': 'FeatureCollection',
      'features': waypointFeatures,
    };

    final featuresByDay = <int, List<Map<String, dynamic>>>{};
    for (final feature in waypointFeatures) {
      final props = feature['properties'];
      if (props is! Map) continue;
      final day = props['day'];
      if (day is! int) continue;
      featuresByDay
          .putIfAbsent(day, () => <Map<String, dynamic>>[])
          .add(feature);
    }

    try {
      await ctrl.addSource(
        'waypoints',
        GeojsonSourceProperties(data: waypointsGeoJson),
      );

      // White fill circle
      await ctrl.addCircleLayer(
        'waypoints',
        'waypoint-bg',
        const CircleLayerProperties(
          circleRadius: 9.0,
          circleColor: '#FFFFFF',
          circleStrokeColor: '#444444',
          circleStrokeWidth: 1.5,
        ),
      );

      // Use per-day layers with fixed colors to avoid iOS NSPredicate
      // restrictions on expression functions like MLN_MATCH / MLN_IF.
      for (final entry in featuresByDay.entries) {
        final day = entry.key;
        final features = entry.value;
        final sourceId = 'waypoints-day-$day';
        final layerId = 'waypoint-ring-day-$day';
        await ctrl.addSource(
          sourceId,
          GeojsonSourceProperties(
            data: {
              'type': 'FeatureCollection',
              'features': features,
            },
          ),
        );
        await ctrl.addCircleLayer(
          sourceId,
          layerId,
          CircleLayerProperties(
            circleRadius: 9.0,
            circleStrokeWidth: 3.0,
            circleColor: 'rgba(0,0,0,0)',
            circleStrokeColor: _dayHex(day),
          ),
        );
      }

      // Index number centered on each waypoint circle
      await ctrl.addSymbolLayer(
        'waypoints',
        'waypoint-label',
        const SymbolLayerProperties(
          textField: ['to-string', ['get', 'label']],
          textFont: ['KlokanTech Noto Sans CJK Bold'],
          textSize: 11,
          textAnchor: 'center',
          textOffset: [0.0, 0.0],
          textColor: '#1A1A1A',
          textHaloColor: '#FFFFFF',
          textHaloWidth: 1.2,
          textAllowOverlap: true,
          textIgnorePlacement: true,
        ),
      );

      // Place name below each waypoint
      await ctrl.addSymbolLayer(
        'waypoints',
        'waypoint-name',
        const SymbolLayerProperties(
          textField: ['to-string', ['get', 'name']],
          textFont: ['KlokanTech Noto Sans CJK Regular'],
          textSize: 11,
          textAnchor: 'top',
          textOffset: [0.0, 1.3],
          textColor: '#FFFFFF',
          textHaloColor: '#0F172A',
          textHaloWidth: 2.0,
          textAllowOverlap: false,
          textIgnorePlacement: false,
        ),
      );
    } catch (e) {
      debugPrint('[RoutePlanPage] Failed to add waypoint layers: $e');
    }
  }

  // ── Camera helpers ────────────────────────────────────────

  void _fitAllLocations() {
    final locations = widget.plan.locations.where((l) => !l.isDeleted).toList();
    if (locations.isEmpty || _mapController == null) return;

    final lats = locations.map((l) => l.latitude);
    final lons = locations.map((l) => l.longitude);

    final minLat = lats.reduce((a, b) => a < b ? a : b);
    final maxLat = lats.reduce((a, b) => a > b ? a : b);
    final minLon = lons.reduce((a, b) => a < b ? a : b);
    final maxLon = lons.reduce((a, b) => a > b ? a : b);

    _mapController!.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat - 0.05, minLon - 0.05),
          northeast: LatLng(maxLat + 0.05, maxLon + 0.05),
        ),
        left: 48,
        top: 48,
        right: 48,
        bottom: 48,
      ),
    );
  }

  void _flyToDay(int dayIndex) {
    final vroom = widget.vroomResponse;
    if (vroom == null || _mapController == null) return;

    VroomRoute? route;
    try {
      route = vroom.routes.firstWhere((r) => r.vehicleId - 1 == dayIndex);
    } catch (_) {
      return;
    }

    final coords = extractVroomRouteCoordinates(route);
    if (coords.length < 2) {
      _fitAllLocations();
      return;
    }

    final lats = coords.map((s) => s[1]);
    final lons = coords.map((s) => s[0]);

    _mapController!.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(
            lats.reduce((a, b) => a < b ? a : b) - 0.03,
            lons.reduce((a, b) => a < b ? a : b) - 0.03,
          ),
          northeast: LatLng(
            lats.reduce((a, b) => a > b ? a : b) + 0.03,
            lons.reduce((a, b) => a > b ? a : b) + 0.03,
          ),
        ),
        left: 48,
        top: 48,
        right: 48,
        bottom: 48,
      ),
    );
  }

  // ── Data helpers ──────────────────────────────────────────

  int _getDayForLocation(String locationId) {
    for (int i = 0; i < widget.plan.dailyItineraries.length; i++) {
      if (widget.plan.dailyItineraries[i].locationIds.contains(locationId)) {
        return i;
      }
    }
    return 0;
  }

  // ── Build ─────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final locations = widget.plan.locations.where((l) => !l.isDeleted).toList();

    final dayCount = widget.plan.dailyItineraries.length;
    final locCount = locations.length;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF1E1E2E) : Colors.white,
        foregroundColor: isDark ? Colors.white : Colors.black87,
        elevation: 0,
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.plan.title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            Text(
              '$dayCount天 · $locCount个地点',
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.white54 : Colors.black54,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.fit_screen_outlined,
              size: 22,
              color: isDark ? Colors.white70 : Colors.black54,
            ),
            tooltip: '查看全程',
            onPressed: _fitAllLocations,
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Map ─────────────────────────────────────────────
          Expanded(
            flex: 5,
            child: _buildMap(isDark, locations),
          ),

          // ── Day timeline ─────────────────────────────────────
          Expanded(
            flex: 4,
            child: DayTimeline(
              plan: widget.plan,
              vroomResponse: widget.vroomResponse,
              selectedDay: _selectedDay,
              onDayChanged: (day) {
                setState(() => _selectedDay = day);
                _flyToDay(day);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMap(bool isDark, List<TravelLocation> locations) {
    // Show placeholder while loading style
    if (_styleLoading || _styleString == null) {
      if (!_styleLoading && _styleString == null) {
        // Style load failed — fall back to default MapLibre demo style
        return _MapLibreWidget(
          styleString: 'https://demotiles.maplibre.org/style.json',
          locations: locations,
          onMapCreated: _onMapCreated,
          onStyleLoaded: _onStyleLoaded,
        );
      }
      return Container(
        color: isDark ? const Color(0xFF1A1A2E) : const Color(0xFFF0F0F0),
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    return _MapLibreWidget(
      styleString: _styleString!,
      locations: locations,
      onMapCreated: _onMapCreated,
      onStyleLoaded: _onStyleLoaded,
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Separate stateless widget to avoid rebuilds resetting the map
// ─────────────────────────────────────────────────────────────

class _MapLibreWidget extends StatelessWidget {
  const _MapLibreWidget({
    required this.styleString,
    required this.locations,
    required this.onMapCreated,
    required this.onStyleLoaded,
  });

  final String styleString;
  final List<TravelLocation> locations;
  final MapCreatedCallback onMapCreated;
  final VoidCallback onStyleLoaded;

  @override
  Widget build(BuildContext context) {
    // Compute initial camera position from first location
    final initTarget = locations.isNotEmpty
        ? LatLng(locations.first.latitude, locations.first.longitude)
        : const LatLng(39.9073, 116.3912); // Beijing fallback

    return MaplibreMap(
      styleString: styleString,
      initialCameraPosition: CameraPosition(
        target: initTarget,
        zoom: 7,
        bearing: 0,
        tilt: 0,
      ),
      onMapCreated: onMapCreated,
      onStyleLoadedCallback: onStyleLoaded,
      rotateGesturesEnabled: false,
      scrollGesturesEnabled: true,
      tiltGesturesEnabled: false,
      zoomGesturesEnabled: true,
      compassEnabled: false,
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Colour helpers
// ─────────────────────────────────────────────────────────────

const _kDayHexColors = [
  '#2196F3', // blue
  '#E91E63', // pink
  '#4CAF50', // green
  '#FF9800', // orange
  '#9C27B0', // purple
  '#00BCD4', // cyan
  '#FF5722', // deep orange
];

String _dayHex(int index) => _kDayHexColors[index % _kDayHexColors.length];
