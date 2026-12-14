import 'package:dio/dio.dart';
import 'package:flutter_plan/core/config/app_env.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_plan/features/plan/domain/models/classic_plan.dart';
import 'package:flutter_plan/core/services/api_service.dart';

// 与 RoutePlanningService 共享同一个后端地址，支持 AppEnv 覆盖
const _kBaseUrl = AppEnv.apiBaseUrl;

/// 经典计划API服务Provider
final classicPlanApiServiceProvider = Provider<ClassicPlanApiService>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: _kBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      headers: {'Content-Type': 'application/json'},
    ),
  );
  return ClassicPlanApiService(dio);
});

/// 经典计划API服务
class ClassicPlanApiService {
  final Dio _dio;

  ClassicPlanApiService(this._dio);

  /// 获取经典计划列表
  Future<PageResponse<ClassicPlan>> getClassicPlans({
    int page = 1,
    int pageSize = 10,
  }) async {
    try {
      final response = await _dio.get(
        '/api/classic-plans',
        queryParameters: {
          'page': page,
          'pageSize': pageSize,
        },
      );
      return PageResponse.fromJson(
        response.data,
        (json) => ClassicPlan.fromJson(json),
      );
    } catch (e) {
      rethrow;
    }
  }

  /// 搜索经典计划
  Future<PageResponse<ClassicPlan>> searchClassicPlans({
    required String keyword,
    int page = 1,
    int pageSize = 10,
  }) async {
    try {
      final response = await _dio.get(
        '/api/classic-plans/search',
        queryParameters: {
          'keyword': keyword,
          'page': page,
          'pageSize': pageSize,
        },
      );
      return PageResponse.fromJson(
        response.data,
        (json) => ClassicPlan.fromJson(json),
      );
    } catch (e) {
      rethrow;
    }
  }

  /// 获取经典计划详情
  Future<ApiResponse<ClassicPlan>> getClassicPlanDetail(String planId) async {
    try {
      final response = await _dio.get('/api/classic-plans/$planId');
      return ApiResponse.fromJson(
        response.data,
        (json) => ClassicPlan.fromJson(json),
      );
    } catch (e) {
      rethrow;
    }
  }

  /// 点赞经典计划
  Future<ApiResponse<void>> likePlan(String planId) async {
    try {
      final response = await _dio.post('/api/classic-plans/$planId/like');
      return ApiResponse.fromJson(response.data, null);
    } catch (e) {
      rethrow;
    }
  }
}
