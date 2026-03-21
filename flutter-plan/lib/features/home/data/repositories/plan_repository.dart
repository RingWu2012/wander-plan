/// Conditionally exports native (Isar + PocketBase) or web (PocketBase only) repository.
export 'plan_repository_native.dart' if (dart.library.html) 'plan_repository_web.dart';
