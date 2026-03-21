import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Web stub — Isar is not supported on web.
/// All methods are no-ops.
class IsarService {
  IsarService._();
  static final IsarService instance = IsarService._();

  bool get isInitialized => false;

  Future<void> init() async {}
  Future<void> close() async {}
}

final isarServiceProvider = Provider<IsarService>((_) => IsarService.instance);
