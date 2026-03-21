/// Conditionally exports native cache-manager implementation or a web stub.
export 'pmtiles_cache_service_native.dart' if (dart.library.html) 'pmtiles_cache_service_web.dart';
