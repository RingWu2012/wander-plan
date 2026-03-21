import 'package:freezed_annotation/freezed_annotation.dart';

part 'map_state.freezed.dart';

/// 地图状态
@freezed
class MapState with _$MapState {
  const factory MapState({
    @Default(false) bool isMapReady,
    @Default(false) bool isDarkTheme,
    @Default(false) bool isFollowingLocation,
    @Default(null) double? currentLatitude,
    @Default(null) double? currentLongitude,
    @Default(14.0) double currentZoom,
    @Default('') String errorMessage,
  }) = _MapState;
}
