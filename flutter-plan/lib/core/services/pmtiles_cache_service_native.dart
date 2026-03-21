import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_plan/core/config/map_config.dart';

/// PMTiles 文件缓存管理服务（原生平台）
class PmtilesCacheService {
  PmtilesCacheService._();
  static final PmtilesCacheService instance = PmtilesCacheService._();

  static String get pmtilesHttpUrl => MapConfig.pmtilesHttpUrl;
  static String get pmtilesDirectUrl => MapConfig.pmtilesDirectUrl;

  late final CacheManager _cacheManager;
  bool _initialized = false;
  bool _isPrefetching = false;

  Future<void> init() async {
    if (_initialized) return;
    _cacheManager = CacheManager(
      Config(
        'pmtiles_cache',
        stalePeriod: const Duration(days: 7),
        maxNrOfCacheObjects: 10,
        fileService: HttpFileService(),
      ),
    );
    _initialized = true;
  }

  /// 返回地图 source URL：
  /// 1) 若本地已有缓存，优先返回 pmtiles://file://...
  /// 2) 若无缓存，立即返回 pmtiles://http://...（不阻塞首屏）
  /// 3) 同时后台异步预拉取，供下一次启动命中本地文件
  Future<String> getSourceUrl() async {
    await init();

    final cached = await _cacheManager.getFileFromCache(pmtilesHttpUrl);
    if (cached != null && await File(cached.file.path).exists()) {
      debugPrint('[PMTiles] 命中缓存: ${cached.file.path}');
      return 'pmtiles://file://${cached.file.path}';
    }

    prefetchInBackground();
    debugPrint('[PMTiles] 未命中本地缓存，使用远程 PMTiles 直连');
    return pmtilesDirectUrl;
  }

  /// 后台预拉取 PMTiles 文件，不阻塞 UI。
  void prefetchInBackground() {
    if (_isPrefetching) return;
    _isPrefetching = true;
    unawaited(_prefetch());
  }

  Future<void> _prefetch() async {
    try {
      await init();
      final cached = await _cacheManager.getFileFromCache(pmtilesHttpUrl);
      if (cached != null && await File(cached.file.path).exists()) {
        return;
      }

      debugPrint('[PMTiles] 后台预下载开始: $pmtilesHttpUrl');
      final file = await _cacheManager
          .getSingleFile(pmtilesHttpUrl)
          .timeout(const Duration(seconds: 45));
      debugPrint('[PMTiles] 后台预下载完成: ${file.path}');
    } catch (e) {
      debugPrint('[PMTiles] 后台预下载失败: $e');
    } finally {
      _isPrefetching = false;
    }
  }

  Future<void> clearCache() async {
    await init();
    await _cacheManager.removeFile(pmtilesHttpUrl);
    debugPrint('[PMTiles] 缓存已清除');
  }

  Future<bool> hasCachedFile() async {
    await init();
    final cached = await _cacheManager.getFileFromCache(pmtilesHttpUrl);
    if (cached == null) return false;
    return File(cached.file.path).existsSync();
  }
}
