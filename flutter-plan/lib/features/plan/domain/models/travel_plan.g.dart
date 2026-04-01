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
      routeType: json['routeType'] as String?,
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
      routeRevision: json['routeRevision'] as String?,
      orderedPlaceIds: (json['orderedPlaceIds'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const <String>[],
      coverImage: json['coverImage'] as String?,
      overviewGeometry: json['overviewGeometry'] as String?,
      galleryImages: (json['galleryImages'] as List<dynamic>?)
              ?.map((e) => PlanImage.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <PlanImage>[],
      locationImages: (json['locationImages'] as Map<String, dynamic>?)?.map(
            (k, e) => MapEntry(
                k,
                (e as List<dynamic>)
                    .map((e) => PlanImage.fromJson(e as Map<String, dynamic>))
                    .toList()),
          ) ??
          const <String, List<PlanImage>>{},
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
      'routeType': instance.routeType,
      'locations': instance.locations,
      'routes': instance.routes,
      'dailyItineraries': instance.dailyItineraries,
      'travelMode': instance.travelMode,
      'routeRevision': instance.routeRevision,
      'orderedPlaceIds': instance.orderedPlaceIds,
      'coverImage': instance.coverImage,
      'overviewGeometry': instance.overviewGeometry,
      'galleryImages': instance.galleryImages,
      'locationImages': instance.locationImages,
      'createdAt': instance.createdAt?.toIso8601String(),
      'updatedAt': instance.updatedAt?.toIso8601String(),
    };

_$TravelLocationImpl _$$TravelLocationImplFromJson(Map<String, dynamic> json) =>
    _$TravelLocationImpl(
      id: json['id'] as String,
      name: json['name'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      images: (json['images'] as List<dynamic>?)
              ?.map((e) => PlanImage.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <PlanImage>[],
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
      'images': instance.images,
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
      geometry: json['geometry'] as String?,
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
      'geometry': instance.geometry,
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

_$PlanImageImpl _$$PlanImageImplFromJson(Map<String, dynamic> json) =>
    _$PlanImageImpl(
      id: json['id'] as String?,
      url: json['url'] as String,
      relationType: json['relationType'] as String?,
      locationId: json['locationId'] as String?,
      title: json['title'] as String?,
      mimeType: json['mimeType'] as String?,
      width: (json['width'] as num?)?.toInt(),
      height: (json['height'] as num?)?.toInt(),
      authorName: json['authorName'] as String?,
      authorUri: json['authorUri'] as String?,
      authorPhotoUri: json['authorPhotoUri'] as String?,
    );

Map<String, dynamic> _$$PlanImageImplToJson(_$PlanImageImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'url': instance.url,
      'relationType': instance.relationType,
      'locationId': instance.locationId,
      'title': instance.title,
      'mimeType': instance.mimeType,
      'width': instance.width,
      'height': instance.height,
      'authorName': instance.authorName,
      'authorUri': instance.authorUri,
      'authorPhotoUri': instance.authorPhotoUri,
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
