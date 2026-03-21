import 'package:isar/isar.dart';

part 'plan_draft_cache.g.dart';

/// 路线草稿缓存（Isar Collection）
///
/// 以所选地点组合的哈希为唯一键，缓存 VROOM API 返回的规划结果。
/// 哈希由 [排序后的地点名称列表] 计算（MD5 或 SHA1 前16位均可）。
/// 避免相同地点重复请求规划 API。
@collection
class PlanDraftCache {
  Id id = Isar.autoIncrement;

  /// 排序后地点名称拼接的哈希（唯一索引）
  /// 格式示例：MD5("北京|上海|杭州") 的十六进制前 16 位
  @Index(unique: true, replace: true)
  late String placeNamesHash;

  /// 参与规划的地点名称列表（逗号分隔，便于展示）
  late String placeNames;

  /// VROOM 响应 JSON（VroomResponse 序列化）
  late String vroomResponseJson;

  /// 天数
  int days = 1;

  /// 缓存写入时间
  late DateTime cachedAt;
}
