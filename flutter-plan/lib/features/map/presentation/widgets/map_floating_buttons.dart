import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import '../providers/map_provider.dart';

/// 地图浮动按钮组（仅用于独立地图页面 MapPage）
class MapFloatingButtons extends ConsumerWidget {
  const MapFloatingButtons({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mapState = ref.watch(mapStateProvider);

    return Positioned(
      right: 16,
      bottom: 100,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 回到当前位置
          FloatingActionButton(
            heroTag: 'location_center',
            mini: true,
            onPressed: () async {
              final notifier = ref.read(mapStateProvider.notifier);
              try {
                await notifier.moveToCurrentLocation();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('已定位到当前位置'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('定位失败: $e'),
                      backgroundColor: Colors.red,
                      duration: const Duration(seconds: 3),
                    ),
                  );
                }
              }
            },
            child: Icon(
              mapState.isFollowingLocation
                  ? Icons.my_location
                  : Icons.location_searching,
              color: mapState.isFollowingLocation ? Colors.blue : null,
            ),
          ),
          const SizedBox(height: 12),

          // 放大
          FloatingActionButton(
            heroTag: 'zoom_in',
            mini: true,
            onPressed: () async {
              final controller = ref.read(mapControllerProvider);
              final currentZoom = mapState.currentZoom;
              final lat = mapState.currentLatitude ?? 39.916527;
              final lng = mapState.currentLongitude ?? 116.397128;
              if (controller != null) {
                await controller.animateCamera(
                  CameraUpdate.newLatLngZoom(LatLng(lat, lng), currentZoom + 1),
                );
                ref.read(mapStateProvider.notifier).updateZoom(currentZoom + 1);
              }
            },
            child: const Icon(Icons.add),
          ),
          const SizedBox(height: 12),

          // 缩小
          FloatingActionButton(
            heroTag: 'zoom_out',
            mini: true,
            onPressed: () async {
              final controller = ref.read(mapControllerProvider);
              final currentZoom = mapState.currentZoom;
              final lat = mapState.currentLatitude ?? 39.916527;
              final lng = mapState.currentLongitude ?? 116.397128;
              if (controller != null) {
                await controller.animateCamera(
                  CameraUpdate.newLatLngZoom(LatLng(lat, lng), currentZoom - 1),
                );
                ref.read(mapStateProvider.notifier).updateZoom(currentZoom - 1);
              }
            },
            child: const Icon(Icons.remove),
          ),
        ],
      ),
    );
  }
}

