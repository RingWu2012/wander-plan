import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/constants/app_constants.dart';
import 'core/database/isar_service.dart';
import 'core/services/network_diagnostics_service.dart';
import 'core/services/deep_link_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/pocketbase_service.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'core/widgets/main_scaffold.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  NetworkDiagnosticsService.instance.logStartupConfig();
  NetworkDiagnosticsService.instance.probeInBackground();

  // 初始化本地数据库
  await IsarService.instance.init();

  // PocketBase 放到后台初始化，避免后端不可用时阻塞应用启动。
  unawaited(PocketBaseService.instance.init());

  // 初始化通知服务
  await NotificationService.instance.init();

  // 初始化深链服务
  await DeepLinkService.instance.init();

  // 创建顶层 ProviderContainer 以便预加载主题偏好
  final container = ProviderContainer();
  await container.read(appThemeModeProvider.notifier).loadFromPrefs();

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const MyApp(),
    ),
  );
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.listenManual(appThemeModeProvider, (_, next) {
        syncPlatformThemeMode(next);
      });
      syncPlatformThemeMode(ref.read(appThemeModeProvider));
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(flutterThemeModeProvider);
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      home: const MainScaffold(),
    );
  }
}
