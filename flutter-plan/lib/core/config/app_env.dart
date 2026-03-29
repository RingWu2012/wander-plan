/// 集中管理后端/地图相关地址，支持 --dart-define 覆盖。
///
/// 示例：
/// flutter run \
///   --dart-define=API_BASE_URL=http://192.168.0.101:8083 \
///   --dart-define=POCKETBASE_BASE_URL=http://192.168.0.101:8090 \
///   --dart-define=GEO_BASE_URL=http://192.168.0.101:8083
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
}
