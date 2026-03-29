import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/map_marker.dart';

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
      for (final m in state) m.copyWith(isSelected: m.id == id),
    ];
  }

  /// 取消所有选中
  void deselectAll() {
    state = [
      for (final m in state) m.copyWith(isSelected: false),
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
  } catch (_) {
    return null;
  }
});
