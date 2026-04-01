import 'package:isar/isar.dart';

part 'user_plan.g.dart';

/// 用户旅行计划（本地 Isar Collection）
@collection
class UserPlan {
  Id id = Isar.autoIncrement;

  /// PocketBase 远端 Record ID（同步后填充）
  @Index(unique: true, replace: true)
  String? pbRecordId;

  late String title;
  late String userId;

  /// 查询关键词（用于本地检索）
  @Index()
  late String queryKeyword;

  /// 地点列表（JSON 字符串，List<{name,lat,lon,order}>）
  late String locationsJson;

  /// 对全部有效地点做规范化后计算出的 MD5，用于判重。
  @Index()
  late String placeSignatureMd5;

  /// VROOM 路线数据（JSON 字符串，VroomResponse）
  late String routesJson;

  /// 每日行程（JSON 字符串，List<{day,jobIds,steps}>）
  late String dailyItinerariesJson;

  @Index()
  late String travelMode; // relaxed / moderate / intensive

  /// 分享海报封面图本地缓存路径（上传后也存一份）
  String? coverImagePath;

  /// 计划标签（逗号分隔，用于分类）
  String? tags;

  DateTime? startDate;
  DateTime? endDate;

  DateTime? createdAt;
  DateTime? updatedAt;

  /// 是否已同步到 PocketBase
  bool isSynced = false;

  // ── 可见性 ──────────────────────────────────────────────────

  /// 可见性：private / shared / public
  /// - private：仅自己可见（默认）
  /// - shared：仅 sharedWith 列表中的用户可见
  /// - public：发布到广场，所有人可见
  @Index()
  String visibility = 'private';

  /// 被邀请查看的用户 PocketBase ID 列表（JSON 数组字符串）
  /// e.g. '["userid1","userid2"]'
  String sharedWithJson = '[]';

  /// 邀请 token（UUID），改回 private 后置 null 使旧链接失效
  /// 已在 sharedWith 的人不受影响
  String? shareToken;
}
