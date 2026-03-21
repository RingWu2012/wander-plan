import 'app_env.dart';

/// MapLibre地图配置
class MapConfig {
  // 阻止实例化
  MapConfig._();

  /// 明亮主题地图样式资产路径（相对 assets）
  static const String lightStyleAsset = 'assets/styles/light_style.json';

  /// 暗黑主题地图样式资产路径
  static const String darkStyleAsset = 'assets/styles/dark_style.json';

  // ── PMTiles 服务配置（修改此处即可切换地址）──────────────
  /// PMTiles 服务主机（含端口），不含协议和路径
  static const String pmtilesHost = AppEnv.pmtilesHost;

  /// PMTiles 文件路径
  static const String pmtilesTilePath = AppEnv.pmtilesTilePath;

  /// PMTiles HTTP 下载地址（供缓存管理器拉取本地副本）
  static const String pmtilesHttpUrl = 'http://$pmtilesHost$pmtilesTilePath';

  /// PMTiles 直连地址（缓存失败时 MapLibre 直接使用）
  static const String pmtilesDirectUrl =
      'pmtiles://http://$pmtilesHost$pmtilesTilePath';
  // ──────────────────────────────────────────────────────────

  /// 兼容旧引用（指向明亮样式）
  static const String styleUrl = lightStyleAsset;

  /// 默认中心点 - 北京故宫
  static const double defaultLatitude = 39.916527;
  static const double defaultLongitude = 116.397128;

  /// 默认缩放级别
  static const double defaultZoom = 14.0;

  /// 最小/最大缩放级别
  static const double minZoom = 2.0;
  static const double maxZoom = 18.0;

  /// 位置更新间隔（米）
  static const double locationDistanceFilter = 10.0;

  /// 位置更新时间间隔（秒）
  static const int locationUpdateInterval = 5;

  /// Marker默认图标尺寸
  static const double markerIconSize = 1.0;

  /// 线条默认宽度
  static const double defaultLineWidth = 4.0;

  /// 动画时长（毫秒）
  static const int animationDuration = 300;
}
