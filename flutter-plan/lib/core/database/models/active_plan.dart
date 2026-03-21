import 'package:isar/isar.dart';

part 'active_plan.g.dart';

/// 已激活的旅行计划（用于本地通知调度）
///
/// 激活后每天在指定时间推送出行提醒。
/// 与 [UserPlan] 通过 [userPlanId] 关联。
@collection
class ActivePlan {
  Id id = Isar.autoIncrement;

  /// 对应的本地 UserPlan.id
  @Index(unique: true, replace: true)
  late int userPlanId;

  /// 计划标题（冗余存储，避免 join）
  late String planTitle;

  /// 激活时间
  late DateTime activatedAt;

  /// 旅行开始日期
  late DateTime startDate;

  /// 旅行结束日期
  late DateTime endDate;

  /// 每日提醒时刻（时 0-23）
  int reminderHour = 8;

  /// 每日提醒时刻（分 0-59）
  int reminderMinute = 0;

  /// 是否启用提醒
  bool notificationsEnabled = true;

  /// 当前进行到第几天（从 1 开始，用于展示今日行程）
  int currentDay = 1;

  /// PocketBase 远端 record ID（分享后填充）
  String? pbRecordId;

  /// 本地通知 ID 起始值（= userPlanId * 1000，避免冲突）
  int get notificationBaseId => userPlanId * 1000;
}
