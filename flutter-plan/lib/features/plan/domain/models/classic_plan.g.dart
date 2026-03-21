// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'classic_plan.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ClassicPlanImpl _$$ClassicPlanImplFromJson(Map<String, dynamic> json) =>
    _$ClassicPlanImpl(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      coverImage: json['coverImage'] as String,
      viewCount: (json['viewCount'] as num).toInt(),
      likeCount: (json['likeCount'] as num).toInt(),
      plan: TravelPlan.fromJson(json['plan'] as Map<String, dynamic>),
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.parse(json['createdAt'] as String),
    );

Map<String, dynamic> _$$ClassicPlanImplToJson(_$ClassicPlanImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'description': instance.description,
      'coverImage': instance.coverImage,
      'viewCount': instance.viewCount,
      'likeCount': instance.likeCount,
      'plan': instance.plan,
      'createdAt': instance.createdAt?.toIso8601String(),
    };
