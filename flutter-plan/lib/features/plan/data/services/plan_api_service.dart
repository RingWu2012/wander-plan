import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_plan/core/services/api_service.dart';
import 'package:flutter_plan/features/plan/domain/models/travel_plan.dart';

/// 旅行计划API服务Provider
final planApiServiceProvider = Provider<PlanApiService>((ref) {
  final dio = ref.watch(dioProvider);
  return PlanApiService(dio);
});

/// 旅行计划API服务
class PlanApiService {
  final Dio _dio;

  PlanApiService(this._dio);

  /// 创建旅行计划
  Future<ApiResponse<TravelPlan>> createPlan(String planText) async {
    try {
      final response = await _dio.post(
        '/api/plans',
        data: {'text': planText},
      );
      return ApiResponse.fromJson(
        response.data,
        (json) => TravelPlan.fromJson(json),
      );
    } catch (e) {
      rethrow;
    }
  }

  /// 添加地点到计划
  Future<ApiResponse<TravelPlan>> addLocation(
    String planId,
    String locationName,
  ) async {
    try {
      final response = await _dio.post(
        '/api/plans/$planId/locations',
        data: {'name': locationName},
      );
      return ApiResponse.fromJson(
        response.data,
        (json) => TravelPlan.fromJson(json),
      );
    } catch (e) {
      rethrow;
    }
  }

  /// 删除地点
  Future<ApiResponse<TravelPlan>> removeLocation(
    String planId,
    String locationId,
  ) async {
    try {
      final response = await _dio.delete(
        '/api/plans/$planId/locations/$locationId',
      );
      return ApiResponse.fromJson(
        response.data,
        (json) => TravelPlan.fromJson(json),
      );
    } catch (e) {
      rethrow;
    }
  }

  /// 更新旅行模式
  Future<ApiResponse<TravelPlan>> updateTravelMode(
    String planId,
    String mode,
  ) async {
    try {
      final response = await _dio.put(
        '/api/plans/$planId/mode',
        data: {'mode': mode},
      );
      return ApiResponse.fromJson(
        response.data,
        (json) => TravelPlan.fromJson(json),
      );
    } catch (e) {
      rethrow;
    }
  }

  /// 保存计划
  Future<ApiResponse<TravelPlan>> savePlan(TravelPlan plan) async {
    try {
      final response = await _dio.put(
        '/api/plans/${plan.id}',
        data: plan.toJson(),
      );
      return ApiResponse.fromJson(
        response.data,
        (json) => TravelPlan.fromJson(json),
      );
    } catch (e) {
      rethrow;
    }
  }

  /// 获取用户的旅行计划列表
  Future<PageResponse<TravelPlan>> getUserPlans({
    int page = 1,
    int pageSize = 10,
  }) async {
    try {
      final response = await _dio.get(
        '/api/user/plans',
        queryParameters: {
          'page': page,
          'pageSize': pageSize,
        },
      );
      return PageResponse.fromJson(
        response.data,
        (json) => TravelPlan.fromJson(json),
      );
    } catch (e) {
      rethrow;
    }
  }

  /// 删除计划
  Future<ApiResponse<void>> deletePlan(String planId) async {
    try {
      final response = await _dio.delete('/api/plans/$planId');
      return ApiResponse.fromJson(response.data, null);
    } catch (e) {
      rethrow;
    }
  }

  /// 分享计划
  Future<ApiResponse<String>> sharePlan(
    String planId,
    String userId,
    int validDays,
  ) async {
    try {
      final response = await _dio.post(
        '/api/plans/$planId/share',
        data: {
          'userId': userId,
          'validDays': validDays,
        },
      );
      return ApiResponse.fromJson(
        response.data,
        (json) => json as String,
      );
    } catch (e) {
      rethrow;
    }
  }

  /// 获取推荐计划
  Future<Map<String, dynamic>> getRecommendedPlans({
    required double latitude,
    required double longitude,
  }) async {
    try {
      final response = await _dio.get(
        '/api/plans/recommended',
        queryParameters: {
          'latitude': latitude,
          'longitude': longitude,
        },
      );
      return response.data as Map<String, dynamic>;
    } catch (e) {
      rethrow;
    }
  }
}
