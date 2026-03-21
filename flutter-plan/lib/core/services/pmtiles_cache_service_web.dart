import 'package:flutter_plan/core/config/map_config.dart';

/// PMTiles 服务 — Web stub（无本地缓存，直接使用远程 URL）
class PmtilesCacheService {
  PmtilesCacheService._();
  static final PmtilesCacheService instance = PmtilesCacheService._();

  static String get pmtilesHttpUrl => MapConfig.pmtilesHttpUrl;
  static String get pmtilesDirectUrl => MapConfig.pmtilesDirectUrl;

  Future<void> init() async {}

  /// Web 不支持本地文件，直接返回 pmtiles:// 远程地址
  Future<String> getSourceUrl() async => pmtilesDirectUrl;

  /// Web 端无需预拉取
  void prefetchInBackground() {}

  Future<void> clearCache() async {}

  Future<bool> hasCachedFile() async => false;
}
