import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/plan/domain/models/travel_plan.dart';
import 'route_planning_service.dart';

class MapSnapshotService {
  MapSnapshotService._();

  static final MapSnapshotService instance = MapSnapshotService._();
  static const MethodChannel _channel =
      MethodChannel('wander_plan/map_snapshot');

  Future<Uint8List?> captureShareMap({
    required TravelPlan plan,
    required bool isDarkMode,
    double width = 1125,
    double height = 600,
  }) async {
    if (kIsWeb || !Platform.isIOS) return null;

    final markers = _buildMarkers(plan);
    final routePoints = _buildRoutePoints(plan, markers);
    if (markers.isEmpty && routePoints.isEmpty) return null;

    try {
      final bytes = await _channel.invokeMethod<Uint8List>(
        'captureShareMap',
        {
          'width': width.round(),
          'height': height.round(),
          'darkMode': isDarkMode,
          'markers': markers
              .map(
                (marker) => {
                  'index': marker.index,
                  'name': marker.name,
                  'latitude': marker.latitude,
                  'longitude': marker.longitude,
                },
              )
              .toList(growable: false),
          'routePoints': routePoints
              .map(
                (point) => {
                  'latitude': point.latitude,
                  'longitude': point.longitude,
                },
              )
              .toList(growable: false),
        },
      );
      if (bytes == null || bytes.isEmpty) return null;
      return bytes;
    } catch (error) {
      debugPrint('[MapSnapshotService] captureShareMap failed: $error');
      return null;
    }
  }

  List<_SnapshotMarker> _buildMarkers(TravelPlan plan) {
    final orderedLocations = _orderedActiveLocations(plan);
    return [
      for (int i = 0; i < orderedLocations.length; i++)
        _SnapshotMarker(
          index: i + 1,
          name: orderedLocations[i].name,
          latitude: orderedLocations[i].latitude,
          longitude: orderedLocations[i].longitude,
        ),
    ];
  }

  List<_SnapshotPoint> _buildRoutePoints(
    TravelPlan plan,
    List<_SnapshotMarker> markers,
  ) {
    final overview = decodeVroomPolylineGeometry(plan.overviewGeometry);
    if (overview.length >= 2) {
      return overview
          .map(
            (point) => _SnapshotPoint(
              latitude: point[1],
              longitude: point[0],
            ),
          )
          .toList(growable: false);
    }

    if (plan.routes.isNotEmpty) {
      final points = <_SnapshotPoint>[];
      for (final route in _orderedRoutes(plan)) {
        final decodedGeometry = decodeVroomPolylineGeometry(
          route.geometry,
          fallbackStart: route.points.isNotEmpty
              ? [
                  route.points.first.longitude,
                  route.points.first.latitude,
                ]
              : null,
          fallbackEnd: route.points.length > 1
              ? [
                  route.points.last.longitude,
                  route.points.last.latitude,
                ]
              : null,
        );
        final routePoints = decodedGeometry.length >= 2
            ? decodedGeometry
                .map(
                  (point) => _SnapshotPoint(
                    latitude: point[1],
                    longitude: point[0],
                  ),
                )
                .toList(growable: false)
            : route.points
                .map(
                  (point) => _SnapshotPoint(
                    latitude: point.latitude,
                    longitude: point.longitude,
                  ),
                )
                .toList(growable: false);
        for (final point in routePoints) {
          if (points.isNotEmpty && _samePoint(points.last, point)) continue;
          points.add(point);
        }
      }
      if (points.length >= 2) return points;
    }

    if (markers.length >= 2) {
      return markers
          .map(
            (marker) => _SnapshotPoint(
              latitude: marker.latitude,
              longitude: marker.longitude,
            ),
          )
          .toList(growable: false);
    }
    return const [];
  }

  List<TravelLocation> _orderedActiveLocations(TravelPlan plan) {
    final active = plan.locations
        .where((location) => !location.isDeleted)
        .toList(growable: false);
    if (active.isEmpty) return const [];

    final byId = {for (final location in active) location.id: location};
    final ordered = <TravelLocation>[];
    final usedIds = <String>{};

    void appendLocationId(String? locationId) {
      if (locationId == null || !usedIds.add(locationId)) return;
      final location = byId[locationId];
      if (location != null) ordered.add(location);
    }

    for (final locationId in plan.orderedPlaceIds) {
      appendLocationId(locationId);
    }
    final sortedDaily = plan.dailyItineraries.toList(growable: false)
      ..sort((a, b) => a.day.compareTo(b.day));
    for (final itinerary in sortedDaily) {
      for (final locationId in itinerary.locationIds) {
        appendLocationId(locationId);
      }
    }

    final remaining =
        active.where((location) => !usedIds.contains(location.id)).toList();
    remaining.sort((a, b) {
      final ao = a.order ?? 1 << 20;
      final bo = b.order ?? 1 << 20;
      if (ao != bo) return ao.compareTo(bo);
      return a.name.compareTo(b.name);
    });
    ordered.addAll(remaining);
    return ordered;
  }

  List<TravelRoute> _orderedRoutes(TravelPlan plan) {
    if (plan.routes.length <= 1) return plan.routes;

    final routeById = {
      for (final route in plan.routes)
        if (route.id.trim().isNotEmpty) route.id: route,
    };
    final ordered = <TravelRoute>[];
    final consumedIds = <String>{};

    final sortedDaily = plan.dailyItineraries.toList(growable: false)
      ..sort((a, b) => a.day.compareTo(b.day));
    for (final itinerary in sortedDaily) {
      for (final routeId in itinerary.routeIds) {
        final route = routeById[routeId];
        if (route == null || !consumedIds.add(route.id)) continue;
        ordered.add(route);
      }
    }

    for (final route in plan.routes) {
      if (route.id.trim().isNotEmpty && consumedIds.contains(route.id)) {
        continue;
      }
      ordered.add(route);
    }
    return ordered;
  }

  bool _samePoint(_SnapshotPoint a, _SnapshotPoint b) {
    return (a.latitude - b.latitude).abs() < 1e-7 &&
        (a.longitude - b.longitude).abs() < 1e-7;
  }
}

final mapSnapshotServiceProvider =
    Provider<MapSnapshotService>((ref) => MapSnapshotService.instance);

class _SnapshotMarker {
  const _SnapshotMarker({
    required this.index,
    required this.name,
    required this.latitude,
    required this.longitude,
  });

  final int index;
  final String name;
  final double latitude;
  final double longitude;
}

class _SnapshotPoint {
  const _SnapshotPoint({
    required this.latitude,
    required this.longitude,
  });

  final double latitude;
  final double longitude;
}
