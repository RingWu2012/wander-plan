import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../plan/domain/models/classic_plan.dart';
import '../../data/services/classic_plan_api_service.dart';

// ─────────────────────────────────────────────────────────────
// Classic Plan Repository — Web（每次直接请求网络，无缓存）
// ─────────────────────────────────────────────────────────────

class ClassicPlanRepository {
  ClassicPlanRepository({required this.apiService});

  final ClassicPlanApiService apiService;

  Future<List<ClassicPlan>> getPage(int page, {int pageSize = 10}) async {
    debugPrint('[ClassicPlanRepo Web] fetching page=$page');
    final result = await apiService.getClassicPlans(
      page: page,
      pageSize: pageSize,
    );
    return result.items;
  }

  Future<List<ClassicPlan>> refresh({int pageSize = 10}) {
    return getPage(1, pageSize: pageSize);
  }

  Future<List<ClassicPlan>> searchLocal(
    String keyword, {
    int limit = 10,
  }) async {
    return const [];
  }

  Future<List<ClassicPlan>> searchRemote(
    String keyword, {
    int page = 1,
    int pageSize = 10,
  }) async {
    debugPrint('[ClassicPlanRepo Web] searching keyword=$keyword page=$page');
    final result = await apiService.searchClassicPlans(
      keyword: keyword,
      page: page,
      pageSize: pageSize,
    );
    return result.items;
  }

  Future<ClassicPlan> getDetail(
    String planId, {
    ClassicPlan? fallback,
  }) async {
    try {
      final response = await apiService.getClassicPlanDetail(planId);
      final data = response.data;
      if (data != null) return data;
    } catch (e) {
      debugPrint('[ClassicPlanRepo Web] getDetail error: $e');
    }
    if (fallback != null) return fallback;
    throw Exception('加载经典计划详情失败');
  }

  Future<void> likePlan(String planId) async {
    try {
      await apiService.likePlan(planId);
    } catch (e) {
      debugPrint('[ClassicPlanRepo Web] likePlan error: $e');
    }
  }
}

// ─────────────────────────────────────────────────────────────
// Provider
// ─────────────────────────────────────────────────────────────

final classicPlanRepositoryProvider = Provider<ClassicPlanRepository>((ref) {
  return ClassicPlanRepository(
    apiService: ref.watch(classicPlanApiServiceProvider),
  );
});
