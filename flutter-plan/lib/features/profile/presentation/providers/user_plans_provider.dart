import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../home/data/repositories/plan_repository.dart';
import '../../../plan/domain/models/saved_plan_entry.dart';

/// 用户计划列表（autoDispose，每次进入页面刷新）
final userPlansProvider =
    FutureProvider.autoDispose<List<SavedPlanEntry>>((ref) {
  return ref.read(planRepositoryProvider).getAllPlans();
});
