import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../../../core/services/geo_search_service.dart';
import '../../../../core/services/route_planning_service.dart';
import '../../../plan/domain/models/travel_plan.dart';

class MapLayerController {
  static const String _countriesGeoJsonAsset =
      'assets/source/countries.geojson';
  static const String _markerPngAsset = 'assets/sprite/marker.png';
  static const String _countriesSourceId = 'wander-countries-source';
  static const String _placesSourceId = 'wander-places-source';
  static const String _selectedPlaceSourceId = 'wander-selected-place-source';
  static const String _routeSourceId = 'wander-route-source';
  static const String _markerIconId = 'wander-marker-icon';

  static const String _countriesFillLayerId = 'wander-countries-fill-layer';
  static const String _countriesLineLayerId = 'wander-countries-line-layer';
  static const String _placeMarkerLayerId = 'wander-place-marker-layer';
  static const String _placeMarkerIconLayerId =
      'wander-place-marker-icon-layer';
  static const String _placeIndexLayerId = 'wander-place-index-layer';
  static const String _placeNameLayerId = 'wander-place-name-layer';

  static const String _selectedPlaceHaloLayerId =
      'wander-selected-place-halo-layer';
  static const String _selectedPlaceMarkerLayerId =
      'wander-selected-place-marker-layer';
  static const String _selectedPlaceMarkerIconLayerId =
      'wander-selected-place-marker-icon-layer';
  static const String _selectedPlaceNameLayerId =
      'wander-selected-place-name-layer';

  static const String _routeLineLayerId = 'wander-route-line-layer';

  MapLibreMapController? _ctrl;
  bool _styleLayersReady = false;
  bool _countriesLoaded = false;
  bool _markerImageReady = false;
  Map<String, dynamic>? _countriesGeoJsonCache;

  String? _lastPlacesSignature;
  String? _lastRouteSignature;
  String? _lastFocusedPlaceId;

  void attach(MapLibreMapController controller) {
    _ctrl = controller;
    _styleLayersReady = false;
    _countriesLoaded = false;
    _markerImageReady = false;
    _lastPlacesSignature = null;
    _lastRouteSignature = null;
    _lastFocusedPlaceId = null;
  }

  bool get isAttached => _ctrl != null;

  Future<void> ensureBaseLayers() async {
    final ctrl = _ctrl;
    if (ctrl == null) return;
    await _ensureStyleLayers(ctrl);
  }

  Future<void> loadRoute(
    TravelPlan plan, {
    VroomResponse? vroomResponse,
    List<GeoCandidate> candidates = const [],
    String? focusedPlaceId,
  }) async {
    final ctrl = _ctrl;
    if (ctrl == null) return;

    final routeLocations = plan.locations
        .where((l) => !l.isDeleted)
        .where((l) => _isValidLatLon(l.latitude, l.longitude))
        .toList(growable: false);
    final markerLocations = _mergeMarkerLocations(
      routeLocations: routeLocations,
      candidates: candidates,
    );
    if (markerLocations.isEmpty) {
      await clearAll();
      return;
    }

    await _ensureStyleLayers(ctrl);

    final previousPlacesSignature = _lastPlacesSignature;
    final previousFocusedPlaceId = _lastFocusedPlaceId;

    final placesSignature = _buildPlacesSignature(markerLocations);
    final routeFeatures = _buildRouteFeatures(
      plan: plan,
      routeLocations: routeLocations,
      vroomResponse: vroomResponse,
    );
    final routeSignature = _buildRouteSignature(routeFeatures);
    final focusedPlace = _findLocationById(markerLocations, focusedPlaceId);

    if (placesSignature != _lastPlacesSignature) {
      await ctrl.setGeoJsonSource(
        _placesSourceId,
        _featureCollection(_buildPlaceFeatures(markerLocations)),
      );
      _lastPlacesSignature = placesSignature;
    }

    if (focusedPlace?.id != _lastFocusedPlaceId) {
      await ctrl.setGeoJsonSource(
        _selectedPlaceSourceId,
        focusedPlace == null
            ? _emptyFeatureCollection()
            : _featureCollection([_pointFeature(focusedPlace)]),
      );
      _lastFocusedPlaceId = focusedPlace?.id;
    }

    if (routeSignature != _lastRouteSignature) {
      await ctrl.setGeoJsonSource(
        _routeSourceId,
        _featureCollection(routeFeatures),
      );
      _lastRouteSignature = routeSignature;
    }

    if (focusedPlace != null && focusedPlace.id != previousFocusedPlaceId) {
      await _animateToPlace(ctrl, focusedPlace);
      return;
    }

    if (placesSignature != previousPlacesSignature) {
      await _animateCameraToBounds(ctrl, markerLocations);
    }
  }

  Future<void> clearAll() async {
    final ctrl = _ctrl;
    if (ctrl == null || !_styleLayersReady) return;

    _lastPlacesSignature = null;
    _lastRouteSignature = null;
    _lastFocusedPlaceId = null;

    await ctrl.setGeoJsonSource(_placesSourceId, _emptyFeatureCollection());
    await ctrl.setGeoJsonSource(
      _selectedPlaceSourceId,
      _emptyFeatureCollection(),
    );
    await ctrl.setGeoJsonSource(_routeSourceId, _emptyFeatureCollection());
  }

  Future<void> _ensureStyleLayers(MapLibreMapController ctrl) async {
    if (_styleLayersReady) return;

    await ctrl.addGeoJsonSource(_countriesSourceId, _emptyFeatureCollection());
    await ctrl.addGeoJsonSource(_placesSourceId, _emptyFeatureCollection());
    await ctrl.addGeoJsonSource(
      _selectedPlaceSourceId,
      _emptyFeatureCollection(),
    );
    await ctrl.addGeoJsonSource(_routeSourceId, _emptyFeatureCollection());

    await ctrl.addFillLayer(
      _countriesSourceId,
      _countriesFillLayerId,
      const FillLayerProperties(
        fillColor: '#334155',
        fillOpacity: 0.13,
      ),
    );

    await ctrl.addLineLayer(
      _countriesSourceId,
      _countriesLineLayerId,
      const LineLayerProperties(
        lineColor: '#64748B',
        lineWidth: 0.9,
        lineOpacity: 0.7,
      ),
    );

    await ctrl.addLineLayer(
      _routeSourceId,
      _routeLineLayerId,
      const LineLayerProperties(
        lineColor: '#16A34A',
        lineWidth: 4.4,
        lineOpacity: 0.94,
        lineJoin: 'round',
        lineCap: 'round',
      ),
    );

    await _ensureMarkerImage(ctrl);

    if (_markerImageReady) {
      await ctrl.addSymbolLayer(
        _placesSourceId,
        _placeMarkerIconLayerId,
        const SymbolLayerProperties(
          iconImage: _markerIconId,
          iconAnchor: 'bottom',
          iconSize: 0.86,
          iconAllowOverlap: true,
          iconIgnorePlacement: true,
        ),
      );
    } else {
      await ctrl.addCircleLayer(
        _placesSourceId,
        _placeMarkerLayerId,
        const CircleLayerProperties(
          circleColor: '#16A34A',
          circleRadius: 6.5,
          circleStrokeColor: '#FFFFFF',
          circleStrokeWidth: 1.8,
        ),
      );
    }

    await ctrl.addSymbolLayer(
      _placesSourceId,
      _placeIndexLayerId,
      const SymbolLayerProperties(
        textField: '{label}',
        textFont: ['KlokanTech Noto Sans CJK Bold'],
        textSize: 11,
        textAnchor: 'center',
        textOffset: [0.0, -0.08],
        textColor: '#FFFFFF',
        textHaloColor: '#0F172A',
        textHaloWidth: 1.1,
        textAllowOverlap: true,
        textIgnorePlacement: true,
      ),
    );

    await ctrl.addSymbolLayer(
      _placesSourceId,
      _placeNameLayerId,
      const SymbolLayerProperties(
        textField: '{name}',
        textFont: ['KlokanTech Noto Sans CJK Regular'],
        textSize: 12,
        textAnchor: 'top',
        textOffset: [0.0, 1.3],
        textColor: '#FFFFFF',
        textHaloColor: '#0F172A',
        textHaloWidth: 2.2,
        textAllowOverlap: true,
        textIgnorePlacement: true,
      ),
    );

    await ctrl.addCircleLayer(
      _selectedPlaceSourceId,
      _selectedPlaceHaloLayerId,
      const CircleLayerProperties(
        circleColor: '#F97316',
        circleRadius: 11,
        circleOpacity: 0.22,
      ),
    );

    if (_markerImageReady) {
      await ctrl.addSymbolLayer(
        _selectedPlaceSourceId,
        _selectedPlaceMarkerIconLayerId,
        const SymbolLayerProperties(
          iconImage: _markerIconId,
          iconAnchor: 'bottom',
          iconSize: 0.92,
          iconAllowOverlap: true,
          iconIgnorePlacement: true,
        ),
      );
    } else {
      await ctrl.addCircleLayer(
        _selectedPlaceSourceId,
        _selectedPlaceMarkerLayerId,
        const CircleLayerProperties(
          circleColor: '#F97316',
          circleRadius: 7.5,
          circleStrokeColor: '#FFFFFF',
          circleStrokeWidth: 2.4,
        ),
      );
    }

    await ctrl.addSymbolLayer(
      _selectedPlaceSourceId,
      _selectedPlaceNameLayerId,
      const SymbolLayerProperties(
        textField: '{name}',
        textFont: ['KlokanTech Noto Sans CJK Bold'],
        textSize: 13,
        textAnchor: 'top',
        textOffset: [0.0, 1.5],
        textColor: '#FFFFFF',
        textHaloColor: '#7C2D12',
        textHaloWidth: 2.3,
        textAllowOverlap: true,
        textIgnorePlacement: true,
      ),
    );

    await _loadCountriesSource(ctrl);
    _styleLayersReady = true;
  }

  Future<void> _ensureMarkerImage(MapLibreMapController ctrl) async {
    if (_markerImageReady) return;
    try {
      final data = await rootBundle.load(_markerPngAsset);
      final bytes = data.buffer.asUint8List();
      await ctrl.addImage(_markerIconId, bytes);
      _markerImageReady = true;
      debugPrint(
        '[MapLayerController] marker 图标注册成功 bytes=${bytes.length}',
      );
    } catch (e) {
      _markerImageReady = false;
      debugPrint('[MapLayerController] marker 图标注册失败: $e');
    }
  }

  Future<void> _loadCountriesSource(MapLibreMapController ctrl) async {
    if (_countriesLoaded) return;
    try {
      final data = await _loadCountriesGeoJson();
      await ctrl.setGeoJsonSource(_countriesSourceId, data);
      _countriesLoaded = true;
    } catch (e) {
      debugPrint('[MapLayerController] 国家边界加载失败: $e');
    }
  }

  Future<Map<String, dynamic>> _loadCountriesGeoJson() async {
    final cached = _countriesGeoJsonCache;
    if (cached != null) return cached;

    try {
      final raw = await rootBundle.loadString(_countriesGeoJsonAsset);
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        _countriesGeoJsonCache = decoded;
        return decoded;
      }
    } catch (e) {
      debugPrint('[MapLayerController] 国家边界数据解析失败: $e');
    }
    return _emptyFeatureCollection();
  }

  List<Map<String, dynamic>> _buildPlaceFeatures(
    List<TravelLocation> locations,
  ) {
    return locations.asMap().entries.map((entry) {
      final index = entry.key;
      final location = entry.value;
      return {
        'type': 'Feature',
        'geometry': {
          'type': 'Point',
          'coordinates': [location.longitude, location.latitude],
        },
        'properties': {
          'id': location.id,
          'name': location.name,
          'label': '${index + 1}',
        },
      };
    }).toList(growable: false);
  }

  Map<String, dynamic> _pointFeature(TravelLocation location) {
    return {
      'type': 'Feature',
      'geometry': {
        'type': 'Point',
        'coordinates': [location.longitude, location.latitude],
      },
      'properties': {
        'id': location.id,
        'name': location.name,
      },
    };
  }

  List<Map<String, dynamic>> _buildRouteFeatures({
    required TravelPlan plan,
    required List<TravelLocation> routeLocations,
    required VroomResponse? vroomResponse,
  }) {
    final features = <Map<String, dynamic>>[];
    final locationById = {
      for (final location in routeLocations) location.id: location,
    };

    final overviewCoordinates = _sanitizeLineCoordinates(
      decodeVroomPolylineGeometry(vroomResponse?.overviewGeometry),
    );
    if (overviewCoordinates.length >= 2) {
      features.add(
        _lineFeature(
          overviewCoordinates,
          id: 'overview',
          day: 1,
        ),
      );
      return features;
    }

    if (plan.routes.isNotEmpty) {
      for (final route in plan.routes) {
        final day = _dayForRouteId(route.id, plan.dailyItineraries);
        final coordinates = _sanitizeLineCoordinates(
          route.points
              .map((point) => [point.longitude, point.latitude])
              .toList(growable: false),
        );
        if (coordinates.length < 2) continue;
        features.add(
          _lineFeature(
            coordinates,
            id: route.id,
            day: day,
          ),
        );
      }
      if (features.isNotEmpty) return features;
    }

    if (vroomResponse != null && vroomResponse.routes.isNotEmpty) {
      final sortedRoutes = [...vroomResponse.routes]
        ..sort((a, b) => a.vehicleId.compareTo(b.vehicleId));
      for (int routeIndex = 0; routeIndex < sortedRoutes.length; routeIndex++) {
        final route = sortedRoutes[routeIndex];
        final day = route.vehicleId > 0 ? route.vehicleId : routeIndex + 1;

        for (int legIndex = 0; legIndex < route.legs.length; legIndex++) {
          final coords = _sanitizeLineCoordinates(
            decodeVroomPolylineGeometry(route.legs[legIndex].geometry),
          );
          if (coords.length < 2) continue;
          features.add(
            _lineFeature(
              coords,
              id: 'route_${day}_$legIndex',
              day: day,
            ),
          );
        }

        if (route.legs.isEmpty) {
          final coords = _sanitizeLineCoordinates(
            extractVroomRouteCoordinates(route),
          );
          if (coords.length >= 2) {
            features.add(
              _lineFeature(
                coords,
                id: 'route_${day}_main',
                day: day,
              ),
            );
          }
        }
      }
      if (features.isNotEmpty) return features;
    }

    if (plan.dailyItineraries.isNotEmpty) {
      final sortedDays = [...plan.dailyItineraries]
        ..sort((a, b) => a.day.compareTo(b.day));
      for (final itinerary in sortedDays) {
        final ids = itinerary.locationIds;
        for (int i = 0; i < ids.length - 1; i++) {
          final from = locationById[ids[i]];
          final to = locationById[ids[i + 1]];
          if (from == null || to == null) continue;
          features.add(
            _lineFeature(
              [
                [from.longitude, from.latitude],
                [to.longitude, to.latitude],
              ],
              id: 'day_${itinerary.day}_$i',
              day: itinerary.day,
            ),
          );
        }
      }
      if (features.isNotEmpty) return features;
    }

    if (routeLocations.length >= 2) {
      final coords = _sanitizeLineCoordinates(
        routeLocations
            .map((location) => [location.longitude, location.latitude])
            .toList(growable: false),
      );
      if (coords.length < 2) return features;
      features.add(
        _lineFeature(
          coords,
          id: 'preview',
          day: 1,
        ),
      );
    }

    return features;
  }

  int _dayForRouteId(String routeId, List<DailyItinerary> itineraries) {
    for (final itinerary in itineraries) {
      if (itinerary.routeIds.contains(routeId)) {
        return itinerary.day;
      }
    }
    return 1;
  }

  Map<String, dynamic> _lineFeature(
    List<List<double>> coordinates, {
    required String id,
    required int day,
  }) {
    return {
      'type': 'Feature',
      'id': id,
      'geometry': {
        'type': 'LineString',
        'coordinates': coordinates,
      },
      'properties': {
        'day': day,
      },
    };
  }

  String _buildPlacesSignature(List<TravelLocation> locations) {
    final buffer = StringBuffer();
    for (final location in locations) {
      buffer
        ..write(location.id)
        ..write('@')
        ..write(location.name.trim())
        ..write('@')
        ..write(location.latitude.toStringAsFixed(6))
        ..write(',')
        ..write(location.longitude.toStringAsFixed(6))
        ..write('|');
    }
    return buffer.toString();
  }

  String _buildRouteSignature(List<Map<String, dynamic>> features) {
    final buffer = StringBuffer();
    for (final feature in features) {
      final geometry = feature['geometry'] as Map<String, dynamic>?;
      final coords = geometry?['coordinates'] as List?;
      if (coords == null || coords.isEmpty) {
        buffer.write('0|');
        continue;
      }

      final props = feature['properties'] as Map<String, dynamic>? ?? const {};
      buffer
        ..write(props['day'])
        ..write(':')
        ..write(coords.length);
      for (final coord in coords) {
        final point = (coord as List).cast<num>();
        buffer
          ..write('@')
          ..write(point[0].toDouble().toStringAsFixed(6))
          ..write(',')
          ..write(point[1].toDouble().toStringAsFixed(6));
      }
      buffer.write('|');
    }
    return buffer.toString();
  }

  TravelLocation? _findLocationById(
    List<TravelLocation> locations,
    String? placeId,
  ) {
    if (placeId == null || placeId.trim().isEmpty) return null;
    for (final location in locations) {
      if (location.id == placeId) return location;
    }
    return null;
  }

  Map<String, dynamic> _featureCollection(List<Map<String, dynamic>> features) {
    return {
      'type': 'FeatureCollection',
      'features': features,
    };
  }

  Map<String, dynamic> _emptyFeatureCollection() {
    return const {
      'type': 'FeatureCollection',
      'features': [],
    };
  }

  Future<void> _animateToPlace(
    MapLibreMapController ctrl,
    TravelLocation place,
  ) async {
    if (!_isValidLatLon(place.latitude, place.longitude)) return;
    try {
      await ctrl.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(place.latitude, place.longitude),
          11.8,
        ),
      );
    } catch (e) {
      debugPrint('[MapLayerController] 聚焦地点失败: $e');
    }
  }

  Future<void> _animateCameraToBounds(
    MapLibreMapController ctrl,
    List<TravelLocation> locations,
  ) async {
    final valid = locations
        .where((l) => _isValidLatLon(l.latitude, l.longitude))
        .toList(growable: false);
    if (valid.isEmpty) return;
    try {
      final lats = valid.map((l) => l.latitude);
      final lngs = valid.map((l) => l.longitude);
      await ctrl.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(
              lats.reduce(math.min) - 0.05,
              lngs.reduce(math.min) - 0.05,
            ),
            northeast: LatLng(
              lats.reduce(math.max) + 0.05,
              lngs.reduce(math.max) + 0.05,
            ),
          ),
          left: 48,
          top: 48,
          right: 48,
          bottom: 48,
        ),
      );
    } catch (e) {
      debugPrint('[MapLayerController] 相机动画失败: $e');
    }
  }

  List<TravelLocation> _mergeMarkerLocations({
    required List<TravelLocation> routeLocations,
    required List<GeoCandidate> candidates,
  }) {
    final merged = <TravelLocation>[
      ...routeLocations.where((e) => _isValidLatLon(e.latitude, e.longitude)),
    ];
    final seen = <String>{};

    String keyOf({
      required String name,
      required double lat,
      required double lon,
    }) {
      return '${name.trim().toLowerCase()}@${lat.toStringAsFixed(6)},${lon.toStringAsFixed(6)}';
    }

    for (final loc in routeLocations) {
      seen.add(
        keyOf(name: loc.name, lat: loc.latitude, lon: loc.longitude),
      );
    }

    for (final candidate in candidates) {
      if (!_isValidLatLon(candidate.latitude, candidate.longitude)) {
        continue;
      }
      final key = keyOf(
        name: candidate.name,
        lat: candidate.latitude,
        lon: candidate.longitude,
      );
      if (seen.contains(key)) continue;
      seen.add(key);
      merged.add(
        TravelLocation(
          id: 'candidate_${merged.length + 1}',
          name: candidate.name,
          latitude: candidate.latitude,
          longitude: candidate.longitude,
        ),
      );
    }

    return merged;
  }

  bool _isValidLatLon(double lat, double lon) {
    if (!lat.isFinite || !lon.isFinite) return false;
    if (lat.isNaN || lon.isNaN) return false;
    return lat >= -90 && lat <= 90 && lon >= -180 && lon <= 180;
  }

  List<List<double>> _sanitizeLineCoordinates(List<List<double>> coordinates) {
    if (coordinates.isEmpty) return const [];

    final sanitized = <List<double>>[];
    for (final point in coordinates) {
      if (point.length < 2) continue;
      final lon = point[0];
      final lat = point[1];
      if (!_isValidLatLon(lat, lon)) continue;
      if (sanitized.isNotEmpty &&
          sanitized.last[0] == lon &&
          sanitized.last[1] == lat) {
        continue;
      }
      sanitized.add([lon, lat]);
    }
    return sanitized;
  }
}
