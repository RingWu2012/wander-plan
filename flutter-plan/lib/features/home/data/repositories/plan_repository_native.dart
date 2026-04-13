import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import '../../../../core/database/isar_service.dart';
import '../../../../core/database/models/user_plan.dart';
import '../../../../core/database/models/isar_travel_plan.dart';
import '../../../../core/database/models/geo_info.dart';
import '../../../../core/services/pocketbase_service.dart';
import '../../../../core/services/geo_search_service.dart';
import '../../../../core/services/route_planning_service.dart';
import '../../../plan/domain/models/travel_plan.dart';
import '../../../plan/domain/models/saved_plan_entry.dart';
import '../../../plan_editor/domain/models/plan_editor_models.dart';

// ─────────────────────────────────────────────────────────────
// 结果数据类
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
// Plan Repository (native — Isar + PocketBase + GeoSearch + VROOM)
// ─────────────────────────────────────────────────────────────

class PlanRepository {
  PlanRepository({
    required this.isar,
    required this.pbService,
    required this.geoSearchService,
    required this.routePlanningService,
  });

  final Isar isar;
  final PocketBaseService pbService;
  final GeoSearchService geoSearchService;
  final RoutePlanningService routePlanningService;

  // ── 地名关键词搜索（供"添加地点"页面使用）────────────────────

  Future<List<GeoCandidate>> searchPlaces(
    String keyword, {
    int limit = 12,
  }) {
    final trimmed = keyword.trim();
    if (trimmed.isEmpty) return Future.value([]);
    debugPrint('[PlanRepo] searchPlaces "$trimmed" → GeoSearch API');
    return geoSearchService.search(trimmed, limit: limit);
  }

  // ── 路线规划：把完整地点参数发给后台 /api/plan/generate ──────

  Future<RoutePlanResult> planRoute(
    List<GeoCandidate> places, {
    int days = 1,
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
    debugPrint('[PlanRepo] planRoute → generate with places=${payload.length}');
    final result = await routePlanningService.planFromPlacesResult(
      places: payload,
      days: days,
    );
    return RoutePlanResult(
      vroomResponse: result.vroomResponse,
      errorMessage: result.errorMessage,
    );
  }

  // ── 综合搜索：直接把文本发给后台，后台负责全部处理 ──────────

  Future<RouteQueryResult> query(String text) async {
    debugPrint('[PlanRepo] query "$text" → planFromText {"text": "$text"}');

    final planningResult = await routePlanningService.planFromTextResult(text);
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
      userId: 'local',
      routeType: vroom.routeType,
      locations: locations,
      routes: [],
      dailyItineraries: dailyItineraries,
      overviewGeometry: vroom.overviewGeometry,
    );

    return RouteQueryResult(plans: [plan], vroomResponse: vroom);
  }

  // ── 保存用户计划 ──────────────────────────────────────────

  Future<PlanUpsertResult> upsertPlan(
    PlanUpsertRequest request,
  ) async {
    final plan = request.plan;
    final queryKeyword = request.queryKeyword?.trim().isNotEmpty == true
        ? request.queryKeyword!.trim()
        : _defaultQueryKeyword(plan);
    final placeSignatureMd5 = _placeSignatureMd5ForPlan(plan);
    final vroomResponse = request.vroomResponse;
    final editorMeta = request.editorMeta;
    final syncToPocketBase = request.syncToPocketBase;
    final existingPlanId = request.savedPlanId;
    final planForStorage = _sanitizePlanForStorage(plan);
    final now = DateTime.now();
    final locationsJson = jsonEncode(
      planForStorage.locations
          .map(
            (l) => {
              'id': l.id,
              'name': l.name,
              'lat': l.latitude,
              'lon': l.longitude,
              'isDeleted': l.isDeleted,
              'order': l.order,
              if (l.images.isNotEmpty)
                'images': l.images.map((image) => image.toJson()).toList(),
            },
          )
          .toList(),
    );
    final routesJson = jsonEncode({
      if (vroomResponse != null) 'vroom': vroomResponse.toJson(),
      if (editorMeta != null) 'editorMeta': editorMeta.toJson(),
      if (planForStorage.routes.isNotEmpty)
        'routes': planForStorage.routes.map((route) => route.toJson()).toList(),
      if (planForStorage.galleryImages.isNotEmpty)
        'galleryImages': planForStorage.galleryImages
            .map((image) => image.toJson())
            .toList(),
      if (planForStorage.locationImages.isNotEmpty)
        'locationImages': {
          for (final entry in planForStorage.locationImages.entries)
            if (entry.value.isNotEmpty)
              entry.key: entry.value.map((image) => image.toJson()).toList(),
        },
    });
    final dailyItinerariesJson = jsonEncode(
      planForStorage.dailyItineraries.map((d) => d.toJson()).toList(),
    );

    late int savedPlanId;
    var createdNew = false;
    await isar.writeTxn(() async {
      final existing = existingPlanId == null
          ? null
          : await isar.userPlans.get(existingPlanId);
      final entity = existing ?? UserPlan();
      createdNew = existing == null;

      entity
        ..title = planForStorage.title
        ..userId = planForStorage.userId
        ..queryKeyword = queryKeyword
        ..locationsJson = locationsJson
        ..placeSignatureMd5 = placeSignatureMd5
        ..routesJson = routesJson
        ..dailyItinerariesJson = dailyItinerariesJson
        ..travelMode = planForStorage.travelMode
        ..createdAt = existing?.createdAt ?? now
        ..updatedAt = now;

      savedPlanId = await isar.userPlans.put(entity);

      await isar.isarTravelPlans.put(
        IsarTravelPlan()
          ..remoteId = savedPlanId.toString()
          ..title = planForStorage.title
          ..keyword = queryKeyword
          ..placeNames = planForStorage.locations.map((l) => l.name).toList()
          ..planJson = jsonEncode(_travelPlanToJson(planForStorage))
          ..cachedAt = DateTime.now(),
      );

      for (final loc in planForStorage.locations) {
        await isar.geoInfos.put(
          GeoInfo()
            ..placeName = loc.name
            ..normalizedName = loc.name.toLowerCase()
            ..latitude = loc.latitude
            ..longitude = loc.longitude
            ..level = 'attraction',
        );
      }
    });
    if (syncToPocketBase) {
      unawaited(syncPlan(savedPlanId));
    }
    return PlanUpsertResult(
      success: true,
      savedPlanId: savedPlanId,
      createdNew: createdNew,
      syncedToPocketBase: syncToPocketBase,
    );
  }

  String _defaultQueryKeyword(TravelPlan plan) {
    final names = plan.locations
        .where((location) => !location.isDeleted)
        .map((location) => location.name.trim())
        .where((name) => name.isNotEmpty)
        .toList(growable: false);
    if (names.isNotEmpty) return names.join(' ');
    return plan.title.trim();
  }

  String _placeSignatureMd5ForPlan(TravelPlan plan) {
    final parts = plan.locations
        .where((location) => !location.isDeleted)
        .map(
          (location) =>
              '${location.name.trim().toLowerCase()}@${location.latitude.toStringAsFixed(6)},${location.longitude.toStringAsFixed(6)}',
        )
        .toList(growable: false)
      ..sort();
    return md5.convert(utf8.encode(parts.join('|'))).toString();
  }

  Future<int?> findSavedPlanIdByPlaceSignature(String placeSignatureMd5) async {
    final normalized = placeSignatureMd5.trim();
    if (normalized.isEmpty) return null;
    final indexedMatch = await isar.userPlans
        .filter()
        .placeSignatureMd5EqualTo(normalized)
        .findFirst();
    if (indexedMatch != null) return indexedMatch.id;

    final plans = await isar.userPlans.where().findAll();
    for (final plan in plans) {
      final existingSignature = plan.placeSignatureMd5.trim();
      if (existingSignature == normalized) {
        return plan.id;
      }
      if (existingSignature.isNotEmpty) {
        continue;
      }
      final derived = _placeSignatureMd5FromLocationsJson(plan.locationsJson);
      if (derived == null) {
        continue;
      }
      if (derived == normalized) {
        await isar.writeTxn(() async {
          plan.placeSignatureMd5 = derived;
          await isar.userPlans.put(plan);
        });
        return plan.id;
      }
    }
    return null;
  }

  // ── 读取所有用户计划 ──────────────────────────────────────

  Future<List<SavedPlanEntry>> getAllPlans() async {
    final userPlans =
        await isar.userPlans.where().sortByUpdatedAtDesc().findAll();
    return userPlans.map((u) {
      List<String> names = [];
      try {
        final locs = jsonDecode(u.locationsJson) as List<dynamic>;
        names = locs.map((e) => (e as Map)['name'] as String? ?? '').toList();
      } catch (_) {}
      return SavedPlanEntry(
        id: u.id,
        title: u.title,
        queryKeyword: u.queryKeyword,
        locationNames: names,
        locationCount: names.length,
        createdAt: u.createdAt,
        updatedAt: u.updatedAt,
        locationsJson: u.locationsJson,
        routesJson: u.routesJson,
        dailyItinerariesJson: u.dailyItinerariesJson,
        coverImagePath: u.coverImagePath,
        pbRecordId: u.pbRecordId,
        visibility: u.visibility,
        shareToken: u.shareToken,
        sharedWithJson: u.sharedWithJson,
      );
    }).toList();
  }

  // ── 删除用户计划 ──────────────────────────────────────────

  Future<void> deleteUserPlan(int id) async {
    await isar.writeTxn(() => isar.userPlans.delete(id));
  }

  Future<void> saveCoverImagePath(int id, String? path) async {
    final plan = await isar.userPlans.get(id);
    if (plan == null) return;
    await isar.writeTxn(() async {
      plan.coverImagePath = path?.trim().isEmpty == true ? null : path?.trim();
      plan.updatedAt = DateTime.now();
      await isar.userPlans.put(plan);
    });
  }

  // ── UserPlan → TravelPlan（公开） ────────────────────────

  TravelPlan toTravelPlan(UserPlan u) => _userPlanToTravelPlan(u);

  // ── 同步计划到 PocketBase（按可见性策略）──────────────────

  /// 同步单条 UserPlan 到 PocketBase，回写 pbRecordId + isSynced
  Future<void> syncPlan(int isarId) async {
    final plan = await isar.userPlans.get(isarId);
    if (plan == null) return;
    final data = {
      'pb_record_id': plan.pbRecordId,
      'title': plan.title,
      'travel_mode': plan.travelMode,
      'locations_json': plan.locationsJson,
      'routes_json': plan.routesJson,
      'daily_itineraries_json': plan.dailyItinerariesJson,
      'tags': plan.tags ?? '',
      'visibility': plan.visibility,
      'shared_with_json': plan.sharedWithJson,
      'share_token': plan.shareToken,
      'start_date': plan.startDate?.toIso8601String(),
      'end_date': plan.endDate?.toIso8601String(),
    };
    final recordId = await pbService.syncPlan(data);
    if (recordId != null) {
      await isar.writeTxn(() async {
        final fresh = await isar.userPlans.get(isarId);
        if (fresh != null) {
          fresh.pbRecordId = recordId;
          fresh.isSynced = true;
          await isar.userPlans.put(fresh);
        }
      });
    }
  }

  /// 更新可见性（本地 + 立即推送 PocketBase）
  ///
  /// 改为 private 时：shareToken 清空（邀请链接失效），
  ///                  sharedWith 保留（已邀请的人仍可访问）
  Future<void> updateVisibility(int isarId, String visibility) async {
    final plan = await isar.userPlans.get(isarId);
    if (plan == null) return;

    String? newToken = plan.shareToken;
    if (visibility == 'private') {
      newToken = null; // 让邀请链接失效
    } else if (visibility == 'shared' &&
        (plan.shareToken == null || plan.shareToken!.isEmpty)) {
      newToken = PocketBaseService.generateToken(); // 首次设为 shared 时生成
    }

    // 本地先更新
    await isar.writeTxn(() async {
      plan.visibility = visibility;
      plan.shareToken = newToken;
      plan.isSynced = false;
      await isar.userPlans.put(plan);
    });

    // 立即同步到 PocketBase
    await syncPlan(isarId);
  }

  // ── 分享计划 ─────────────────────────────────────────────────

  Future<String?> sharePlan(TravelPlan plan) async {
    // 仅返回公开链接（public 模式），调用方处理邀请逻辑
    final userPlan = await isar.userPlans
        .filter()
        .idEqualTo(int.tryParse(plan.id) ?? 0)
        .findFirst();
    final recordId = userPlan?.pbRecordId;
    if (recordId == null) return null;
    return pbService.buildPublicLink(recordId);
  }

  // ── 私有辅助 ──────────────────────────────────────────────

  Future<List<TravelLocation>> _buildLocationsFromVroom(
    VroomResponse vroom,
  ) async {
    final jobSteps = vroom.routes
        .expand((r) => r.steps)
        .where((s) => s.type == VroomStepType.job)
        .toList();

    final orderedNames = _collectOrderedNames(vroom, jobSteps);
    if (orderedNames.isEmpty) {
      return const [];
    }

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

  TravelPlan _userPlanToTravelPlan(UserPlan u) {
    try {
      final locs = (jsonDecode(u.locationsJson) as List<dynamic>)
          .asMap()
          .entries
          .map((e) {
        final m = Map<String, dynamic>.from(e.value as Map);
        return TravelLocation(
          id: '${m['id'] ?? 'loc_${e.key + 1}'}',
          name: '${m['name'] ?? ''}',
          latitude: (m['lat'] as num?)?.toDouble() ??
              (m['latitude'] as num?)?.toDouble() ??
              0,
          longitude: (m['lon'] as num?)?.toDouble() ??
              (m['longitude'] as num?)?.toDouble() ??
              0,
          isDeleted: m['isDeleted'] == true,
          order: (m['order'] as num?)?.toInt(),
        );
      }).toList();
      final dailyRaw = jsonDecode(u.dailyItinerariesJson);
      final daily = dailyRaw is List
          ? dailyRaw
              .whereType<Map>()
              .map((e) => DailyItinerary.fromJson(Map<String, dynamic>.from(e)))
              .toList(growable: false)
          : const <DailyItinerary>[];
      return TravelPlan(
        id: u.id.toString(),
        title: u.title,
        userId: u.userId,
        routeType: _readStoredRouteType(u.routesJson),
        locations: locs,
        routes: [],
        dailyItineraries: daily,
        travelMode: u.travelMode,
        createdAt: u.createdAt,
        updatedAt: u.updatedAt,
      );
    } catch (_) {
      return TravelPlan(
        id: u.id.toString(),
        title: u.title,
        userId: 'local',
        locations: [],
        routes: [],
        dailyItineraries: [],
      );
    }
  }

  String? _placeSignatureMd5FromLocationsJson(String locationsJson) {
    try {
      final raw = jsonDecode(locationsJson);
      if (raw is! List) return null;
      final parts = raw
          .whereType<Map>()
          .where((item) => item['isDeleted'] != true)
          .map((item) {
            final name = '${item['name'] ?? ''}'.trim().toLowerCase();
            final lat = ((item['lat'] as num?) ?? (item['latitude'] as num?))
                ?.toDouble();
            final lon = ((item['lon'] as num?) ?? (item['longitude'] as num?))
                ?.toDouble();
            if (name.isEmpty || lat == null || lon == null) {
              return null;
            }
            return '$name@${lat.toStringAsFixed(6)},${lon.toStringAsFixed(6)}';
          })
          .whereType<String>()
          .toList(growable: false)
        ..sort();
      if (parts.isEmpty) return null;
      return md5.convert(utf8.encode(parts.join('|'))).toString();
    } catch (_) {
      return null;
    }
  }

  String? _readStoredRouteType(String routesJson) {
    try {
      final decoded = jsonDecode(routesJson);
      if (decoded is! Map) return null;
      final vroom = decoded['vroom'];
      if (vroom is Map<String, dynamic>) {
        final routeType = vroom['routeType'];
        return routeType is String && routeType.trim().isNotEmpty
            ? routeType.trim()
            : null;
      }
      if (vroom is Map) {
        final routeType = vroom['routeType'];
        return routeType is String && routeType.trim().isNotEmpty
            ? routeType.trim()
            : null;
      }
    } catch (_) {}
    return null;
  }

  static Map<String, dynamic> _travelPlanToJson(TravelPlan plan) {
    return {
      'id': plan.id,
      'title': plan.title,
      'userId': plan.userId,
      'travelMode': plan.travelMode,
      'locations': plan.locations
          .map(
            (l) => {
              'id': l.id,
              'name': l.name,
              'latitude': l.latitude,
              'longitude': l.longitude,
              if (l.images.isNotEmpty)
                'images': l.images.map((image) => image.toJson()).toList(),
              'isDeleted': l.isDeleted,
              'order': l.order,
            },
          )
          .toList(),
      'dailyItineraries': plan.dailyItineraries.map((d) => d.toJson()).toList(),
      'overviewGeometry': plan.overviewGeometry,
      'routes': plan.routes.map((r) => r.toJson()).toList(),
      'galleryImages':
          plan.galleryImages.map((image) => image.toJson()).toList(),
      'locationImages': {
        for (final entry in plan.locationImages.entries)
          entry.key: entry.value.map((image) => image.toJson()).toList(),
      },
    };
  }

  TravelPlan _sanitizePlanForStorage(TravelPlan plan) {
    final activeLocations = plan.locations
        .where((location) => !location.isDeleted)
        .toList(growable: false);
    final activeIds = activeLocations.map((location) => location.id).toSet();
    final daily = plan.dailyItineraries
        .map((itinerary) {
          final locationIds = itinerary.locationIds
              .where(activeIds.contains)
              .toList(growable: false);
          final routeIds =
              itinerary.routeIds.where((id) => id.trim().isNotEmpty).toList();
          return itinerary.copyWith(
            locationIds: locationIds,
            routeIds: routeIds,
          );
        })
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

// ─────────────────────────────────────────────────────────────
// Provider
// ─────────────────────────────────────────────────────────────

final planRepositoryProvider = Provider<PlanRepository>((ref) {
  return PlanRepository(
    isar: ref.watch(isarServiceProvider).db,
    pbService: PocketBaseService.instance,
    geoSearchService: GeoSearchService.instance,
    routePlanningService: RoutePlanningService.instance,
  );
});
