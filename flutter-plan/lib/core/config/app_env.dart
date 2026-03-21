/// 集中管理后端/地图相关地址，支持 --dart-define 覆盖。
///
/// 示例：
/// flutter run \
///   --dart-define=API_BASE_URL=http://192.168.0.101:8083 \
///   --dart-define=POCKETBASE_BASE_URL=http://192.168.0.101:8090 \
///   --dart-define=GEO_BASE_URL=http://192.168.0.101:8083 \
///   --dart-define=MAP_BASE_HOST=192.168.0.101 \
///   --dart-define=PMTILES_HOST=192.168.0.101:8081 \
///   --dart-define=PMTILES_TILE_PATH=/data/china.pmtiles \
///   --dart-define=MAP_LABEL_LANGUAGE=zh
class AppEnv {
  AppEnv._();

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.0.101:8083',
  );

  static const String pocketBaseUrl = String.fromEnvironment(
    'POCKETBASE_BASE_URL',
    defaultValue: 'http://192.168.0.101:8090',
  );

  static const String geoSearchBaseUrl = String.fromEnvironment(
    'GEO_BASE_URL',
    defaultValue: 'http://192.168.0.101:8083',
  );

  static const String mapBaseHost = String.fromEnvironment(
    'MAP_BASE_HOST',
    defaultValue: '192.168.0.101',
  );

  static const String pmtilesHost = String.fromEnvironment(
    'PMTILES_HOST',
    defaultValue: '192.168.0.101:8081',
  );

  static const String pmtilesTilePath = String.fromEnvironment(
    'PMTILES_TILE_PATH',
    defaultValue: '/data/china.pmtiles',
  );

  /// 底图文字语言优先级：
  /// - zh: 中文优先（默认）
  /// - en: 英文优先
  /// - local: 本地名优先（name 字段）
  static const String mapLabelLanguage = String.fromEnvironment(
    'MAP_LABEL_LANGUAGE',
    defaultValue: 'zh',
  );
}
