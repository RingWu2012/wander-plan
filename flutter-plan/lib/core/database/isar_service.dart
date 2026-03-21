/// Conditionally exports native Isar implementation or a no-op web stub.
export 'isar_service_native.dart' if (dart.library.html) 'isar_service_web.dart';
