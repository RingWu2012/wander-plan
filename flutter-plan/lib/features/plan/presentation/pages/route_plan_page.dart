import 'dart:async';

import 'package:apple_maps_flutter/apple_maps_flutter.dart' as amap;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as latlng;

import 'package:flutter_plan/core/services/route_planning_service.dart';
import 'package:flutter_plan/features/plan/domain/models/travel_plan.dart';

import '../widgets/day_timeline.dart';

class RoutePlanPage extends StatefulWidget {
  const RoutePlanPage({
    required this.plan,
    required this.vroomResponse,
    super.key,
  });

  final TravelPlan plan;
  final VroomResponse? vroomResponse;

  @override
  State<RoutePlanPage> createState() => _RoutePlanPageState();
}

class _RoutePlanPageState extends State<RoutePlanPage> {
  final MapController _flutterMapController = MapController();

  amap.AppleMapController? _appleMapController;
  bool _mapReady = false;
  int _selectedDay = 0;

  List<TravelLocation> get _locations => widget.plan.locations
      .where((location) => !location.isDeleted)
      .toList(growable: false);

  List<_RouteSegment> get _segments => _buildRouteSegments();

  List<_StopMarker> get _stops => [
        for (int i = 0; i < _locations.length; i++)
          _StopMarker(
            index: i + 1,
            name: _locations[i].name,
            coordinate: _PlanCoordinate(
              latitude: _locations[i].latitude,
              longitude: _locations[i].longitude,
            ),
            dayIndex: _getDayForLocation(_locations[i].id),
          ),
      ];

  @override
  void didUpdateWidget(covariant RoutePlanPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_fitAllLocations());
    });
  }

  @override
  void dispose() {
    _flutterMapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dayCount = widget.plan.dailyItineraries.length;
    final locCount = _locations.length;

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
          Expanded(
            flex: 5,
            child: _buildMap(),
          ),
          Expanded(
            flex: 4,
            child: DayTimeline(
              plan: widget.plan,
              vroomResponse: widget.vroomResponse,
              selectedDay: _selectedDay,
              onDayChanged: (day) {
                setState(() => _selectedDay = day);
                unawaited(_flyToDay(day));
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMap() {
    if (_locations.isEmpty) {
      return Container(
        color: const Color(0xFFEAF2FB),
        alignment: Alignment.center,
        child: const Text('没有可显示的地点'),
      );
    }

    final body = defaultTargetPlatform == TargetPlatform.iOS
        ? _buildAppleMap()
        : _buildFlutterMap();

    return DecoratedBox(
      decoration: const BoxDecoration(color: Color(0xFFDDEAF8)),
      child: Stack(
        children: [
          Positioned.fill(child: body),
          Positioned(
            top: 14,
            right: 14,
            child: _MapCircleButton(
              icon: Icons.fit_screen_outlined,
              onTap: _fitAllLocations,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppleMap() {
    final first = _locations.first;
    return amap.AppleMap(
      initialCameraPosition: amap.CameraPosition(
        target: amap.LatLng(first.latitude, first.longitude),
        zoom: 8,
      ),
      onMapCreated: (controller) {
        _appleMapController = controller;
        _mapReady = true;
        unawaited(_fitAllLocations());
      },
      mapType: amap.MapType.standard,
      compassEnabled: false,
      rotateGesturesEnabled: false,
      pitchGesturesEnabled: false,
      myLocationEnabled: true,
      myLocationButtonEnabled: false,
      annotations: {
        for (final stop in _stops)
          amap.Annotation(
            annotationId: amap.AnnotationId('stop_${stop.index}'),
            position: amap.LatLng(
              stop.coordinate.latitude,
              stop.coordinate.longitude,
            ),
            icon: amap.BitmapDescriptor.markerAnnotationWithHue(
              _dayHue(stop.dayIndex),
            ),
            infoWindow: amap.InfoWindow(
              title: stop.name,
              snippet: '第 ${stop.index} 站 · 第 ${stop.dayIndex + 1} 天',
            ),
          ),
      },
      polylines: {
        for (final segment in _segments)
          if (segment.points.length >= 2)
            amap.Polyline(
              polylineId: amap.PolylineId('day_${segment.dayIndex}'),
              color: segment.color,
              width: 5,
              points: [
                for (final point in segment.points)
                  amap.LatLng(point.latitude, point.longitude),
              ],
            ),
      },
    );
  }

  Widget _buildFlutterMap() {
    final first = _locations.first;
    return FlutterMap(
      mapController: _flutterMapController,
      options: MapOptions(
        initialCenter: latlng.LatLng(first.latitude, first.longitude),
        initialZoom: 8,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
        onMapReady: () {
          _mapReady = true;
          unawaited(_fitAllLocations());
        },
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'cn.wym.wanderplan',
        ),
        PolylineLayer(
          polylines: [
            for (final segment in _segments)
              if (segment.points.length >= 2)
                Polyline(
                  points: [
                    for (final point in segment.points)
                      latlng.LatLng(point.latitude, point.longitude),
                  ],
                  strokeWidth: 5,
                  color: segment.color,
                  borderStrokeWidth: 2,
                  borderColor: Colors.white.withValues(alpha: 0.85),
                ),
          ],
        ),
        MarkerLayer(
          markers: [
            for (final stop in _stops)
              Marker(
                point: latlng.LatLng(
                  stop.coordinate.latitude,
                  stop.coordinate.longitude,
                ),
                width: 108,
                height: 90,
                alignment: Alignment.topCenter,
                child: _RouteStopMarker(stop: stop),
              ),
          ],
        ),
      ],
    );
  }

  List<_RouteSegment> _buildRouteSegments() {
    final vroom = widget.vroomResponse;
    if (vroom != null && vroom.routes.isNotEmpty) {
      final segments = <_RouteSegment>[];
      for (final route in vroom.routes) {
        final dayIndex = (route.vehicleId - 1).clamp(0, _kDayColors.length - 1);
        final decoded = extractVroomRouteCoordinates(route);
        final points = <_PlanCoordinate>[];
        for (final point in decoded) {
          if (point.length < 2) continue;
          points.add(
            _PlanCoordinate(
              latitude: point[1],
              longitude: point[0],
            ),
          );
        }
        if (points.length >= 2) {
          segments.add(
            _RouteSegment(
              dayIndex: dayIndex,
              color: _dayColor(dayIndex),
              points: points,
            ),
          );
        }
      }
      if (segments.isNotEmpty) return segments;
    }

    final routePoints = <_PlanCoordinate>[];
    for (final route in widget.plan.routes) {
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
      final points = decodedGeometry.length >= 2
          ? decodedGeometry
              .map(
                (point) => _PlanCoordinate(
                  latitude: point[1],
                  longitude: point[0],
                ),
              )
              .toList(growable: false)
          : route.points
              .map(
                (point) => _PlanCoordinate(
                  latitude: point.latitude,
                  longitude: point.longitude,
                ),
              )
              .toList(growable: false);
      for (final point in points) {
        final next = _PlanCoordinate(
          latitude: point.latitude,
          longitude: point.longitude,
        );
        if (routePoints.isNotEmpty && routePoints.last == next) continue;
        routePoints.add(next);
      }
    }

    if (routePoints.length >= 2) {
      return [
        _RouteSegment(
          dayIndex: 0,
          color: _dayColor(0),
          points: routePoints,
        ),
      ];
    }

    if (_locations.length >= 2) {
      return [
        _RouteSegment(
          dayIndex: 0,
          color: _dayColor(0),
          points: [
            for (final location in _locations)
              _PlanCoordinate(
                latitude: location.latitude,
                longitude: location.longitude,
              ),
          ],
        ),
      ];
    }

    return const [];
  }

  Future<void> _fitAllLocations() async {
    await _focusPoints(
      [
        for (final location in _locations)
          _PlanCoordinate(
            latitude: location.latitude,
            longitude: location.longitude,
          ),
      ],
      bottomPadding: 52,
    );
  }

  Future<void> _flyToDay(int dayIndex) async {
    for (final segment in _segments) {
      if (segment.dayIndex == dayIndex && segment.points.length >= 2) {
        await _focusPoints(segment.points, bottomPadding: 52);
        return;
      }
    }

    final points = [
      for (final stop in _stops)
        if (stop.dayIndex == dayIndex) stop.coordinate,
    ];
    await _focusPoints(points, bottomPadding: 52);
  }

  Future<void> _focusPoints(
    List<_PlanCoordinate> points, {
    required double bottomPadding,
  }) async {
    if (!_mapReady || points.isEmpty) return;

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final controller = _appleMapController;
      if (controller == null) return;
      if (points.length == 1) {
        await controller.moveCamera(
          amap.CameraUpdate.newLatLngZoom(
            amap.LatLng(points.first.latitude, points.first.longitude),
            11.5,
          ),
        );
        return;
      }
      await controller.moveCamera(
        amap.CameraUpdate.newLatLngBounds(
          _toAppleBounds(points),
          bottomPadding,
        ),
      );
      return;
    }

    if (points.length == 1) {
      _flutterMapController.move(
        latlng.LatLng(points.first.latitude, points.first.longitude),
        11.5,
      );
      return;
    }

    _flutterMapController.fitCamera(
      CameraFit.coordinates(
        coordinates: [
          for (final point in points)
            latlng.LatLng(point.latitude, point.longitude),
        ],
        padding: EdgeInsets.fromLTRB(44, 44, 44, bottomPadding),
        maxZoom: 12.5,
      ),
    );
  }

  amap.LatLngBounds _toAppleBounds(List<_PlanCoordinate> points) {
    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;

    for (final point in points.skip(1)) {
      if (point.latitude < minLat) minLat = point.latitude;
      if (point.latitude > maxLat) maxLat = point.latitude;
      if (point.longitude < minLng) minLng = point.longitude;
      if (point.longitude > maxLng) maxLng = point.longitude;
    }

    return amap.LatLngBounds(
      southwest: amap.LatLng(minLat, minLng),
      northeast: amap.LatLng(maxLat, maxLng),
    );
  }

  int _getDayForLocation(String locationId) {
    for (int i = 0; i < widget.plan.dailyItineraries.length; i++) {
      if (widget.plan.dailyItineraries[i].locationIds.contains(locationId)) {
        return i;
      }
    }
    return 0;
  }
}

class _PlanCoordinate {
  const _PlanCoordinate({
    required this.latitude,
    required this.longitude,
  });

  final double latitude;
  final double longitude;

  @override
  bool operator ==(Object other) {
    return other is _PlanCoordinate &&
        other.latitude == latitude &&
        other.longitude == longitude;
  }

  @override
  int get hashCode => Object.hash(latitude, longitude);
}

class _RouteSegment {
  const _RouteSegment({
    required this.dayIndex,
    required this.color,
    required this.points,
  });

  final int dayIndex;
  final Color color;
  final List<_PlanCoordinate> points;
}

class _StopMarker {
  const _StopMarker({
    required this.index,
    required this.name,
    required this.coordinate,
    required this.dayIndex,
  });

  final int index;
  final String name;
  final _PlanCoordinate coordinate;
  final int dayIndex;
}

class _RouteStopMarker extends StatelessWidget {
  const _RouteStopMarker({required this.stop});

  final _StopMarker stop;

  @override
  Widget build(BuildContext context) {
    final color = _dayColor(stop.dayIndex);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          constraints: const BoxConstraints(maxWidth: 104),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Text(
            stop.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Color(0xFF17314B),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.28),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Text(
            '${stop.index}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}

class _MapCircleButton extends StatelessWidget {
  const _MapCircleButton({
    required this.icon,
    required this.onTap,
  });

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.9),
      shape: const CircleBorder(),
      elevation: 4,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, color: const Color(0xFF17314B)),
        ),
      ),
    );
  }
}

const _kDayColors = [
  Color(0xFF2196F3),
  Color(0xFFE91E63),
  Color(0xFF4CAF50),
  Color(0xFFFF9800),
  Color(0xFF9C27B0),
  Color(0xFF00BCD4),
  Color(0xFFFF5722),
];

Color _dayColor(int index) => _kDayColors[index % _kDayColors.length];

double _dayHue(int index) {
  switch (index % _kDayColors.length) {
    case 0:
      return amap.BitmapDescriptor.hueBlue;
    case 1:
      return amap.BitmapDescriptor.hueRose;
    case 2:
      return amap.BitmapDescriptor.hueGreen;
    case 3:
      return amap.BitmapDescriptor.hueOrange;
    case 4:
      return amap.BitmapDescriptor.hueViolet;
    case 5:
      return amap.BitmapDescriptor.hueCyan;
    default:
      return amap.BitmapDescriptor.hueRed;
  }
}
