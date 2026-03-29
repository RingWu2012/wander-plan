import 'dart:async';

import 'package:apple_maps_flutter/apple_maps_flutter.dart' as amap;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart' as latlng;

import 'package:flutter_plan/core/config/map_config.dart';
import 'package:flutter_plan/features/map/data/services/location_service.dart';

import '../../domain/models/map_marker.dart';
import '../providers/map_provider.dart';
import '../widgets/marker_detail_sheet.dart';

class MapPage extends ConsumerStatefulWidget {
  const MapPage({super.key});

  @override
  ConsumerState<MapPage> createState() => _MapPageState();
}

class _MapPageState extends ConsumerState<MapPage> {
  final MapController _flutterMapController = MapController();

  amap.AppleMapController? _appleMapController;
  bool _mapReady = false;
  double _currentZoom = 7;
  String _errorMessage = '';

  @override
  void dispose() {
    _flutterMapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final markers = ref.watch(markerListProvider);
    final selectedMarker = ref.watch(selectedMarkerProvider);

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: _buildMap(markers)),
          Positioned(
            right: 16,
            bottom: 100,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _MapActionButton(
                  heroTag: 'location_center',
                  icon: Icons.my_location,
                  onTap: _moveToCurrentLocation,
                ),
                const SizedBox(height: 12),
                _MapActionButton(
                  heroTag: 'zoom_in',
                  icon: Icons.add,
                  onTap: () => _changeZoom(1),
                ),
                const SizedBox(height: 12),
                _MapActionButton(
                  heroTag: 'zoom_out',
                  icon: Icons.remove,
                  onTap: () => _changeZoom(-1),
                ),
              ],
            ),
          ),
          if (_errorMessage.isNotEmpty)
            Positioned(
              top: MediaQuery.of(context).padding.top + 16,
              left: 16,
              right: 16,
              child: Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE4E1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Color(0xFFC7483B)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage,
                          style: const TextStyle(color: Color(0xFFA3342A)),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () => setState(() => _errorMessage = ''),
                        color: const Color(0xFFC7483B),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      bottomSheet: selectedMarker != null
          ? MarkerDetailSheet(marker: selectedMarker)
          : null,
    );
  }

  Widget _buildMap(List<MapMarkerModel> markers) {
    final body = defaultTargetPlatform == TargetPlatform.iOS
        ? _buildAppleMap(markers)
        : _buildFlutterMap(markers);

    return DecoratedBox(
      decoration: const BoxDecoration(color: Color(0xFFDDEAF8)),
      child: body,
    );
  }

  Widget _buildAppleMap(List<MapMarkerModel> markers) {
    return amap.AppleMap(
      initialCameraPosition: amap.CameraPosition(
        target: const amap.LatLng(
          MapConfig.defaultLatitude,
          MapConfig.defaultLongitude,
        ),
        zoom: _currentZoom,
      ),
      onMapCreated: (controller) {
        _appleMapController = controller;
        _mapReady = true;
        if (markers.isNotEmpty) {
          unawaited(_fitMarkers(markers));
        }
      },
      onTap: (_) => ref.read(markerListProvider.notifier).deselectAll(),
      mapType: amap.MapType.standard,
      compassEnabled: false,
      rotateGesturesEnabled: false,
      pitchGesturesEnabled: false,
      myLocationEnabled: true,
      myLocationButtonEnabled: false,
      annotations: {
        for (final marker in markers)
          amap.Annotation(
            annotationId: amap.AnnotationId(marker.id),
            position: amap.LatLng(marker.latitude, marker.longitude),
            icon: amap.BitmapDescriptor.markerAnnotationWithHue(
              marker.isSelected
                  ? amap.BitmapDescriptor.hueRose
                  : amap.BitmapDescriptor.hueBlue,
            ),
            infoWindow: amap.InfoWindow(
              title: marker.title,
              snippet: marker.description.isEmpty ? null : marker.description,
            ),
            onTap: () {
              ref.read(markerListProvider.notifier).selectMarker(marker.id);
            },
          ),
      },
    );
  }

  Widget _buildFlutterMap(List<MapMarkerModel> markers) {
    return FlutterMap(
      mapController: _flutterMapController,
      options: MapOptions(
        initialCenter: const latlng.LatLng(
          MapConfig.defaultLatitude,
          MapConfig.defaultLongitude,
        ),
        initialZoom: _currentZoom,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
        onMapReady: () {
          _mapReady = true;
          if (markers.isNotEmpty) {
            unawaited(_fitMarkers(markers));
          }
        },
        onTap: (_, __) => ref.read(markerListProvider.notifier).deselectAll(),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'cn.wym.wanderplan',
        ),
        if (markers.isNotEmpty)
          MarkerLayer(
            markers: [
              for (final marker in markers)
                Marker(
                  point: latlng.LatLng(marker.latitude, marker.longitude),
                  width: 120,
                  height: 96,
                  alignment: Alignment.topCenter,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      ref
                          .read(markerListProvider.notifier)
                          .selectMarker(marker.id);
                    },
                    child: _MapPageMarker(marker: marker),
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Future<void> _moveToCurrentLocation() async {
    try {
      final position =
          await ref.read(locationServiceProvider).getCurrentPosition();
      final target = _MapPoint(position.latitude, position.longitude);
      setState(() {
        _errorMessage = '';
        _currentZoom = 14;
      });
      await _moveToPoint(target, zoom: 14);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已定位到当前位置')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
      });
    }
  }

  Future<void> _changeZoom(int delta) async {
    final nextZoom = (_currentZoom + delta).clamp(
      MapConfig.minZoom,
      MapConfig.maxZoom,
    );
    setState(() {
      _currentZoom = nextZoom;
    });

    final selected = ref.read(selectedMarkerProvider);
    final target = selected != null
        ? _MapPoint(selected.latitude, selected.longitude)
        : const _MapPoint(
            MapConfig.defaultLatitude,
            MapConfig.defaultLongitude,
          );
    await _moveToPoint(target, zoom: nextZoom);
  }

  Future<void> _fitMarkers(List<MapMarkerModel> markers) async {
    if (!_mapReady || markers.isEmpty) return;

    final points = [
      for (final marker in markers)
        _MapPoint(marker.latitude, marker.longitude),
    ];

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final controller = _appleMapController;
      if (controller == null) return;

      if (points.length == 1) {
        await controller.moveCamera(
          amap.CameraUpdate.newLatLngZoom(
            amap.LatLng(points.first.latitude, points.first.longitude),
            12,
          ),
        );
        return;
      }

      await controller.moveCamera(
        amap.CameraUpdate.newLatLngBounds(_toAppleBounds(points), 64),
      );
      return;
    }

    if (points.length == 1) {
      _flutterMapController.move(
        latlng.LatLng(points.first.latitude, points.first.longitude),
        12,
      );
      return;
    }

    _flutterMapController.fitCamera(
      CameraFit.coordinates(
        coordinates: [
          for (final point in points)
            latlng.LatLng(point.latitude, point.longitude),
        ],
        padding: const EdgeInsets.fromLTRB(48, 80, 48, 160),
        maxZoom: 13,
      ),
    );
  }

  Future<void> _moveToPoint(
    _MapPoint point, {
    required double zoom,
  }) async {
    if (!_mapReady) return;

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final controller = _appleMapController;
      if (controller == null) return;
      await controller.moveCamera(
        amap.CameraUpdate.newLatLngZoom(
          amap.LatLng(point.latitude, point.longitude),
          zoom,
        ),
      );
      return;
    }

    _flutterMapController.move(
      latlng.LatLng(point.latitude, point.longitude),
      zoom,
    );
  }

  amap.LatLngBounds _toAppleBounds(List<_MapPoint> points) {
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
}

class _MapPageMarker extends StatelessWidget {
  const _MapPageMarker({required this.marker});

  final MapMarkerModel marker;

  @override
  Widget build(BuildContext context) {
    final color =
        marker.isSelected ? const Color(0xFFE94E77) : const Color(0xFF2E7CF6);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          constraints: const BoxConstraints(maxWidth: 112),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.95),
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
            marker.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF17314B),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.3),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: const Icon(
            Icons.place_rounded,
            color: Colors.white,
            size: 16,
          ),
        ),
      ],
    );
  }
}

class _MapActionButton extends StatelessWidget {
  const _MapActionButton({
    required this.heroTag,
    required this.icon,
    required this.onTap,
  });

  final String heroTag;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      heroTag: heroTag,
      mini: true,
      onPressed: onTap,
      backgroundColor: Colors.white.withValues(alpha: 0.92),
      foregroundColor: const Color(0xFF17314B),
      child: Icon(icon),
    );
  }
}

class _MapPoint {
  const _MapPoint(this.latitude, this.longitude);

  final double latitude;
  final double longitude;
}
