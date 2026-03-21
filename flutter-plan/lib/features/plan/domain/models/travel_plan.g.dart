// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'travel_plan.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$TravelPlanImpl _$$TravelPlanImplFromJson(Map<String, dynamic> json) =>
    _$TravelPlanImpl(
      id: json['id'] as String,
      title: json['title'] as String,
      userId: json['userId'] as String,
      locations: (json['locations'] as List<dynamic>)
          .map((e) => TravelLocation.fromJson(e as Map<String, dynamic>))
          .toList(),
      routes: (json['routes'] as List<dynamic>)
          .map((e) => TravelRoute.fromJson(e as Map<String, dynamic>))
          .toList(),
      dailyItineraries: (json['dailyItineraries'] as List<dynamic>)
          .map((e) => DailyItinerary.fromJson(e as Map<String, dynamic>))
          .toList(),
      travelMode: json['travelMode'] as String? ?? 'moderate',
      coverImage: json['coverImage'] as String?,
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.parse(json['createdAt'] as String),
      updatedAt: json['updatedAt'] == null
          ? null
          : DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$$TravelPlanImplToJson(_$TravelPlanImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'userId': instance.userId,
      'locations': instance.locations,
      'routes': instance.routes,
      'dailyItineraries': instance.dailyItineraries,
      'travelMode': instance.travelMode,
      'coverImage': instance.coverImage,
      'createdAt': instance.createdAt?.toIso8601String(),
      'updatedAt': instance.updatedAt?.toIso8601String(),
    };

_$TravelLocationImpl _$$TravelLocationImplFromJson(Map<String, dynamic> json) =>
    _$TravelLocationImpl(
      id: json['id'] as String,
      name: json['name'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      isDeleted: json['isDeleted'] as bool? ?? false,
      order: (json['order'] as num?)?.toInt(),
    );

Map<String, dynamic> _$$TravelLocationImplToJson(
        _$TravelLocationImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'latitude': instance.latitude,
      'longitude': instance.longitude,
      'isDeleted': instance.isDeleted,
      'order': instance.order,
    };

_$TravelRouteImpl _$$TravelRouteImplFromJson(Map<String, dynamic> json) =>
    _$TravelRouteImpl(
      id: json['id'] as String,
      fromLocationId: json['fromLocationId'] as String,
      toLocationId: json['toLocationId'] as String,
      distance: (json['distance'] as num).toDouble(),
      duration: (json['duration'] as num).toInt(),
      points: (json['points'] as List<dynamic>)
          .map((e) => RoutePoint.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$$TravelRouteImplToJson(_$TravelRouteImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'fromLocationId': instance.fromLocationId,
      'toLocationId': instance.toLocationId,
      'distance': instance.distance,
      'duration': instance.duration,
      'points': instance.points,
    };

_$RoutePointImpl _$$RoutePointImplFromJson(Map<String, dynamic> json) =>
    _$RoutePointImpl(
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
    );

Map<String, dynamic> _$$RoutePointImplToJson(_$RoutePointImpl instance) =>
    <String, dynamic>{
      'latitude': instance.latitude,
      'longitude': instance.longitude,
    };

_$DailyItineraryImpl _$$DailyItineraryImplFromJson(Map<String, dynamic> json) =>
    _$DailyItineraryImpl(
      day: (json['day'] as num).toInt(),
      locationIds: (json['locationIds'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
      routeIds:
          (json['routeIds'] as List<dynamic>).map((e) => e as String).toList(),
      totalDuration: (json['totalDuration'] as num).toInt(),
    );

Map<String, dynamic> _$$DailyItineraryImplToJson(
        _$DailyItineraryImpl instance) =>
    <String, dynamic>{
      'day': instance.day,
      'locationIds': instance.locationIds,
      'routeIds': instance.routeIds,
      'totalDuration': instance.totalDuration,
    };
