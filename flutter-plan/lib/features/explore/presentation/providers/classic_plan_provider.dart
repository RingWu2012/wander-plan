import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../plan/domain/models/classic_plan.dart';
import '../../data/repositories/classic_plan_repository.dart';

// ─────────────────────────────────────────────────────────────
// State
// ─────────────────────────────────────────────────────────────

class ClassicPlanListState {
  const ClassicPlanListState({
    this.browsePlans = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.errorMessage,
    this.currentPage = 1,
    this.searchQuery = '',
    this.searchPlans = const [],
    this.isSearching = false,
    this.isSearchingMore = false,
    this.searchHasMore = false,
    this.searchErrorMessage,
    this.currentSearchPage = 0,
  });

  final List<ClassicPlan> browsePlans;
  final bool isLoading; // 初始加载/刷新
  final bool isLoadingMore; // 上拉加载更多
  final bool hasMore;
  final String? errorMessage;
  final int currentPage;
  final String searchQuery;
  final List<ClassicPlan> searchPlans;
  final bool isSearching;
  final bool isSearchingMore;
  final bool searchHasMore;
  final String? searchErrorMessage;
  final int currentSearchPage;

  bool get isSearchMode => searchQuery.trim().isNotEmpty;
  List<ClassicPlan> get plans => isSearchMode ? searchPlans : browsePlans;
  bool get displayIsLoading =>
      isSearchMode ? isSearching && plans.isEmpty : isLoading;
  bool get displayIsLoadingMore =>
      isSearchMode ? isSearchingMore : isLoadingMore;
  bool get displayHasMore => isSearchMode ? searchHasMore : hasMore;
  String? get activeErrorMessage =>
      isSearchMode ? searchErrorMessage : errorMessage;
  bool get isEmpty =>
      !displayIsLoading && plans.isEmpty && activeErrorMessage == null;

  ClassicPlanListState copyWith({
    List<ClassicPlan>? browsePlans,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    String? errorMessage,
    bool clearError = false,
    int? currentPage,
    String? searchQuery,
    List<ClassicPlan>? searchPlans,
    bool? isSearching,
    bool? isSearchingMore,
    bool? searchHasMore,
    String? searchErrorMessage,
    bool clearSearchError = false,
    int? currentSearchPage,
  }) {
    return ClassicPlanListState(
      browsePlans: browsePlans ?? this.browsePlans,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      currentPage: currentPage ?? this.currentPage,
      searchQuery: searchQuery ?? this.searchQuery,
      searchPlans: searchPlans ?? this.searchPlans,
      isSearching: isSearching ?? this.isSearching,
      isSearchingMore: isSearchingMore ?? this.isSearchingMore,
      searchHasMore: searchHasMore ?? this.searchHasMore,
      searchErrorMessage: clearSearchError
          ? null
          : searchErrorMessage ?? this.searchErrorMessage,
      currentSearchPage: currentSearchPage ?? this.currentSearchPage,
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
  int _searchRequestId = 0;

  // ── 初始加载 ──────────────────────────────────────────────

  Future<void> loadFirstPage() async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final plans = await _repo.getPage(1, pageSize: _kPageSize);
      state = state.copyWith(
        browsePlans: plans,
        isLoading: false,
        currentPage: 1,
        hasMore: plans.length >= _kPageSize,
        clearError: true,
      );
    } catch (e) {
      final hasPlans = state.browsePlans.isNotEmpty;
      state = state.copyWith(
        isLoading: false,
        clearError: hasPlans,
        errorMessage: hasPlans ? null : _friendlyErrorMessage('加载', e),
      );
    }
  }

  // ── 下拉刷新 ──────────────────────────────────────────────

  Future<void> refresh() async {
    if (state.isSearchMode) {
      await search(state.searchQuery, forceRemote: true);
      return;
    }
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final plans = await _repo.refresh(pageSize: _kPageSize);
      state = state.copyWith(
        browsePlans: plans,
        isLoading: false,
        currentPage: 1,
        hasMore: plans.length >= _kPageSize,
        clearError: true,
      );
    } catch (e) {
      final hasPlans = state.browsePlans.isNotEmpty;
      state = state.copyWith(
        isLoading: false,
        clearError: hasPlans,
        errorMessage: hasPlans ? null : _friendlyErrorMessage('刷新', e),
      );
    }
  }

  // ── 加载更多 ──────────────────────────────────────────────

  Future<void> loadMore() async {
    if (state.isSearchMode) {
      await _loadMoreSearch();
      return;
    }
    if (state.isLoadingMore || !state.hasMore) return;
    state = state.copyWith(isLoadingMore: true);
    try {
      final nextPage = state.currentPage + 1;
      final more = await _repo.getPage(nextPage, pageSize: _kPageSize);
      state = state.copyWith(
        browsePlans: [...state.browsePlans, ...more],
        isLoadingMore: false,
        currentPage: nextPage,
        hasMore: more.length >= _kPageSize,
        clearError: true,
      );
    } catch (e) {
      final hasPlans = state.browsePlans.isNotEmpty;
      state = state.copyWith(
        isLoadingMore: false,
        clearError: hasPlans,
        errorMessage: hasPlans ? null : _friendlyErrorMessage('加载更多', e),
      );
    }
  }

  Future<void> search(
    String query, {
    bool forceRemote = false,
  }) async {
    final trimmed = query.trim();
    final requestId = ++_searchRequestId;
    if (trimmed.isEmpty) {
      state = state.copyWith(
        searchQuery: '',
        searchPlans: const [],
        isSearching: false,
        isSearchingMore: false,
        searchHasMore: false,
        currentSearchPage: 0,
        clearSearchError: true,
      );
      return;
    }

    final localResults = await _repo.searchLocal(trimmed, limit: _kPageSize);
    if (requestId != _searchRequestId) return;

    state = state.copyWith(
      searchQuery: trimmed,
      searchPlans: localResults,
      isSearching: true,
      isSearchingMore: false,
      searchHasMore: true,
      currentSearchPage: 0,
      clearSearchError: true,
    );

    try {
      final remoteResults = await _repo.searchRemote(
        trimmed,
        page: 1,
        pageSize: _kPageSize,
      );
      if (requestId != _searchRequestId) return;
      state = state.copyWith(
        searchPlans: remoteResults,
        isSearching: false,
        currentSearchPage: 1,
        searchHasMore: remoteResults.length >= _kPageSize,
        clearSearchError: true,
      );
    } catch (e) {
      if (requestId != _searchRequestId) return;
      final hasPlans = localResults.isNotEmpty;
      state = state.copyWith(
        isSearching: false,
        searchHasMore: false,
        clearSearchError: hasPlans,
        searchErrorMessage:
            hasPlans && !forceRemote ? null : _friendlyErrorMessage('搜索', e),
      );
    }
  }

  Future<void> _loadMoreSearch() async {
    if (state.isSearchingMore || !state.searchHasMore) return;
    if (state.currentSearchPage < 1) return;

    state = state.copyWith(isSearchingMore: true, clearSearchError: true);
    try {
      final nextPage = state.currentSearchPage + 1;
      final more = await _repo.searchRemote(
        state.searchQuery,
        page: nextPage,
        pageSize: _kPageSize,
      );
      final merged = [
        ...state.searchPlans,
        ...more
            .where((plan) => state.searchPlans.every((it) => it.id != plan.id)),
      ];
      state = state.copyWith(
        searchPlans: merged,
        isSearchingMore: false,
        currentSearchPage: nextPage,
        searchHasMore: more.length >= _kPageSize,
        clearSearchError: true,
      );
    } catch (e) {
      final hasPlans = state.searchPlans.isNotEmpty;
      state = state.copyWith(
        isSearchingMore: false,
        searchHasMore: false,
        clearSearchError: hasPlans,
        searchErrorMessage: hasPlans ? null : _friendlyErrorMessage('搜索', e),
      );
    }
  }

  // ── 点赞 ──────────────────────────────────────────────────

  Future<void> likePlan(String planId) async {
    final updatedBrowse = state.browsePlans.map((p) {
      if (p.id != planId) return p;
      return p.copyWith(likeCount: p.likeCount + 1);
    }).toList();
    final updatedSearch = state.searchPlans.map((p) {
      if (p.id != planId) return p;
      return p.copyWith(likeCount: p.likeCount + 1);
    }).toList();
    state = state.copyWith(
      browsePlans: updatedBrowse,
      searchPlans: updatedSearch,
    );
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
