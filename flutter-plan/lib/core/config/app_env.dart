/// 集中管理后端/地图相关地址，支持 --dart-define 覆盖。
///
/// 示例：
/// flutter run \
///   --dart-define=API_BASE_URL=http://192.168.0.101:8083 \
///   --dart-define=POCKETBASE_BASE_URL=http://192.168.0.101:8090 \
///   --dart-define=GEO_BASE_URL=http://192.168.0.101:8083 \
///   --dart-define=POCKETBASE_INIT_TIMEOUT_MS=2500 \
///   --dart-define=ROUTE_API_CONNECT_TIMEOUT_MS=5000 \
///   --dart-define=ROUTE_API_RECEIVE_TIMEOUT_MS=12000 \
///   --dart-define=GEO_API_CONNECT_TIMEOUT_MS=4000 \
///   --dart-define=GEO_API_RECEIVE_TIMEOUT_MS=8000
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

  static const int pocketBaseInitTimeoutMs = int.fromEnvironment(
    'POCKETBASE_INIT_TIMEOUT_MS',
    defaultValue: 2500,
  );

  static const int routeApiConnectTimeoutMs = int.fromEnvironment(
    'ROUTE_API_CONNECT_TIMEOUT_MS',
    defaultValue: 5000,
  );

  static const int routeApiReceiveTimeoutMs = int.fromEnvironment(
    'ROUTE_API_RECEIVE_TIMEOUT_MS',
    defaultValue: 12000,
  );

  static const int geoApiConnectTimeoutMs = int.fromEnvironment(
    'GEO_API_CONNECT_TIMEOUT_MS',
    defaultValue: 4000,
  );

  static const int geoApiReceiveTimeoutMs = int.fromEnvironment(
    'GEO_API_RECEIVE_TIMEOUT_MS',
    defaultValue: 8000,
  );
}
