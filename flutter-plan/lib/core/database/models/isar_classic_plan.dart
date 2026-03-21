import 'package:isar/isar.dart';

part 'isar_classic_plan.g.dart';

/// 经典旅行计划本地缓存（Isar Collection）
@collection
class IsarClassicPlan {
  Id id = Isar.autoIncrement;

  /// 后端唯一 ID
  @Index(unique: true, replace: true)
  late String remoteId;

  /// 所属分页（用于整页失效）
  @Index()
  late int pageNum;

  // ── 展示字段（冗余，避免反序列化 planJson 才能显示列表）──
  late String title;
  late String description;
  late String coverImage;
  late int viewCount;
  late int likeCount;

  /// 完整 ClassicPlan JSON（含内嵌 TravelPlan）
  late String planJson;

  DateTime? cachedAt;
}
