import 'package:flutter/foundation.dart';

/// 轻量埋点服务（当前用 debugPrint，后续可替换 Firebase/自建埋点）。
class AnalyticsService {
  AnalyticsService._();
  static final AnalyticsService instance = AnalyticsService._();

  void logEvent(String name, {Map<String, Object?> params = const {}}) {
    debugPrint('[Analytics] $name ${params.isEmpty ? '' : params}');
  }
}
