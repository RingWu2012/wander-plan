import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../plan/domain/models/classic_plan.dart';
import '../../data/repositories/classic_plan_repository.dart';

// ─────────────────────────────────────────────────────────────
// State
// ─────────────────────────────────────────────────────────────

class ClassicPlanListState {
  const ClassicPlanListState({
    this.plans = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.errorMessage,
    this.currentPage = 1,
  });

  final List<ClassicPlan> plans;
  final bool isLoading; // 初始加载/刷新
  final bool isLoadingMore; // 上拉加载更多
  final bool hasMore;
  final String? errorMessage;
  final int currentPage;

  bool get isEmpty => !isLoading && plans.isEmpty && errorMessage == null;

  ClassicPlanListState copyWith({
    List<ClassicPlan>? plans,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    String? errorMessage,
    bool clearError = false,
    int? currentPage,
  }) {
    return ClassicPlanListState(
      plans: plans ?? this.plans,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      currentPage: currentPage ?? this.currentPage,
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Notifier
// ─────────────────────────────────────────────────────────────

const _kPageSize = 10;

bool _isNetworkUnavailable(Object error) {
  if (error is DioException) {
    return switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.connectionError =>
        true,
      DioExceptionType.unknown =>
        (error.message ?? '').toLowerCase().contains('xmlhttprequest'),
      _ => false,
    };
  }

  final message = error.toString().toLowerCase();
  return message.contains('socketexception') ||
      message.contains('failed host lookup') ||
      message.contains('network is unreachable') ||
      message.contains('connection refused') ||
      message.contains('xmlhttprequest');
}

String _friendlyErrorMessage(String action, Object error) {
  if (_isNetworkUnavailable(error)) {
    return '当前网络不可用，请稍后再试';
  }
  return '$action失败，请稍后再试';
}

class ClassicPlanListNotifier extends StateNotifier<ClassicPlanListState> {
  ClassicPlanListNotifier(this._repo) : super(const ClassicPlanListState()) {
    loadFirstPage();
  }

  final ClassicPlanRepository _repo;

  // ── 初始加载 ──────────────────────────────────────────────

  Future<void> loadFirstPage() async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final plans = await _repo.getPage(1, pageSize: _kPageSize);
      state = state.copyWith(
        plans: plans,
        isLoading: false,
        currentPage: 1,
        hasMore: plans.length >= _kPageSize,
        clearError: true,
      );
    } catch (e) {
      final hasPlans = state.plans.isNotEmpty;
      state = state.copyWith(
        isLoading: false,
        clearError: hasPlans,
        errorMessage: hasPlans ? null : _friendlyErrorMessage('加载', e),
      );
    }
  }

  // ── 下拉刷新 ──────────────────────────────────────────────

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final plans = await _repo.refresh(pageSize: _kPageSize);
      state = state.copyWith(
        plans: plans,
        isLoading: false,
        currentPage: 1,
        hasMore: plans.length >= _kPageSize,
        clearError: true,
      );
    } catch (e) {
      final hasPlans = state.plans.isNotEmpty;
      state = state.copyWith(
        isLoading: false,
        clearError: hasPlans,
        errorMessage: hasPlans ? null : _friendlyErrorMessage('刷新', e),
      );
    }
  }

  // ── 加载更多 ──────────────────────────────────────────────

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore) return;
    state = state.copyWith(isLoadingMore: true);
    try {
      final nextPage = state.currentPage + 1;
      final more = await _repo.getPage(nextPage, pageSize: _kPageSize);
      state = state.copyWith(
        plans: [...state.plans, ...more],
        isLoadingMore: false,
        currentPage: nextPage,
        hasMore: more.length >= _kPageSize,
        clearError: true,
      );
    } catch (e) {
      final hasPlans = state.plans.isNotEmpty;
      state = state.copyWith(
        isLoadingMore: false,
        clearError: hasPlans,
        errorMessage: hasPlans ? null : _friendlyErrorMessage('加载更多', e),
      );
    }
  }

  // ── 点赞 ──────────────────────────────────────────────────

  Future<void> likePlan(String planId) async {
    // 乐观更新 UI
    final updated = state.plans.map((p) {
      if (p.id == planId) {
        return p.copyWith(likeCount: p.likeCount + 1);
      }
      return p;
    }).toList();
    state = state.copyWith(plans: updated);
    await _repo.likePlan(planId);
  }
}

// ─────────────────────────────────────────────────────────────
// Provider
// ─────────────────────────────────────────────────────────────

final classicPlanListProvider =
    StateNotifierProvider<ClassicPlanListNotifier, ClassicPlanListState>((ref) {
  return ClassicPlanListNotifier(ref.watch(classicPlanRepositoryProvider));
});

final classicPlanDetailProvider =
    FutureProvider.family<ClassicPlan, ClassicPlan>((ref, basePlan) async {
  return ref
      .watch(classicPlanRepositoryProvider)
      .getDetail(basePlan.id, fallback: basePlan);
});
