import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import '../../domain/models/map_marker.dart';
import '../../domain/models/map_state.dart';
import '../../data/services/location_service.dart';

/// 地图控制器 Provider
final mapControllerProvider =
    StateProvider<MapLibreMapController?>((ref) => null);

/// 地图状态 Provider
class MapStateNotifier extends StateNotifier<MapState> {
  MapStateNotifier(this.ref) : super(const MapState());

  final Ref ref;

  /// 设置地图已准备就绪
  void setMapReady(bool isReady) {
    state = state.copyWith(isMapReady: isReady);
  }

  /// 切换主题
  void toggleTheme() {
    state = state.copyWith(isDarkTheme: !state.isDarkTheme);
  }

  /// 切换位置跟随
  void toggleFollowLocation() {
    state = state.copyWith(isFollowingLocation: !state.isFollowingLocation);
  }

  /// 更新当前位置
  void updateCurrentLocation(double latitude, double longitude) {
    state = state.copyWith(
      currentLatitude: latitude,
      currentLongitude: longitude,
    );
  }

  /// 更新缩放级别
  void updateZoom(double zoom) {
    state = state.copyWith(currentZoom: zoom);
  }

  /// 设置错误信息
  void setError(String message) {
    state = state.copyWith(errorMessage: message);
  }

  /// 清除错误信息
  void clearError() {
    state = state.copyWith(errorMessage: '');
  }

  /// 移动到指定位置
  Future<void> moveToLocation(
    double latitude,
    double longitude, {
    double? zoom,
  }) async {
    final controller = ref.read(mapControllerProvider);
    if (controller == null) return;

    await controller.animateCamera(
      CameraUpdate.newLatLngZoom(
        LatLng(latitude, longitude),
        zoom ?? state.currentZoom,
      ),
    );
  }

  /// 移动到当前位置
  Future<void> moveToCurrentLocation() async {
    try {
      final locationService = ref.read(locationServiceProvider);
      final position = await locationService.getCurrentPosition();

      updateCurrentLocation(position.latitude, position.longitude);
      await moveToLocation(position.latitude, position.longitude, zoom: 16.0);

      setError('');
    } catch (e) {
      setError(e.toString());
    }
  }
}

final mapStateProvider = StateNotifierProvider<MapStateNotifier, MapState>(
  (ref) => MapStateNotifier(ref),
);

/// Marker列表 Provider
class MarkerListNotifier extends StateNotifier<List<MapMarkerModel>> {
  MarkerListNotifier() : super([]);

  /// 添加Marker
  void addMarker(MapMarkerModel marker) {
    state = [...state, marker];
  }

  /// 移除Marker
  void removeMarker(String id) {
    state = state.where((m) => m.id != id).toList();
  }

  /// 更新Marker
  void updateMarker(MapMarkerModel marker) {
    state = [
      for (final m in state)
        if (m.id == marker.id) marker else m,
    ];
  }

  /// 选中Marker
  void selectMarker(String id) {
    state = [
      for (final m in state)
        m.copyWith(isSelected: m.id == id),
    ];
  }

  /// 取消所有选中
  void deselectAll() {
    state = [
      for (final m in state)
        m.copyWith(isSelected: false),
    ];
  }

  /// 清空所有Marker
  void clearAll() {
    state = [];
  }
}

final markerListProvider =
    StateNotifierProvider<MarkerListNotifier, List<MapMarkerModel>>(
  (ref) => MarkerListNotifier(),
);

/// 选中的Marker Provider
final selectedMarkerProvider = Provider<MapMarkerModel?>((ref) {
  final markers = ref.watch(markerListProvider);
  try {
    return markers.firstWhere((m) => m.isSelected);
  } catch (e) {
    return null;
  }
});
