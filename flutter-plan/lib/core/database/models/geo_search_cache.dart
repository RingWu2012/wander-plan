import 'package:isar/isar.dart';

part 'geo_search_cache.g.dart';

/// 地名搜索结果缓存（Isar Collection）
///
/// 以搜索关键词为唯一键，缓存返回的候选列表 JSON 及刷新时间。
/// 默认 TTL 为 7 天，超时后由 [GeoSearchService] 重新请求并覆盖。
@collection
class GeoSearchCache {
  Id id = Isar.autoIncrement;

  /// 搜索关键词（唯一索引）
  @Index(unique: true, replace: true)
  late String keyword;

  /// 候选列表 JSON（List<GeoCandidate>，序列化后存储）
  late String candidatesJson;

  /// 缓存写入时间（用于判断是否过期）
  late DateTime cachedAt;

  /// 候选项数量（快速判断是否为空结果）
  @Index()
  int candidateCount = 0;
}
