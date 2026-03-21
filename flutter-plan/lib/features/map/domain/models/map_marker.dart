import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

part 'map_marker.freezed.dart';
part 'map_marker.g.dart';

/// 地图标记模型
@freezed
class MapMarkerModel with _$MapMarkerModel {
  const factory MapMarkerModel({
    required String id,
    required double latitude,
    required double longitude,
    required String title,
    @Default('') String description,
    String? imageUrl,
    String? iconAsset,
    @Default(false) bool isSelected,
  }) = _MapMarkerModel;

  factory MapMarkerModel.fromJson(Map<String, dynamic> json) =>
      _$MapMarkerModelFromJson(json);
}

extension MapMarkerModelExt on MapMarkerModel {
  /// 转换为LatLng
  LatLng get latLng => LatLng(latitude, longitude);
}
