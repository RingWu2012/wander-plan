import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/geo_search_service.dart';
import '../../../../core/services/route_planning_service.dart';
import '../../../../core/services/pocketbase_service.dart';
import '../../../plan/domain/models/travel_plan.dart';
import '../../../plan/domain/models/saved_plan_entry.dart';
import '../../../plan_editor/domain/models/plan_editor_models.dart';

// ─────────────────────────────────────────────────────────────
// 结果数据类（与 native 版本相同接口）
// ─────────────────────────────────────────────────────────────

class ResolvedPlace {
  const ResolvedPlace({
    required this.name,
    required this.latitude,
    required this.longitude,
  });
  final String name;
  final double latitude;
  final double longitude;
}

class RouteQueryResult {
  const RouteQueryResult({
    required this.plans,
    this.errorMessage,
    this.vroomResponse,
  });
  final List<TravelPlan> plans;
  final String? errorMessage;
  final VroomResponse? vroomResponse;
  bool get isEmpty => plans.isEmpty;
  bool get hasError => errorMessage != null;
}

class RoutePlanResult {
  const RoutePlanResult({
    this.vroomResponse,
    this.errorMessage,
  });

  final VroomResponse? vroomResponse;
  final String? errorMessage;
  bool get isSuccess => vroomResponse != null;
}

class PlanUpsertRequest {
  const PlanUpsertRequest({
    required this.plan,
    required this.syncToPocketBase,
    this.savedPlanId,
    this.queryKeyword,
    this.vroomResponse,
    this.editorMeta,
  });

  final TravelPlan plan;
  final bool syncToPocketBase;
  final int? savedPlanId;
  final String? queryKeyword;
  final VroomResponse? vroomResponse;
  final PlanEditorMeta? editorMeta;
}

class PlanUpsertResult {
  const PlanUpsertResult({
    required this.success,
    this.savedPlanId,
    this.createdNew = false,
    this.syncedToPocketBase = false,
  });

  final bool success;
  final int? savedPlanId;
  final bool createdNew;
  final bool syncedToPocketBase;
}

// ─────────────────────────────────────────────────────────────
// Plan Repository — Web 版（无 Isar；GeoSearch + VROOM + PocketBase）
// ─────────────────────────────────────────────────────────────

class PlanRepository {
  PlanRepository({
    required this.geoSearchService,
    required this.routePlanningService,
    required this.pbService,
  });

  final GeoSearchService geoSearchService;
  final RoutePlanningService routePlanningService;
  final PocketBaseService pbService;

  // ── 地名搜索（Web：无本地缓存，直连服务） ──────────────────

  Future<List<GeoCandidate>> searchPlaces(
    String keyword, {
    int limit = 12,
  }) {
    return geoSearchService.search(keyword.trim(), limit: limit);
  }

  // ── 路线规划（完整地点参数发给后台） ─────────────────────────

  Future<RoutePlanResult> planRoute(
    List<GeoCandidate> places, {
    required int days,
  }) async {
    if (places.isEmpty) {
      return const RoutePlanResult(errorMessage: '请先添加地点');
    }
    final payload = places
        .map(
          (p) => <String, dynamic>{
            ...p.toJson(),
            'lat': p.latitude,
            'lon': p.longitude,
          },
        )
        .toList(growable: false);
    final result = await routePlanningService.planFromPlacesResult(
      places: payload,
      days: days,
    );
    return RoutePlanResult(
      vroomResponse: result.vroomResponse,
      errorMessage: result.errorMessage,
    );
  }

  // ── 综合查询：直接把文本发给后台 ─────────────────────────────

  Future<RouteQueryResult> query(String text) async {
    final trimmed = text.trim();
    final planningResult =
        await routePlanningService.planFromTextResult(trimmed);
    final vroom = planningResult.vroomResponse;
    if (vroom == null) {
      return RouteQueryResult(
        plans: const [],
        errorMessage: planningResult.errorMessage ?? '服务繁忙，请稍后再试',
      );
    }
    final locations = await _buildLocationsFromVroom(vroom);
    if (locations.isEmpty) {
      return const RouteQueryResult(
        plans: [],
        errorMessage: '后台返回路线为空，请换个描述重试',
      );
    }
    final dailyItineraries = _buildDailyItinerariesByName(
      vroom: vroom,
      locations: locations,
    );
    final plan = TravelPlan(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: locations.map((l) => l.name).join(' → '),
      userId: 'web',
      routeType: vroom.routeType,
      locations: locations,
      routes: [],
      dailyItineraries: dailyItineraries,
      overviewGeometry: vroom.overviewGeometry,
    );
    return RouteQueryResult(plans: [plan], vroomResponse: vroom);
  }

  // ── 保存（Web：同步到 PocketBase） ─────────────────────────

  Future<PlanUpsertResult> upsertPlan(
    PlanUpsertRequest request,
  ) async {
    try {
      final plan = request.plan;
      final vroomResponse = request.vroomResponse;
      final editorMeta = request.editorMeta;
      final syncToPocketBase = request.syncToPocketBase;
      final existingPlanId = request.savedPlanId;
      if (!syncToPocketBase) {
        return PlanUpsertResult(
          success: true,
          savedPlanId: existingPlanId,
          createdNew: existingPlanId == null,
        );
      }
      final planForStorage = _sanitizePlanForStorage(plan);
      final recordId = await pbService.syncPlan({
        'pb_record_id': null,
        'title': planForStorage.title,
        'travel_mode': planForStorage.travelMode,
        'locations_json': jsonEncode(
          planForStorage.locations
              .map(
                (location) => {
                  ...location.toJson(),
                  if (location.images.isNotEmpty)
                    'images':
                        location.images.map((image) => image.toJson()).toList(),
                },
              )
              .toList(),
        ),
        'routes_json': jsonEncode({
          if (vroomResponse != null) 'vroom': vroomResponse.toJson(),
          if (editorMeta != null) 'editorMeta': editorMeta.toJson(),
          if (planForStorage.routes.isNotEmpty)
            'routes':
                planForStorage.routes.map((route) => route.toJson()).toList(),
          if (planForStorage.galleryImages.isNotEmpty)
            'galleryImages': planForStorage.galleryImages
                .map((image) => image.toJson())
                .toList(),
          if (planForStorage.locationImages.isNotEmpty)
            'locationImages': {
              for (final entry in planForStorage.locationImages.entries)
                if (entry.value.isNotEmpty)
                  entry.key:
                      entry.value.map((image) => image.toJson()).toList(),
            },
        }),
        'daily_itineraries_json': jsonEncode(
          planForStorage.dailyItineraries.map((d) => d.toJson()).toList(),
        ),
        'tags': '',
        'visibility': 'private',
        'shared_with_json': '[]',
      });
      final savedPlanId =
          existingPlanId ?? DateTime.now().millisecondsSinceEpoch;
      return PlanUpsertResult(
        success: recordId != null,
        savedPlanId: recordId != null ? savedPlanId : null,
        createdNew: existingPlanId == null,
        syncedToPocketBase: recordId != null,
      );
    } catch (e) {
      debugPrint('[PlanRepository Web] saveUserPlan 失败: $e');
      return const PlanUpsertResult(success: false);
    }
  }

  Future<int?> findSavedPlanIdByPlaceSignature(String placeSignatureMd5) async {
    return null;
  }

  Future<List<SavedPlanEntry>> getAllPlans() async => [];

  Future<void> deleteUserPlan(int id) async {}

  Future<void> saveCoverImagePath(int id, String? path) async {}

  // ── 分享（Web） ──────────────────────────────────────────────

  Future<String?> sharePlan(TravelPlan plan) async {
    // Web 上无法获取 Isar ID，直接同步后返回公开链接
    final recordId = await pbService.syncPlan({
      'pb_record_id': null,
      'title': plan.title,
      'travel_mode': plan.travelMode,
      'locations_json':
          jsonEncode(plan.locations.map((l) => l.toJson()).toList()),
      'routes_json': '{}',
      'daily_itineraries_json': '[]',
      'visibility': 'public',
      'shared_with_json': '[]',
    });
    return recordId != null ? pbService.buildPublicLink(recordId) : null;
  }

  Future<List<TravelLocation>> _buildLocationsFromVroom(
    VroomResponse vroom,
  ) async {
    final jobSteps = vroom.routes
        .expand((r) => r.steps)
        .where((s) => s.type == VroomStepType.job)
        .toList();
    final orderedNames = _collectOrderedNames(vroom, jobSteps);
    if (orderedNames.isEmpty) return const [];

    final coordinateByName = <String, List<double>>{};
    for (final step in jobSteps) {
      final name = (step.description ?? '').trim();
      if (name.isEmpty) continue;
      coordinateByName.putIfAbsent(
        name,
        () => [step.location[0], step.location[1]],
      );
    }

    if (coordinateByName.length < orderedNames.length) {
      for (final route in vroom.routes) {
        for (final leg in route.legs) {
          final from = leg.from.trim();
          final to = leg.to.trim();
          if (from.isEmpty && to.isEmpty) continue;

          final points = decodeVroomPolylineGeometry(leg.geometry);
          if (points.length < 2) continue;

          final start = points.first;
          final end = points.last;

          if (from.isNotEmpty && !coordinateByName.containsKey(from)) {
            coordinateByName[from] = [start[0], start[1]];
          }
          if (to.isNotEmpty && !coordinateByName.containsKey(to)) {
            coordinateByName[to] = [end[0], end[1]];
          }
        }
      }
    }

    final unresolved = orderedNames
        .where((name) => !coordinateByName.containsKey(name))
        .toSet()
        .toList();
    if (unresolved.isNotEmpty) {
      // 串行补坐标，避免一次输入触发过多并发 /api/place/decode 请求。
      for (final name in unresolved) {
        final candidates = await geoSearchService.search(name, limit: 1);
        if (candidates.isEmpty) continue;
        final best = candidates.first;
        coordinateByName[name] = [best.longitude, best.latitude];
      }
    }

    final locations = <TravelLocation>[];
    for (final name in orderedNames) {
      final point = coordinateByName[name];
      if (point == null) continue;
      locations.add(
        TravelLocation(
          id: 'loc_${locations.length + 1}',
          name: name,
          latitude: point[1],
          longitude: point[0],
        ),
      );
    }
    return locations;
  }

  List<String> _collectOrderedNames(
    VroomResponse vroom,
    List<VroomStep> jobSteps,
  ) {
    final byApi =
        vroom.order.map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (byApi.isNotEmpty) return byApi;

    final byDaily = <String>[];
    for (final day in vroom.dailyItineraries) {
      for (final name in day.places) {
        final n = name.trim();
        if (n.isNotEmpty) byDaily.add(n);
      }
    }
    if (byDaily.isNotEmpty) return byDaily;

    return jobSteps.asMap().entries.map((e) {
      final fallback = '地点 ${e.key + 1}';
      final name = (e.value.description ?? fallback).trim();
      return name.isEmpty ? fallback : name;
    }).toList();
  }

  List<DailyItinerary> _buildDailyItinerariesByName({
    required VroomResponse vroom,
    required List<TravelLocation> locations,
  }) {
    if (vroom.dailyItineraries.isEmpty) {
      return _buildDailyItinerariesFromSteps(vroom);
    }

    final nameBuckets = <String, List<String>>{};
    for (final loc in locations) {
      (nameBuckets[loc.name] ??= []).add(loc.id);
    }
    final consumed = <String, int>{};

    final itineraries = <DailyItinerary>[];
    for (final day in vroom.dailyItineraries) {
      final ids = <String>[];
      for (final placeName in day.places) {
        final bucket = nameBuckets[placeName];
        if (bucket == null || bucket.isEmpty) continue;
        final index = consumed[placeName] ?? 0;
        if (index < bucket.length) {
          ids.add(bucket[index]);
          consumed[placeName] = index + 1;
        } else {
          ids.add(bucket.last);
        }
      }
      itineraries.add(
        DailyItinerary(
          day: day.day,
          locationIds: ids,
          routeIds: const [],
          totalDuration: (day.totalDurationHours * 60).round(),
        ),
      );
    }
    return itineraries;
  }

  List<DailyItinerary> _buildDailyItinerariesFromSteps(VroomResponse vroom) {
    return vroom.routes.map((route) {
      final jobSteps = route.steps
          .where((s) => s.type == VroomStepType.job && s.jobId != null)
          .toList();
      return DailyItinerary(
        day: route.vehicleId,
        locationIds: jobSteps.map((s) => 'loc_${s.jobId}').toList(),
        routeIds: const [],
        totalDuration: route.duration ~/ 60,
      );
    }).toList();
  }

  TravelPlan _sanitizePlanForStorage(TravelPlan plan) {
    final activeLocations = plan.locations
        .where((location) => !location.isDeleted)
        .toList(growable: false);
    final activeIds = activeLocations.map((location) => location.id).toSet();
    final daily = plan.dailyItineraries
        .map(
          (itinerary) => itinerary.copyWith(
            locationIds: itinerary.locationIds
                .where(activeIds.contains)
                .toList(growable: false),
          ),
        )
        .where((itinerary) => itinerary.locationIds.isNotEmpty)
        .toList(growable: false);
    final routes = plan.routes
        .where(
          (route) =>
              activeIds.contains(route.fromLocationId) &&
              activeIds.contains(route.toLocationId),
        )
        .toList(growable: false);
    return plan.copyWith(
      locations: activeLocations,
      routes: routes,
      dailyItineraries: daily,
    );
  }
}

final planRepositoryProvider = Provider<PlanRepository>((ref) {
  return PlanRepository(
    geoSearchService: GeoSearchService.instance,
    routePlanningService: RoutePlanningService.instance,
    pbService: PocketBaseService.instance,
  );
});
