import 'package:freezed_annotation/freezed_annotation.dart';

part 'travel_plan.freezed.dart';
part 'travel_plan.g.dart';

/// 旅行计划
@freezed
class TravelPlan with _$TravelPlan {
  const factory TravelPlan({
    required String id,
    required String title,
    required String userId,
    String? routeType,
    required List<TravelLocation> locations,
    required List<TravelRoute> routes,
    required List<DailyItinerary> dailyItineraries,
    @Default('moderate') String travelMode, // relaxed, moderate, intensive
    String? routeRevision,
    @Default(<String>[]) List<String> orderedPlaceIds,
    String? coverImage,
    String? overviewGeometry,
    @Default(<PlanImage>[]) List<PlanImage> galleryImages,
    @Default(<String, List<PlanImage>>{})
    Map<String, List<PlanImage>> locationImages,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _TravelPlan;

  factory TravelPlan.fromJson(Map<String, dynamic> json) =>
      _$TravelPlanFromJson(json);
}

/// 旅行地点
@freezed
class TravelLocation with _$TravelLocation {
  const factory TravelLocation({
    required String id,
    required String name,
    required double latitude,
    required double longitude,
    @Default(<PlanImage>[]) List<PlanImage> images,
    @Default(false) bool isDeleted,
    int? order,
  }) = _TravelLocation;

  factory TravelLocation.fromJson(Map<String, dynamic> json) =>
      _$TravelLocationFromJson(json);
}

/// 旅行路线
@freezed
class TravelRoute with _$TravelRoute {
  const factory TravelRoute({
    required String id,
    required String fromLocationId,
    required String toLocationId,
    required double distance, // 距离（公里）
    required int duration, // 时长（分钟）
    String? geometry,
    required List<RoutePoint> points,
  }) = _TravelRoute;

  factory TravelRoute.fromJson(Map<String, dynamic> json) =>
      _$TravelRouteFromJson(json);
}

/// 路线点
@freezed
class RoutePoint with _$RoutePoint {
  const factory RoutePoint({
    required double latitude,
    required double longitude,
  }) = _RoutePoint;

  factory RoutePoint.fromJson(Map<String, dynamic> json) =>
      _$RoutePointFromJson(json);
}

@freezed
class PlanImage with _$PlanImage {
  const factory PlanImage({
    String? id,
    required String url,
    String? relationType,
    String? locationId,
    String? title,
    String? mimeType,
    int? width,
    int? height,
    String? authorName,
    String? authorUri,
    String? authorPhotoUri,
  }) = _PlanImage;

  factory PlanImage.fromJson(Map<String, dynamic> json) =>
      _$PlanImageFromJson(json);
}

/// 每日行程
@freezed
class DailyItinerary with _$DailyItinerary {
  const factory DailyItinerary({
    required int day,
    required List<String> locationIds,
    required List<String> routeIds,
    required int totalDuration, // 总时长（分钟）
  }) = _DailyItinerary;

  factory DailyItinerary.fromJson(Map<String, dynamic> json) =>
      _$DailyItineraryFromJson(json);
}
