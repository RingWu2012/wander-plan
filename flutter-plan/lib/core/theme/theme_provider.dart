import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 应用主题模式枚举
enum AppThemeMode {
  light,   // 始终明亮
  dark,    // 始终暗黑
  system,  // 跟随系统
}

extension AppThemeModeX on AppThemeMode {
  String get label => switch (this) {
        AppThemeMode.light => '明亮',
        AppThemeMode.dark => '暗黑',
        AppThemeMode.system => '跟随系统',
      };

  IconData get icon => switch (this) {
        AppThemeMode.light => Icons.wb_sunny_outlined,
        AppThemeMode.dark => Icons.nightlight_round,
        AppThemeMode.system => Icons.brightness_auto,
      };

  /// 转换为 Flutter ThemeMode
  ThemeMode get themeMode => switch (this) {
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
        AppThemeMode.system => ThemeMode.system,
      };
}

// ── SharedPreferences 持久化 key ─────────────────────────────
const _kThemePrefKey = 'app_theme_mode';

// ── Provider ─────────────────────────────────────────────────

/// 当前应用主题模式（light / dark / system），持久化到 SharedPreferences
class AppThemeModeNotifier extends StateNotifier<AppThemeMode> {
  AppThemeModeNotifier() : super(AppThemeMode.system);

  /// 从持久化存储加载
  Future<void> loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_kThemePrefKey);
    if (saved == null) return;
    state = AppThemeMode.values.firstWhere(
      (e) => e.name == saved,
      orElse: () => AppThemeMode.system,
    );
  }

  /// 切换到指定模式并持久化
  Future<void> setMode(AppThemeMode mode) async {
    state = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kThemePrefKey, mode.name);
  }

  /// 循环切换 light → dark → system → light
  Future<void> cycleMode() async {
    final values = AppThemeMode.values;
    final nextIndex = (values.indexOf(state) + 1) % values.length;
    await setMode(values[nextIndex]);
  }
}

final appThemeModeProvider =
    StateNotifierProvider<AppThemeModeNotifier, AppThemeMode>(
  (_) => AppThemeModeNotifier(),
);

/// 将 [AppThemeMode] 转换为 Flutter [ThemeMode]
final flutterThemeModeProvider = Provider<ThemeMode>((ref) {
  return ref.watch(appThemeModeProvider).themeMode;
});
