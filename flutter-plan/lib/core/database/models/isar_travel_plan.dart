import 'package:isar/isar.dart';

part 'isar_travel_plan.g.dart';

/// 后端路线缓存（本地 Isar Collection）
@collection
class IsarTravelPlan {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  late String remoteId;

  late String title;

  /// 匹配关键词（来自搜索query，用于本地命中）
  @Index()
  late String keyword;

  /// 包含的地名列表（逗号分隔，用于全文检索）
  @Index(type: IndexType.value)
  late List<String> placeNames;

  /// 完整路线 JSON
  late String planJson;

  DateTime? cachedAt;
}
