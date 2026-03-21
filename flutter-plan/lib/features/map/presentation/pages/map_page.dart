import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:flutter_plan/core/config/map_config.dart';
import 'package:flutter_plan/core/services/map_style_service.dart';
import 'package:flutter_plan/core/theme/theme_provider.dart';
import '../providers/map_provider.dart';
import '../widgets/map_floating_buttons.dart';
import '../widgets/marker_detail_sheet.dart';

/// 地图主页面
class MapPage extends ConsumerStatefulWidget {
  const MapPage({super.key});

  @override
  ConsumerState<MapPage> createState() => _MapPageState();
}

class _MapPageState extends ConsumerState<MapPage> {
  MapLibreMapController? _mapController;
  String? _mapStyleString;

  @override
  void initState() {
    super.initState();
    _loadMapStyle();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.listenManual(appThemeModeProvider, (prev, next) {
        if (prev != next) _refreshMapStyle();
      });
    });
  }

  bool get _isDark {
    final mode = ref.read(appThemeModeProvider);
    if (mode == AppThemeMode.dark) return true;
    if (mode == AppThemeMode.light) return false;
    return WidgetsBinding
        .instance.platformDispatcher.platformBrightness ==
        Brightness.dark;
  }

  Future<void> _refreshMapStyle() async {
    try {
      final style = await MapStyleService.instance.getStyle(isDark: _isDark);
      if (!mounted) return;
      if (_mapController != null) {
        await _mapController!.setStyle(style);
        setState(() => _mapStyleString = style);
      } else {
        setState(() => _mapStyleString = style);
      }
    } catch (e) {
      debugPrint('[MapPage] 样式刷新失败: $e');
    }
  }

  Future<void> _loadMapStyle() async {
    try {
      final style = await MapStyleService.instance.getStyle(isDark: _isDark);
      if (!mounted) return;
      setState(() => _mapStyleString = style);
    } catch (e) {
      debugPrint('[MapPage] 样式加载失败: $e');
    }
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  /// 地图创建回调
  void _onMapCreated(MapLibreMapController controller) {
    _mapController = controller;
    ref.read(mapControllerProvider.notifier).state = controller;
    ref.read(mapStateProvider.notifier).setMapReady(true);
    ref.read(mapStateProvider.notifier).updateZoom(MapConfig.defaultZoom);
    ref.read(mapStateProvider.notifier).updateCurrentLocation(
      MapConfig.defaultLatitude,
      MapConfig.defaultLongitude,
    );
  }

  /// 地图样式加载完成回调
  void _onStyleLoadedCallback() {
    _addLocationLayer();
  }

  Future<void> _addLocationLayer() async {
    try {
      await _mapController?.setSymbolIconAllowOverlap(true);
    } catch (e) {
      debugPrint('[MapPage] addLocationLayer: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final mapState = ref.watch(mapStateProvider);
    final selectedMarker = ref.watch(selectedMarkerProvider);

    // Note: MapLibre doesn't support dynamic style switching.
    // To change themes, you would need to recreate the map widget.

    if (_mapStyleString == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          // 地图视图
          MaplibreMap(
            styleString: _mapStyleString!,
            initialCameraPosition: const CameraPosition(
              target: LatLng(
                MapConfig.defaultLatitude,
                MapConfig.defaultLongitude,
              ),
              zoom: MapConfig.defaultZoom,
              bearing: 0,
              tilt: 0,
            ),
            onMapCreated: _onMapCreated,
            onStyleLoadedCallback: _onStyleLoadedCallback,
            myLocationEnabled: true,
            myLocationTrackingMode: MyLocationTrackingMode.none,
            myLocationRenderMode: MyLocationRenderMode.compass,
            minMaxZoomPreference: MinMaxZoomPreference(
              MapConfig.minZoom,
              MapConfig.maxZoom,
            ),
            rotateGesturesEnabled: false,
            scrollGesturesEnabled: true,
            tiltGesturesEnabled: false,
            zoomGesturesEnabled: true,
            compassEnabled: false,
            logoViewMargins: Point<num>(8, 8),
            attributionButtonMargins: Point<num>(8, 8),
          ),

          // 浮动按钮组
          const MapFloatingButtons(),

          // 错误提示
          if (mapState.errorMessage.isNotEmpty)
            Positioned(
              top: MediaQuery.of(context).padding.top + 16,
              left: 16,
              right: 16,
              child: Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          mapState.errorMessage,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () {
                          ref.read(mapStateProvider.notifier).clearError();
                        },
                        color: Colors.red,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),

      // 底部Marker详情Sheet
      bottomSheet: selectedMarker != null
          ? MarkerDetailSheet(marker: selectedMarker)
          : null,
    );
  }
}
