import 'package:flutter/material.dart';

/// 应用路由管理
class AppRouter {
  static const String home = '/';
  static const String explore = '/explore';
  static const String profile = '/profile';
  static const String login = '/login';
  static const String planDetail = '/plan-detail';
  static const String settings = '/settings';
  static const String feedback = '/feedback';

  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case home:
      case explore:
      case profile:
        // 由 MainScaffold 处理
        return MaterialPageRoute(
          builder: (_) => Container(),
          settings: settings,
        );
      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(
              child: Text('未找到路由: ${settings.name}'),
            ),
          ),
        );
    }
  }
}
