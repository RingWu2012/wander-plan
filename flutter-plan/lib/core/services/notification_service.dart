import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

// ─────────────────────────────────────────────────────────────
// 常量
// ─────────────────────────────────────────────────────────────

const _kChannelId = 'wander_plan_channel';
const _kChannelName = '旅行计划通知';
const _kDailyReminderId = 1;
const _kInstantBaseId = 1000;
const _kPrefReminderHour = 'reminder_hour';
const _kPrefReminderMin = 'reminder_min';
const _kPrefReminderEnabled = 'reminder_enabled';

// ─────────────────────────────────────────────────────────────
// NotificationService
// ─────────────────────────────────────────────────────────────

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  // ── 初始化 ──────────────────────────────────────────────────

  Future<void> init() async {
    if (_initialized || kIsWeb) return;

    tz.initializeTimeZones();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    await _plugin.initialize(initSettings);
    _initialized = true;
    debugPrint('[NotificationService] 初始化成功');
  }

  // ── 权限请求 ─────────────────────────────────────────────────

  Future<bool> requestPermissions() async {
    if (kIsWeb || !_initialized) return false;
    if (Platform.isIOS || Platform.isMacOS) {
      final granted = await _plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      return granted ?? false;
    }
    if (Platform.isAndroid) {
      final granted = await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      return granted ?? false;
    }
    return false;
  }

  // ── 即时通知（计划已保存）────────────────────────────────────

  Future<void> showPlanSaved(String planTitle) async {
    if (kIsWeb || !_initialized) return;
    final id = _kInstantBaseId + DateTime.now().millisecondsSinceEpoch % 900;
    await _plugin.show(
      id,
      '旅行计划已保存 ✈️',
      '「$planTitle」已保存到我的计划',
      _notificationDetails(),
    );
  }

  // ── 精确闹钟权限（Android 12+）────────────────────────────

  /// 检查是否已获得精确闹钟权限（仅 Android，其他平台永远返回 true）。
  Future<bool> canScheduleExact() async {
    if (kIsWeb || !Platform.isAndroid) return true;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return await android?.canScheduleExactNotifications() ?? true;
  }

  /// 跳转系统「闹钟与提醒」授权页面（Android 12+）。
  Future<void> requestExactAlarmPermission() async {
    if (kIsWeb || !Platform.isAndroid) return;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestExactAlarmsPermission();
  }

  // ── 每日提醒 ─────────────────────────────────────────────────

  Future<void> scheduleDailyReminder({
    required int hour,
    required int minute,
  }) async {
    if (kIsWeb || !_initialized) return;

    await cancelDailyReminder();

    // Android 12+ 需要「精确闹钟」权限，没有则退回非精确模式
    final useExact = await canScheduleExact();
    final scheduleMode = useExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexact;
    if (!useExact) {
      debugPrint('[NotificationService] 未获得精确闹钟权限，使用非精确模式');
    }
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      _kDailyReminderId,
      '今日出行提醒 🗺️',
      '查看你的旅行计划，开启精彩一天！',
      scheduled,
      _notificationDetails(),
      androidScheduleMode: scheduleMode,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kPrefReminderHour, hour);
    await prefs.setInt(_kPrefReminderMin, minute);
    await prefs.setBool(_kPrefReminderEnabled, true);
    debugPrint('[NotificationService] 每日提醒已设置: $hour:${minute.toString().padLeft(2, '0')}');
  }

  Future<void> cancelDailyReminder() async {
    if (kIsWeb || !_initialized) return;
    await _plugin.cancel(_kDailyReminderId);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kPrefReminderEnabled, false);
    debugPrint('[NotificationService] 每日提醒已取消');
  }

  // ── 持久化偏好 ───────────────────────────────────────────────

  static Future<({bool enabled, int hour, int minute})>
      loadReminderPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    return (
      enabled: prefs.getBool(_kPrefReminderEnabled) ?? false,
      hour: prefs.getInt(_kPrefReminderHour) ?? 8,
      minute: prefs.getInt(_kPrefReminderMin) ?? 0,
    );
  }

  // ── 辅助 ─────────────────────────────────────────────────────

  NotificationDetails _notificationDetails() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        _kChannelId,
        _kChannelName,
        channelDescription: '旅行计划相关通知',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        icon: '@mipmap/ic_launcher',
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
      macOS: DarwinNotificationDetails(),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Riverpod Provider
// ─────────────────────────────────────────────────────────────

final notificationServiceProvider =
    Provider<NotificationService>((ref) => NotificationService.instance);

/// 每日提醒设置状态 – { enabled, hour, minute }
final reminderPrefsProvider =
    FutureProvider<({bool enabled, int hour, int minute})>(
  (ref) => NotificationService.loadReminderPrefs(),
);
