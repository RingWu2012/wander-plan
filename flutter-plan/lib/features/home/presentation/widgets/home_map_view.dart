import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:apple_maps_flutter/apple_maps_flutter.dart' as amap;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as latlng;

class HomeMapCoordinate {
  const HomeMapCoordinate({
    required this.latitude,
    required this.longitude,
  });

  final double latitude;
  final double longitude;
}

class HomeMapPlaceMarker {
  const HomeMapPlaceMarker({
    required this.index,
    required this.name,
    required this.coordinate,
  });

  final int index;
  final String name;
  final HomeMapCoordinate coordinate;
}

class _AppleDirectionMarker {
  const _AppleDirectionMarker({
    required this.id,
    required this.coordinate,
    required this.radians,
  });

  final String id;
  final HomeMapCoordinate coordinate;
  final double radians;
}

class HomeMapView extends StatefulWidget {
  const HomeMapView({
    super.key,
    required this.places,
    required this.routePoints,
    required this.isFullscreen,
    required this.usePlatformNativeMap,
    required this.onToggleFullscreen,
    required this.onRequestCurrentLocation,
    this.currentLocation,
  });

  final List<HomeMapPlaceMarker> places;
  final List<HomeMapCoordinate> routePoints;
  final HomeMapCoordinate? currentLocation;
  final bool isFullscreen;
  final bool usePlatformNativeMap;
  final VoidCallback onToggleFullscreen;
  final Future<void> Function() onRequestCurrentLocation;

  @override
  State<HomeMapView> createState() => _HomeMapViewState();
}

class _HomeMapViewState extends State<HomeMapView> {
  static const HomeMapCoordinate _defaultCenter = HomeMapCoordinate(
    latitude: 30.5728,
    longitude: 104.0668,
  );
  static const double _defaultZoom = 5.8;

  final MapController _flutterMapController = MapController();

  amap.AppleMapController? _appleMapController;
  bool _mapReady = false;
  String? _lastViewportSignature;
  String? _lastApplePolylineSignature;
  Map<String, amap.BitmapDescriptor> _appleAnnotationIcons = const {};
  String? _lastAppleAnnotationSignature;
  int _appleAnnotationRequestId = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_ensureAppleAnnotationIcons());
  }

  @override
  void didUpdateWidget(covariant HomeMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final mapImplementationChanged =
        oldWidget.usePlatformNativeMap != widget.usePlatformNativeMap;
    final oldRoute = _buildRouteSignature(oldWidget.routePoints);
    final nextRoute = _buildRouteSignature(widget.routePoints);
    final oldPlaces = _buildPlaceSignature(oldWidget.places);
    final nextPlaces = _buildPlaceSignature(widget.places);
    final routeChanged = oldRoute != nextRoute;
    final placesChanged = oldPlaces != nextPlaces;
    final fullscreenChanged = oldWidget.isFullscreen != widget.isFullscreen;
    final currentLocationChanged =
        !_sameNullablePoint(oldWidget.currentLocation, widget.currentLocation);
    if (mapImplementationChanged || routeChanged || placesChanged) {
      debugPrint(
        '[HomeMapView] didUpdateWidget platform=${defaultTargetPlatform.name} '
        'nativeMapChanged=$mapImplementationChanged '
        'routeChanged=$routeChanged placesChanged=$placesChanged '
        'oldRoutePoints=${oldWidget.routePoints.length} newRoutePoints=${widget.routePoints.length} '
        'oldPlaces=${oldWidget.places.length} newPlaces=${widget.places.length}',
      );
      if (widget.usePlatformNativeMap || oldWidget.usePlatformNativeMap) {
        // Force native AppleMap recreation instead of relying on polyline diffing.
        _appleMapController = null;
        _mapReady = false;
        _lastViewportSignature = null;
      }
    }
    if (mapImplementationChanged || placesChanged || routeChanged) {
      unawaited(_ensureAppleAnnotationIcons());
    }

    final shouldSyncViewport = mapImplementationChanged ||
        routeChanged ||
        placesChanged ||
        fullscreenChanged ||
        (currentLocationChanged &&
            widget.routePoints.isEmpty &&
            widget.places.isEmpty);
    if (shouldSyncViewport) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_syncViewport());
      });
    }
  }

  @override
  void dispose() {
    _flutterMapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final body = widget.usePlatformNativeMap
        ? _buildAppleMap()
        : _buildFlutterMap(context);

    return Stack(
      children: [
        Positioned.fill(child: body),
        Positioned.fill(
          child: IgnorePointer(child: _MapAtmosphereOverlay(isDark: isDark)),
        ),
        if (widget.usePlatformNativeMap)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                color: isDark
                    ? const Color(0xFF08131D).withValues(alpha: 0.34)
                    : Colors.transparent,
              ),
            ),
          ),
        if (!widget.usePlatformNativeMap && isDark)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xFF07131F).withValues(alpha: 0.10),
                ),
              ),
            ),
          ),
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 220),
              opacity: isDark ? 1 : 0,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.topCenter,
                    radius: 1.2,
                    colors: [Color(0x00000000), Color(0x33000000)],
                    stops: [0.58, 1],
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: MediaQuery.of(context).padding.top + 12,
          right: 12,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _MapIconButton(
                icon: widget.isFullscreen
                    ? Icons.fullscreen_exit
                    : Icons.fullscreen,
                tooltip: widget.isFullscreen ? '退出全屏' : '全屏',
                onTap: widget.onToggleFullscreen,
              ),
              const SizedBox(height: 10),
              _MapIconButton(
                icon: Icons.my_location,
                tooltip: '回到当前位置',
                onTap: _handleLocationButtonPressed,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFlutterMap(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final routePoints = _toFlutterPoints(widget.routePoints);
    final placeMarkers = widget.places;
    final current = widget.currentLocation;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0B1622) : const Color(0xFFDDEAF8),
      ),
      child: FlutterMap(
        mapController: _flutterMapController,
        options: MapOptions(
          initialCenter: _toFlutterPoint(_defaultCenter),
          initialZoom: _defaultZoom,
          interactionOptions: const InteractionOptions(
            flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
          ),
          onMapReady: () {
            _mapReady = true;
            _lastViewportSignature = null;
            unawaited(_syncViewport());
          },
        ),
        children: [
          TileLayer(
            urlTemplate: isDark
                ? 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png'
                : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            subdomains: isDark ? const ['a', 'b', 'c', 'd'] : const [],
            userAgentPackageName: 'cn.wym.wanderplan',
          ),
          if (routePoints.length >= 2)
            PolylineLayer(
              polylines: [
                Polyline(
                  points: routePoints,
                  strokeWidth: 6,
                  color: const Color(0xFF2D7CF6),
                  borderStrokeWidth: 3,
                  borderColor: isDark
                      ? const Color(0xFF0E1B29).withValues(alpha: 0.92)
                      : Colors.white.withValues(alpha: 0.9),
                ),
              ],
            ),
          if (current != null)
            MarkerLayer(
              markers: [
                Marker(
                  point: _toFlutterPoint(current),
                  width: 26,
                  height: 26,
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF2B7FFF),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isDark ? const Color(0xFF08131D) : Colors.white,
                        width: 4,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color:
                              const Color(0xFF2D7CF6).withValues(alpha: 0.32),
                          blurRadius: 12,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          if (placeMarkers.isNotEmpty)
            MarkerLayer(
              markers: [
                for (final marker in placeMarkers)
                  Marker(
                    point: _toFlutterPoint(marker.coordinate),
                    width: 120,
                    height: 96,
                    alignment: Alignment.topCenter,
                    child: _FlutterPlaceMarker(marker: marker),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildAppleMap() {
    final mapKey = _buildAppleMapRebuildKey();
    _logApplePolylineBuild();
    return amap.AppleMap(
      key: ValueKey<String>(mapKey),
      initialCameraPosition: amap.CameraPosition(
        target: _toApplePoint(_defaultCenter),
        zoom: _defaultZoom,
      ),
      onMapCreated: (controller) {
        _appleMapController = controller;
        _mapReady = true;
        _lastViewportSignature = null;
        unawaited(_syncViewport());
      },
      mapType: amap.MapType.standard,
      compassEnabled: false,
      rotateGesturesEnabled: false,
      scrollGesturesEnabled: true,
      zoomGesturesEnabled: true,
      pitchGesturesEnabled: false,
      myLocationEnabled: true,
      myLocationButtonEnabled: false,
      annotations: _buildAppleAnnotations(),
      polylines: _buildApplePolylines(),
    );
  }

  Set<amap.Annotation> _buildAppleAnnotations() {
    final directionMarkers = _buildAppleDirectionMarkers();
    return {
      for (final marker in widget.places)
        amap.Annotation(
          annotationId: amap.AnnotationId('place_${marker.index}'),
          position: _toApplePoint(marker.coordinate),
          anchor: const Offset(0.5, 1.0),
          icon: _appleAnnotationIcons['place_${marker.index}'] ??
              amap.BitmapDescriptor.markerAnnotationWithHue(
                amap.BitmapDescriptor.hueBlue,
              ),
          infoWindow: amap.InfoWindow(
            title: marker.name,
            snippet: '第 ${marker.index} 站',
          ),
        ),
      for (final marker in directionMarkers)
        amap.Annotation(
          annotationId: amap.AnnotationId(marker.id),
          position: _toApplePoint(marker.coordinate),
          anchor: const Offset(0.5, 0.5),
          icon: _appleAnnotationIcons[marker.id] ??
              amap.BitmapDescriptor.markerAnnotationWithHue(
                amap.BitmapDescriptor.hueBlue,
              ),
          infoWindow: amap.InfoWindow.noText,
          zIndex: 0,
        ),
    };
  }

  Set<amap.Polyline> _buildApplePolylines() {
    if (widget.routePoints.length < 2) return const <amap.Polyline>{};
    return {
      amap.Polyline(
        polylineId: amap.PolylineId(_buildApplePolylineId()),
        color: const Color(0xFF2D7CF6),
        width: 6,
        points: [
          for (final point in widget.routePoints) _toApplePoint(point),
        ],
      ),
    };
  }

  void _logApplePolylineBuild() {
    if (!widget.usePlatformNativeMap) return;
    final signature = _buildRouteSignature(widget.routePoints);
    if (_lastApplePolylineSignature == signature) return;
    _lastApplePolylineSignature = signature;
    final first = widget.routePoints.isEmpty ? null : widget.routePoints.first;
    final last = widget.routePoints.isEmpty ? null : widget.routePoints.last;
    debugPrint(
      '[HomeMapView] AppleMap polylines rebuild '
      'points=${widget.routePoints.length} '
      'first=${first == null ? "none" : "${first.latitude.toStringAsFixed(5)},${first.longitude.toStringAsFixed(5)}"} '
      'last=${last == null ? "none" : "${last.latitude.toStringAsFixed(5)},${last.longitude.toStringAsFixed(5)}"}',
    );
  }

  Future<void> _handleLocationButtonPressed() async {
    await widget.onRequestCurrentLocation();
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_centerOnCurrentLocation());
    });
  }

  Future<void> _ensureAppleAnnotationIcons() async {
    final directionMarkers = _buildAppleDirectionMarkers();
    final signature =
        _buildAppleAnnotationSignature(widget.places, directionMarkers);
    if (_lastAppleAnnotationSignature == signature) return;
    _lastAppleAnnotationSignature = signature;

    if (!widget.usePlatformNativeMap ||
        (widget.places.isEmpty && directionMarkers.isEmpty)) {
      if (_appleAnnotationIcons.isNotEmpty && mounted) {
        setState(() {
          _appleAnnotationIcons = const {};
        });
      }
      return;
    }

    final requestId = ++_appleAnnotationRequestId;
    final icons = <String, amap.BitmapDescriptor>{};
    for (final marker in widget.places) {
      final bytes = await _buildAppleMarkerBytes(
        marker,
        totalCount: widget.places.length,
      );
      icons['place_${marker.index}'] = amap.BitmapDescriptor.fromBytes(bytes);
    }
    for (final marker in directionMarkers) {
      final bytes = await _buildAppleDirectionArrowBytes(marker.radians);
      icons[marker.id] = amap.BitmapDescriptor.fromBytes(bytes);
    }

    if (!mounted || requestId != _appleAnnotationRequestId) return;
    setState(() {
      _appleAnnotationIcons = icons;
    });
  }

  Future<void> _centerOnCurrentLocation() async {
    final current = widget.currentLocation;
    if (current == null) return;

    if (widget.usePlatformNativeMap) {
      final controller = _appleMapController;
      if (controller == null) return;
      await controller.moveCamera(
        amap.CameraUpdate.newLatLngZoom(
          _toApplePoint(current),
          12.5,
        ),
      );
      return;
    }

    _flutterMapController.move(_toFlutterPoint(current), 12.5);
  }

  Future<void> _syncViewport() async {
    if (!_mapReady || !mounted) return;

    final signature = _buildViewportSignature();
    if (_lastViewportSignature == signature) return;
    _lastViewportSignature = signature;

    final focusPoints = <HomeMapCoordinate>[
      ...widget.routePoints,
      ...widget.places.map((marker) => marker.coordinate),
    ];

    if (widget.usePlatformNativeMap) {
      final controller = _appleMapController;
      if (controller == null) return;

      if (focusPoints.isEmpty) {
        if (widget.currentLocation != null) {
          await controller.moveCamera(
            amap.CameraUpdate.newLatLngZoom(
              _toApplePoint(widget.currentLocation!),
              11.5,
            ),
          );
        }
        return;
      }

      if (focusPoints.length == 1) {
        await controller.moveCamera(
          amap.CameraUpdate.newLatLngZoom(
            _toApplePoint(focusPoints.first),
            11.5,
          ),
        );
        return;
      }

      await controller.moveCamera(
        amap.CameraUpdate.newLatLngBounds(
          _toAppleBounds(focusPoints),
          widget.isFullscreen ? 44 : 120,
        ),
      );
      return;
    }

    if (focusPoints.isEmpty) {
      if (widget.currentLocation != null) {
        _flutterMapController.move(
          _toFlutterPoint(widget.currentLocation!),
          11.5,
        );
      }
      return;
    }

    if (focusPoints.length == 1) {
      _flutterMapController.move(_toFlutterPoint(focusPoints.first), 11.5);
      return;
    }

    _flutterMapController.fitCamera(
      CameraFit.coordinates(
        coordinates: [
          for (final point in focusPoints) _toFlutterPoint(point),
        ],
        padding: EdgeInsets.fromLTRB(
          44,
          44,
          44,
          widget.isFullscreen ? 44 : 320,
        ),
        maxZoom: 12.5,
      ),
    );
  }

  String _buildViewportSignature() {
    final routeSeed = widget.routePoints
        .map(
          (point) =>
              '${point.latitude.toStringAsFixed(5)},${point.longitude.toStringAsFixed(5)}',
        )
        .join('|');
    final markerSeed = widget.places
        .map(
          (marker) =>
              '${marker.index}:${marker.name}:${marker.coordinate.latitude.toStringAsFixed(5)},'
              '${marker.coordinate.longitude.toStringAsFixed(5)}',
        )
        .join('|');
    final currentSeed = widget.currentLocation == null
        ? 'none'
        : '${widget.currentLocation!.latitude.toStringAsFixed(5)},'
            '${widget.currentLocation!.longitude.toStringAsFixed(5)}';
    return '$routeSeed::$markerSeed::$currentSeed::${widget.isFullscreen ? 1 : 0}';
  }

  String _buildAppleAnnotationSignature(
    List<HomeMapPlaceMarker> places,
    List<_AppleDirectionMarker> directionMarkers,
  ) {
    final placeSeed =
        places.map((marker) => '${marker.index}:${marker.name}').join('|');
    final directionSeed = directionMarkers
        .map(
          (marker) =>
              '${marker.id}:${marker.coordinate.latitude.toStringAsFixed(5)},'
              '${marker.coordinate.longitude.toStringAsFixed(5)}:${marker.radians.toStringAsFixed(2)}',
        )
        .join('|');
    return '$placeSeed::$directionSeed';
  }

  String _buildRouteSignature(List<HomeMapCoordinate> points) {
    return points
        .map(
          (point) =>
              '${point.latitude.toStringAsFixed(5)},${point.longitude.toStringAsFixed(5)}',
        )
        .join('|');
  }

  String _buildPlaceSignature(List<HomeMapPlaceMarker> places) {
    return places
        .map(
          (marker) =>
              '${marker.index}:${marker.name}:${marker.coordinate.latitude.toStringAsFixed(5)},'
              '${marker.coordinate.longitude.toStringAsFixed(5)}',
        )
        .join('|');
  }

  String _buildAppleMapRebuildKey() {
    final route = _buildRouteSignature(widget.routePoints);
    final places = _buildPlaceSignature(widget.places);
    return 'ios_home_apple_map_'
        '${widget.routePoints.length}_'
        '${widget.places.length}_'
        '${_stableFingerprint('$route::$places')}';
  }

  String _buildApplePolylineId() {
    final route = _buildRouteSignature(widget.routePoints);
    return 'route_${widget.routePoints.length}_${_stableFingerprint(route)}';
  }

  String _stableFingerprint(String input) {
    var hash = 2166136261;
    for (final codeUnit in input.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * 16777619) & 0x7fffffff;
    }
    return hash.toRadixString(16);
  }

  amap.LatLngBounds _toAppleBounds(List<HomeMapCoordinate> points) {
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

  latlng.LatLng _toFlutterPoint(HomeMapCoordinate point) {
    return latlng.LatLng(point.latitude, point.longitude);
  }

  List<latlng.LatLng> _toFlutterPoints(List<HomeMapCoordinate> points) {
    return points.map(_toFlutterPoint).toList(growable: false);
  }

  amap.LatLng _toApplePoint(HomeMapCoordinate point) {
    return amap.LatLng(point.latitude, point.longitude);
  }

  bool _sameNullablePoint(
    HomeMapCoordinate? a,
    HomeMapCoordinate? b,
  ) {
    if (a == null || b == null) return a == b;
    return (a.latitude - b.latitude).abs() < 1e-9 &&
        (a.longitude - b.longitude).abs() < 1e-9;
  }

  List<_AppleDirectionMarker> _buildAppleDirectionMarkers() {
    final points = widget.routePoints;
    if (points.length < 3) return const [];

    final segmentLengths = <double>[];
    var totalLength = 0.0;
    for (var i = 0; i < points.length - 1; i++) {
      final start = points[i];
      final end = points[i + 1];
      final length = _segmentLength(start, end);
      segmentLengths.add(length);
      totalLength += length;
    }
    if (totalLength <= 0) return const [];

    final arrowCount = totalLength > 0.6
        ? 3
        : totalLength > 0.25
            ? 2
            : 1;
    final markers = <_AppleDirectionMarker>[];
    for (var i = 0; i < arrowCount; i++) {
      final fraction = (i + 1) / (arrowCount + 1);
      final target = totalLength * fraction;
      var consumed = 0.0;
      for (var j = 0; j < segmentLengths.length; j++) {
        final segment = segmentLengths[j];
        if (segment <= 0) {
          consumed += segment;
          continue;
        }
        if (consumed + segment < target) {
          consumed += segment;
          continue;
        }

        final start = points[j];
        final end = points[j + 1];
        final localT = ((target - consumed) / segment).clamp(0.15, 0.85);
        final coordinate = HomeMapCoordinate(
          latitude: start.latitude + (end.latitude - start.latitude) * localT,
          longitude:
              start.longitude + (end.longitude - start.longitude) * localT,
        );
        markers.add(
          _AppleDirectionMarker(
            id: 'direction_$i',
            coordinate: coordinate,
            radians: _segmentAngle(start, end),
          ),
        );
        break;
      }
    }
    return markers;
  }

  double _segmentLength(HomeMapCoordinate start, HomeMapCoordinate end) {
    final dx = end.longitude - start.longitude;
    final dy = end.latitude - start.latitude;
    return math.sqrt(dx * dx + dy * dy);
  }

  double _segmentAngle(HomeMapCoordinate start, HomeMapCoordinate end) {
    final dx = end.longitude - start.longitude;
    final dy = -(end.latitude - start.latitude);
    return math.atan2(dy, dx);
  }

  Future<Uint8List> _buildAppleMarkerBytes(
    HomeMapPlaceMarker marker, {
    required int totalCount,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final namePainter = TextPainter(
      text: TextSpan(
        text: marker.name,
        style: const TextStyle(
          color: Color(0xFF15324E),
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.1,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: 176);

    final badgeLabel = marker.index == 1
        ? '起'
        : marker.index == totalCount
            ? '终'
            : '${marker.index}';
    final badgePainter = TextPainter(
      text: TextSpan(
        text: badgeLabel,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 19,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.2,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();

    const labelHorizontalPadding = 18.0;
    const labelHeight = 42.0;
    const badgeDiameter = 40.0;
    const tailSize = 14.0;
    const gap = 6.0;
    final labelWidth =
        math.max(86.0, math.min(212.0, namePainter.width + labelHorizontalPadding * 2));
    final totalWidth = math.max(labelWidth, badgeDiameter + 10);
    const totalHeight = labelHeight + gap + badgeDiameter + tailSize;
    final labelLeft = (totalWidth - labelWidth) / 2;
    final badgeLeft = (totalWidth - badgeDiameter) / 2;
    const badgeTop = labelHeight + gap;

    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.20)
      ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 10);
    final labelFill = Paint()..color = Colors.white.withValues(alpha: 0.98);
    final labelStroke = Paint()
      ..color = const Color(0xFFD6E4F1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final badgeFill = Paint()
      ..shader = LinearGradient(
        colors: marker.index == 1
            ? const [Color(0xFF40C88A), Color(0xFF1E9D69)]
            : marker.index == totalCount
                ? const [Color(0xFFFFA357), Color(0xFFF06A3F)]
                : const [Color(0xFF63B7FF), Color(0xFF2E7CF6)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(
        Rect.fromLTWH(badgeLeft, badgeTop, badgeDiameter, badgeDiameter),
      );
    final badgeStroke = Paint()
      ..color = Colors.white.withValues(alpha: 0.96)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    final tailFill = Paint()
      ..color = marker.index == 1
          ? const Color(0xFF1E9D69)
          : marker.index == totalCount
              ? const Color(0xFFF06A3F)
              : const Color(0xFF2E7CF6);

    final labelRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(labelLeft, 0, labelWidth, labelHeight),
      const Radius.circular(21),
    );
    canvas.drawRRect(labelRect.shift(const Offset(0, 3)), shadowPaint);
    canvas.drawRRect(labelRect, labelFill);
    canvas.drawRRect(labelRect, labelStroke);
    namePainter.paint(
      canvas,
      Offset(
        (totalWidth - namePainter.width) / 2,
        (labelHeight - namePainter.height) / 2 - 1,
      ),
    );

    canvas.drawCircle(
      Offset(totalWidth / 2, badgeTop + badgeDiameter / 2 + 2),
      badgeDiameter / 2,
      shadowPaint,
    );
    canvas.drawCircle(
      Offset(totalWidth / 2, badgeTop + badgeDiameter / 2),
      badgeDiameter / 2,
      badgeFill,
    );
    canvas.drawCircle(
      Offset(totalWidth / 2, badgeTop + badgeDiameter / 2),
      badgeDiameter / 2,
      badgeStroke,
    );
    final tailPath = Path()
      ..moveTo(totalWidth / 2 - tailSize / 2, badgeTop + badgeDiameter - 2)
      ..lineTo(totalWidth / 2, totalHeight)
      ..lineTo(totalWidth / 2 + tailSize / 2, badgeTop + badgeDiameter - 2)
      ..close();
    canvas.drawPath(tailPath, tailFill);
    badgePainter.paint(
      canvas,
      Offset(
        (totalWidth - badgePainter.width) / 2,
        badgeTop + (badgeDiameter - badgePainter.height) / 2 - 1,
      ),
    );

    final image = await recorder
        .endRecording()
        .toImage(totalWidth.ceil(), totalHeight.ceil());
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }

  Future<Uint8List> _buildAppleDirectionArrowBytes(double radians) async {
    const size = 34.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    const center = Offset(size / 2, size / 2);

    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.16)
      ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 6);
    final fillPaint = Paint()..color = Colors.white.withValues(alpha: 0.92);
    final borderPaint = Paint()
      ..color = const Color(0xFFD7E4F0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final arrowPaint = Paint()
      ..color = const Color(0xFF2E7CF6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawCircle(center.translate(0, 2), 13, shadowPaint);
    canvas.drawCircle(center, 13, fillPaint);
    canvas.drawCircle(center, 13, borderPaint);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(radians);
    final arrowPath = Path()
      ..moveTo(-6, 0)
      ..lineTo(4, 0)
      ..moveTo(0, -4)
      ..lineTo(4, 0)
      ..lineTo(0, 4);
    canvas.drawPath(arrowPath, arrowPaint);
    canvas.restore();

    final image =
        await recorder.endRecording().toImage(size.ceil(), size.ceil());
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }
}

class _MapIconButton extends StatelessWidget {
  const _MapIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final buttonColor = isDark
        ? const Color(0xFF112231).withValues(alpha: 0.82)
        : Colors.white.withValues(alpha: 0.78);
    final borderColor = isDark
        ? const Color(0xFF2D465B).withValues(alpha: 0.9)
        : Colors.white.withValues(alpha: 0.76);
    final shadowColor = isDark
        ? Colors.black.withValues(alpha: 0.28)
        : const Color(0xFF49617A).withValues(alpha: 0.16);
    final iconColor =
        isDark ? const Color(0xFFF2F7FC) : const Color(0xFF16314B);
    return Tooltip(
      message: tooltip,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Material(
            color: buttonColor,
            child: InkWell(
              onTap: onTap,
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: borderColor),
                  boxShadow: [
                    BoxShadow(
                      color: shadowColor,
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Icon(icon, size: 21, color: iconColor),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FlutterPlaceMarker extends StatelessWidget {
  const _FlutterPlaceMarker({required this.marker});

  final HomeMapPlaceMarker marker;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bubbleColor = isDark
        ? const Color(0xFF162838).withValues(alpha: 0.96)
        : Colors.white.withValues(alpha: 0.96);
    final bubbleBorder = isDark
        ? const Color(0xFF304A60).withValues(alpha: 0.96)
        : Colors.white.withValues(alpha: 0.95);
    final bubbleShadow = isDark
        ? Colors.black.withValues(alpha: 0.26)
        : const Color(0xFF4A657F).withValues(alpha: 0.14);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          constraints: const BoxConstraints(maxWidth: 114),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: bubbleBorder),
            boxShadow: [
              BoxShadow(
                color: bubbleShadow,
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Text(
            marker.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          width: 42,
          height: 46,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              Positioned(
                bottom: 1,
                child: Transform.rotate(
                  angle: math.pi / 4,
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2E7CF6),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: isDark ? const Color(0xFF0A1420) : Colors.white,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF66B8FF), Color(0xFF2E7CF6)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDark ? const Color(0xFF08131D) : Colors.white,
                    width: 3,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF2E7CF6).withValues(alpha: 0.28),
                      blurRadius: 14,
                      offset: const Offset(0, 7),
                    ),
                  ],
                ),
                child: Text(
                  '${marker.index}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MapAtmosphereOverlay extends StatelessWidget {
  const _MapAtmosphereOverlay({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final topGlow = isDark
        ? const Color(0xFF08121D).withValues(alpha: 0.18)
        : Colors.white.withValues(alpha: 0.18);
    final midGlow = isDark
        ? const Color(0xFF0A1724).withValues(alpha: 0.08)
        : Colors.white.withValues(alpha: 0.08);
    final bottomGlow = isDark
        ? const Color(0xFF08131D).withValues(alpha: 0.54)
        : Colors.white.withValues(alpha: 0.32);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            topGlow,
            Colors.transparent,
            midGlow,
            bottomGlow,
          ],
          stops: const [0, 0.24, 0.62, 1],
        ),
      ),
    );
  }
}
