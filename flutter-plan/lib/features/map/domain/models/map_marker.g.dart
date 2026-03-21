// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'map_marker.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$MapMarkerModelImpl _$$MapMarkerModelImplFromJson(Map<String, dynamic> json) =>
    _$MapMarkerModelImpl(
      id: json['id'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      imageUrl: json['imageUrl'] as String?,
      iconAsset: json['iconAsset'] as String?,
      isSelected: json['isSelected'] as bool? ?? false,
    );

Map<String, dynamic> _$$MapMarkerModelImplToJson(
        _$MapMarkerModelImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'latitude': instance.latitude,
      'longitude': instance.longitude,
      'title': instance.title,
      'description': instance.description,
      'imageUrl': instance.imageUrl,
      'iconAsset': instance.iconAsset,
      'isSelected': instance.isSelected,
    };
