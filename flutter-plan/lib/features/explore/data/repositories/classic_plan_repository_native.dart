import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import '../../../../core/database/isar_service.dart';
import '../../../../core/database/models/isar_classic_plan.dart';
import '../../../plan/domain/models/classic_plan.dart';
import '../../data/services/classic_plan_api_service.dart';

// ─────────────────────────────────────────────────────────────
// Classic Plan Repository — Native（Isar 缓存 + API）
// ─────────────────────────────────────────────────────────────

/// 缓存有效期（6 小时）
const _kCacheTtl = Duration(hours: 6);

class ClassicPlanRepository {
  ClassicPlanRepository({
    required this.isar,
    required this.apiService,
  });

  final Isar isar;
  final ClassicPlanApiService apiService;

  // ── 获取指定页（缓存优先）────────────────────────────────────

  Future<List<ClassicPlan>> getPage(int page, {int pageSize = 10}) async {
    // 1. 尝试读取有效缓存
    final cached = await _readCache(page);
    if (cached != null) {
      debugPrint('[ClassicPlanRepo] cache hit page=$page');
      return cached;
    }

    // 2. 网络请求
    try {
      debugPrint('[ClassicPlanRepo] fetching page=$page from API');
      final result = await apiService.getClassicPlans(
        page: page,
        pageSize: pageSize,
      );

      // 3. 写入缓存
      await _writeCache(page, result.items);
      return result.items;
    } catch (error) {
      final staleCache = await _readCache(page, allowStale: true);
      if (staleCache != null) {
        debugPrint(
          '[ClassicPlanRepo] network failed, fallback to stale cache page=$page error=$error',
        );
        return staleCache;
      }
      rethrow;
    }
  }

  // ── 强制刷新（清掉所有缓存后重新拉取第1页）──────────────────

  Future<List<ClassicPlan>> refresh({int pageSize = 10}) async {
    try {
      final result = await apiService.getClassicPlans(
        page: 1,
        pageSize: pageSize,
      );
      await _writeCache(1, result.items);
      return result.items;
    } catch (error) {
      final staleCache = await _readCache(1, allowStale: true);
      if (staleCache != null) {
        debugPrint(
          '[ClassicPlanRepo] refresh failed, keeping cached page=1 error=$error',
        );
        return staleCache;
      }
      rethrow;
    }
  }

  Future<List<ClassicPlan>> searchLocal(
    String keyword, {
    int limit = 10,
  }) async {
    final trimmed = keyword.trim();
    if (trimmed.isEmpty) return const [];

    final entries = await isar.isarClassicPlans.where().findAll();
    final normalized = trimmed.toLowerCase();
    final matches = <ClassicPlan>[];

    for (final entry in entries) {
      try {
        final plan = ClassicPlan.fromJson(
          jsonDecode(entry.planJson) as Map<String, dynamic>,
        );
        if (_matchesKeyword(plan, normalized)) {
          matches.add(plan);
        }
      } catch (e) {
        debugPrint('[ClassicPlanRepo] searchLocal parse error: $e');
      }
    }

    matches.sort((a, b) {
      final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bTime.compareTo(aTime);
    });
    if (matches.length <= limit) return matches;
    return matches.take(limit).toList();
  }

  Future<List<ClassicPlan>> searchRemote(
    String keyword, {
    int page = 1,
    int pageSize = 10,
  }) async {
    final result = await apiService.searchClassicPlans(
      keyword: keyword,
      page: page,
      pageSize: pageSize,
    );
    for (final plan in result.items) {
      await _upsertDetailCache(plan);
    }
    return result.items;
  }

  // ── 获取详情（网络优先，失败回退缓存/传入值）──────────────────

  Future<ClassicPlan> getDetail(
    String planId, {
    ClassicPlan? fallback,
  }) async {
    try {
      final response = await apiService.getClassicPlanDetail(planId);
      final data = response.data;
      if (data != null) {
        await _upsertDetailCache(data);
        return data;
      }
    } catch (e) {
      debugPrint('[ClassicPlanRepo] getDetail error: $e');
    }

    final cached = await _readCachedById(planId);
    if (cached != null) return cached;
    if (fallback != null) return fallback;
    throw Exception('加载经典计划详情失败');
  }

  // ── 点赞（乐观更新本地 likeCount）────────────────────────────

  Future<void> likePlan(String planId) async {
    try {
      await apiService.likePlan(planId);
      // 本地乐观更新
      await isar.writeTxn(() async {
        final entry = await isar.isarClassicPlans
            .where()
            .remoteIdEqualTo(planId)
            .findFirst();
        if (entry != null) {
          entry.likeCount += 1;
          await isar.isarClassicPlans.put(entry);
        }
      });
    } catch (e) {
      debugPrint('[ClassicPlanRepo] likePlan error: $e');
    }
  }

  Future<ClassicPlan?> _readCachedById(String planId) async {
    final entry =
        await isar.isarClassicPlans.where().remoteIdEqualTo(planId).findFirst();
    if (entry == null || entry.planJson.isEmpty) return null;
    try {
      return ClassicPlan.fromJson(
        jsonDecode(entry.planJson) as Map<String, dynamic>,
      );
    } catch (e) {
      debugPrint('[ClassicPlanRepo] detail cache parse error: $e');
      return null;
    }
  }

  Future<void> _upsertDetailCache(ClassicPlan plan) async {
    await isar.writeTxn(() async {
      final existing = await isar.isarClassicPlans
          .where()
          .remoteIdEqualTo(plan.id)
          .findAll();
      if (existing.isEmpty) {
        await isar.isarClassicPlans.put(IsarClassicPlan()
          ..remoteId = plan.id
          ..pageNum = 0
          ..title = plan.title
          ..description = plan.description
          ..coverImage = plan.coverImage
          ..viewCount = plan.viewCount
          ..likeCount = plan.likeCount
          ..planJson = jsonEncode(plan.toJson())
          ..cachedAt = DateTime.now());
        return;
      }
      for (final item in existing) {
        item.title = plan.title;
        item.description = plan.description;
        item.coverImage = plan.coverImage;
        item.viewCount = plan.viewCount;
        item.likeCount = plan.likeCount;
        item.planJson = jsonEncode(plan.toJson());
        item.cachedAt = DateTime.now();
        await isar.isarClassicPlans.put(item);
      }
    });
  }

  // ── 私有：读缓存 ──────────────────────────────────────────────

  Future<List<ClassicPlan>?> _readCache(int page,
      {bool allowStale = false}) async {
    final entries =
        await isar.isarClassicPlans.where().pageNumEqualTo(page).findAll();
    if (entries.isEmpty) return null;

    final now = DateTime.now();
    final allFresh = entries.every(
        (e) => e.cachedAt != null && now.difference(e.cachedAt!) < _kCacheTtl);
    if (!allowStale && !allFresh) return null;

    try {
      return entries
          .map((e) => ClassicPlan.fromJson(
              jsonDecode(e.planJson) as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('[ClassicPlanRepo] cache parse error: $e');
      return null;
    }
  }

  // ── 私有：写缓存 ──────────────────────────────────────────────

  Future<void> _writeCache(int page, List<ClassicPlan> plans) async {
    final now = DateTime.now();
    await isar.writeTxn(() async {
      // 先删旧缓存（避免重复）
      final old =
          await isar.isarClassicPlans.where().pageNumEqualTo(page).findAll();
      await isar.isarClassicPlans.deleteAll(old.map((e) => e.id).toList());

      // 写新缓存
      for (final plan in plans) {
        await isar.isarClassicPlans.put(IsarClassicPlan()
          ..remoteId = plan.id
          ..pageNum = page
          ..title = plan.title
          ..description = plan.description
          ..coverImage = plan.coverImage
          ..viewCount = plan.viewCount
          ..likeCount = plan.likeCount
          ..planJson = jsonEncode(plan.toJson())
          ..cachedAt = now);
      }
    });
  }

  bool _matchesKeyword(ClassicPlan plan, String keyword) {
    bool contains(String? text) => (text ?? '').toLowerCase().contains(keyword);

    if (contains(plan.title) || contains(plan.description)) {
      return true;
    }

    return plan.plan.locations.any((location) => contains(location.name));
  }
}

// ─────────────────────────────────────────────────────────────
// Provider
// ─────────────────────────────────────────────────────────────

final classicPlanRepositoryProvider = Provider<ClassicPlanRepository>((ref) {
  return ClassicPlanRepository(
    isar: ref.watch(isarServiceProvider).db,
    apiService: ref.watch(classicPlanApiServiceProvider),
  );
});
