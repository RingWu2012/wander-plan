/// Conditionally exports native (Isar cache) or web (network-only) repository.
export 'classic_plan_repository_native.dart'
    if (dart.library.html) 'classic_plan_repository_web.dart';
