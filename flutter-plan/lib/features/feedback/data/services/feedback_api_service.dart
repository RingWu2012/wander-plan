import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_plan/core/services/api_service.dart';

/// 反馈API服务Provider
final feedbackApiServiceProvider = Provider<FeedbackApiService>((ref) {
  final dio = ref.watch(dioProvider);
  return FeedbackApiService(dio);
});

/// 反馈API服务
class FeedbackApiService {
  final Dio _dio;

  FeedbackApiService(this._dio);

  /// 提交反馈
  Future<ApiResponse<void>> submitFeedback({
    required String type,
    required String title,
    required String content,
  }) async {
    try {
      final response = await _dio.post(
        '/api/feedback',
        data: {
          'type': type,
          'title': title,
          'content': content,
        },
      );
      return ApiResponse.fromJson(response.data, null);
    } catch (e) {
      rethrow;
    }
  }
}
