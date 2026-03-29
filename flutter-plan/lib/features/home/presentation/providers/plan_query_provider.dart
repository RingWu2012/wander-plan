import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/analytics_service.dart';
import '../../../../core/services/geo_search_service.dart';
import '../../../../core/services/pocketbase_service.dart';
import '../../../../core/services/route_planning_service.dart';
import '../../../plan/domain/models/travel_plan.dart';
import '../../../plan_editor/data/plan_workspace_service.dart';
import '../../../plan_editor/domain/models/plan_editor_models.dart';
import '../../data/repositories/plan_repository.dart';

// ─────────────────────────────────────────────────────────────
// 查询阶段枚举
// ─────────────────────────────────────────────────────────────

enum PlanQueryPhase {
  idle, // 初始/等待输入
  searching, // 搜索 / 规划中
  planReady, // 每日计划就绪
  error,
}

// ─────────────────────────────────────────────────────────────
// Plan Query State
// ─────────────────────────────────────────────────────────────

class PlanQueryState {
  const PlanQueryState({
    this.phase = PlanQueryPhase.idle,
    this.selectedPlan,
    this.activeLocations = const [],
    this.dailyItineraries = const [],
    this.errorMessage,
    this.selectedCandidates = const [],
    this.isEditMode = false,
    this.activeDayIndex = 0,
    this.vroomResponse,
    this.serverSnapshot,
    this.editableDraft,
    this.draftStats = DraftStats.empty,
    this.dayCount = 1,
    this.dayCuts = const [],
    this.currentDraftId,
    this.currentDraftSourceType,
    this.currentDraftSourcePlanId,
  });

  final PlanQueryPhase phase;

  /// 用户选择的路线
  final TravelPlan? selectedPlan;

  /// 当前地图上显示的地点
  final List<TravelLocation> activeLocations;

  /// 按天拆分好的日程
  final List<DailyItinerary> dailyItineraries;

  final String? errorMessage;

  /// 用户当前选择的地点候选（对应 InputChip 列表），最多 50 个
  final List<GeoCandidate> selectedCandidates;

  /// InputChip 编辑模式（显示 ✕ 删除按钮）
  final bool isEditMode;

  /// NavigationRail 当前选中的天（0-based）
  final int activeDayIndex;

  /// VROOM API 最新响应（供地图渲染路线用）
  final VroomResponse? vroomResponse;

  /// 后端返回的不可变快照（Phase 1）
  final ServerSnapshot? serverSnapshot;

  /// 用户可编辑草稿（Phase 1）
  final EditableDraft? editableDraft;

  /// 本地实时统计（Phase 2）
  final DraftStats draftStats;

  /// 当前按天拆分天数（至少 1 天）
  final int dayCount;

  /// 分割线位置，表示在 `index` 之前切到下一天（1..N-1）
  final List<int> dayCuts;

  /// 当前工作草稿 id。首页只在显式加载或生成后持有。
  final String? currentDraftId;

  /// 草稿来源：input / classic / saved / shared
  final String? currentDraftSourceType;

  /// 来源计划 id（如果有）
  final String? currentDraftSourcePlanId;

  bool get hasEditor => serverSnapshot != null && editableDraft != null;

  PlanQueryState copyWith({
    PlanQueryPhase? phase,
    TravelPlan? selectedPlan,
    bool clearSelectedPlan = false,
    List<TravelLocation>? activeLocations,
    List<DailyItinerary>? dailyItineraries,
    String? errorMessage,
    bool clearErrorMessage = false,
    List<GeoCandidate>? selectedCandidates,
    bool? isEditMode,
    int? activeDayIndex,
    VroomResponse? vroomResponse,
    bool clearVroomResponse = false,
    ServerSnapshot? serverSnapshot,
    bool clearServerSnapshot = false,
    EditableDraft? editableDraft,
    bool clearEditableDraft = false,
    DraftStats? draftStats,
    int? dayCount,
    List<int>? dayCuts,
    String? currentDraftId,
    bool clearCurrentDraftId = false,
    String? currentDraftSourceType,
    bool clearCurrentDraftSourceType = false,
    String? currentDraftSourcePlanId,
    bool clearCurrentDraftSourcePlanId = false,
  }) {
    return PlanQueryState(
      phase: phase ?? this.phase,
      selectedPlan:
          clearSelectedPlan ? null : selectedPlan ?? this.selectedPlan,
      activeLocations: activeLocations ?? this.activeLocations,
      dailyItineraries: dailyItineraries ?? this.dailyItineraries,
      errorMessage:
          clearErrorMessage ? null : errorMessage ?? this.errorMessage,
      selectedCandidates: selectedCandidates ?? this.selectedCandidates,
      isEditMode: isEditMode ?? this.isEditMode,
      activeDayIndex: activeDayIndex ?? this.activeDayIndex,
      vroomResponse:
          clearVroomResponse ? null : vroomResponse ?? this.vroomResponse,
      serverSnapshot:
          clearServerSnapshot ? null : serverSnapshot ?? this.serverSnapshot,
      editableDraft:
          clearEditableDraft ? null : editableDraft ?? this.editableDraft,
      draftStats: draftStats ?? this.draftStats,
      dayCount: dayCount ?? this.dayCount,
      dayCuts: dayCuts ?? this.dayCuts,
      currentDraftId:
          clearCurrentDraftId ? null : currentDraftId ?? this.currentDraftId,
      currentDraftSourceType: clearCurrentDraftSourceType
          ? null
          : currentDraftSourceType ?? this.currentDraftSourceType,
      currentDraftSourcePlanId: clearCurrentDraftSourcePlanId
          ? null
          : currentDraftSourcePlanId ?? this.currentDraftSourcePlanId,
    );
  }
}

class SavePlanResult {
  const SavePlanResult({
    required this.success,
    required this.message,
    this.syncedToPocketBase = false,
  });

  final bool success;
  final String message;
  final bool syncedToPocketBase;
}

// ─────────────────────────────────────────────────────────────
// Plan Query Notifier
// ─────────────────────────────────────────────────────────────

class PlanQueryNotifier extends StateNotifier<PlanQueryState> {
  PlanQueryNotifier(this._repo, this._ref) : super(const PlanQueryState());

  final PlanRepository _repo;
  final Ref _ref;
  final _workspaceService = PlanWorkspaceService.instance;
  final _analytics = AnalyticsService.instance;

  int _requestSeq = 0;
  Timer? _autoReplanTimer;

  // ═══════════════════════════════════════════════════════════
  // ── GeoCandidate chip 操作 ────────────────────────────────
  // ═══════════════════════════════════════════════════════════

  /// 添加一个地点 Chip（最多 50 个）
  void addGeoCandidate(GeoCandidate candidate) {
    final current = state.selectedCandidates;
    if (current.length >= 50) return;
    if (current.any((c) => c.name == candidate.name)) return;

    final next = [...current, candidate];
    state = state.copyWith(selectedCandidates: next);

    _analytics.logEvent(
      'plan_add_candidate',
      params: {
        'name': candidate.name,
        'count': next.length,
      },
    );

    _scheduleAutoReplan();
  }

  /// 移除指定索引的地点 Chip
  void removeGeoCandidate(int index) {
    final list = [...state.selectedCandidates];
    if (index < 0 || index >= list.length) return;

    list.removeAt(index);
    state = state.copyWith(selectedCandidates: list);
    _scheduleAutoReplan();
  }

  GeoCandidate? removePlaceAt(int index) {
    final list = [...state.selectedCandidates];
    if (index < 0 || index >= list.length) return null;

    final removed = list.removeAt(index);
    final removedPlaceId = _placeIdAt(index);
    final draft = state.editableDraft;

    if (removedPlaceId != null && draft != null) {
      _autoReplanTimer?.cancel();
      final nextOrder = [...draft.placeOrder]..remove(removedPlaceId);
      final nextAssignments = <int, List<String>>{};
      var nextDay = 1;
      final sortedDays = draft.dayAssignments.keys.toList()..sort();
      for (final day in sortedDays) {
        final filtered = (draft.dayAssignments[day] ?? const <String>[])
            .where((id) => id != removedPlaceId)
            .toList(growable: false);
        if (filtered.isEmpty) continue;
        nextAssignments[nextDay] = filtered;
        nextDay++;
      }
      if (nextAssignments.isEmpty && nextOrder.isNotEmpty) {
        nextAssignments[1] = List<String>.from(nextOrder);
      }

      _applyDraftUpdate(
        draft.copyWith(
          placeOrder: nextOrder,
          dayAssignments:
              nextAssignments.isEmpty ? const {1: <String>[]} : nextAssignments,
          isDirty: true,
        ),
      );
      _scheduleDraftRecompute();
    } else {
      state = state.copyWith(
        selectedCandidates: list,
      );
      _scheduleAutoReplan();
    }
    return removed;
  }

  void insertGeoCandidate(int index, GeoCandidate candidate) {
    final current = [...state.selectedCandidates];
    if (current.length >= 50) return;
    final clampedIndex = index.clamp(0, current.length);
    current.insert(clampedIndex, candidate);
    state = state.copyWith(selectedCandidates: current);
    _scheduleAutoReplan();
  }

  /// 拖拽重排地点顺序（用于 ReorderableListView）。
  void reorderGeoCandidates(int oldIndex, int newIndex) {
    final list = [...state.selectedCandidates];
    if (oldIndex < 0 || oldIndex >= list.length) return;
    if (newIndex < 0 || newIndex > list.length) return;
    if (newIndex > oldIndex) newIndex -= 1;
    if (oldIndex == newIndex) return;

    final moved = list.removeAt(oldIndex);
    list.insert(newIndex, moved);
    state = state.copyWith(selectedCandidates: list);

    _scheduleAutoReplan();
  }

  /// 切换 Chip 编辑模式；退出编辑时若地点列表有变化则自动重新规划
  void toggleEditMode() {
    final wasEditing = state.isEditMode;
    state = state.copyWith(isEditMode: !wasEditing);
    if (wasEditing && state.selectedCandidates.isNotEmpty) {
      requestPlanRoute();
    }
  }

  /// 切换到指定天（NavigationRail 选择）
  void setActiveDay(int index) {
    state = state.copyWith(activeDayIndex: index);
  }

  // ═══════════════════════════════════════════════════════════
  // ── 主流程：文本生成 / 草稿重算 ─────────────────────────────
  // ═══════════════════════════════════════════════════════════

  /// 用户在输入框提交原始文本 → 后台生成完整路线
  Future<void> submitTextQuery(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final reqId = ++_requestSeq;

    state = state.copyWith(
      phase: PlanQueryPhase.searching,
      clearErrorMessage: true,
    );

    _analytics
        .logEvent('plan_generate_submit', params: {'length': trimmed.length});

    try {
      final result = await _repo.query(trimmed);
      if (reqId != _requestSeq) return;

      if (result.hasError || result.isEmpty) {
        _analytics.logEvent(
          'plan_generate_error',
          params: {
            'message': result.errorMessage ?? 'empty_result',
          },
        );
        state = _clearGeneratedPlanState(
          errorMessage: result.errorMessage ?? '规划失败，请稍后重试',
          preserveSelectedCandidates: false,
        );
        return;
      }

      final plan = result.plans.first;
      await _applyServerResult(
        plan: plan,
        vroomResponse: result.vroomResponse,
        draftId: _workspaceService.generateDraftId(),
        sourceType: 'input',
      );

      _analytics.logEvent(
        'plan_generate_success',
        params: {
          'locations': state.activeLocations.length,
          'days': state.dailyItineraries.length,
        },
      );
    } catch (_) {
      if (reqId != _requestSeq) return;
      _analytics.logEvent(
        'plan_generate_error',
        params: {
          'message': 'exception',
        },
      );
      state = _clearGeneratedPlanState(
        errorMessage: '服务繁忙，请稍后再试',
        preserveSelectedCandidates: false,
      );
    }
  }

  /// 根据 selectedCandidates 调用生成接口。
  Future<void> requestPlanRoute({int? days}) async {
    final candidates = state.selectedCandidates;
    if (candidates.isEmpty) return;

    state = state.copyWith(
      phase: PlanQueryPhase.searching,
      clearErrorMessage: true,
    );

    try {
      final numDays = days ?? (candidates.length / 5).ceil().clamp(1, 30);
      debugPrint(
        '[PlanQueryProvider] requestPlanRoute start places=${candidates.length} '
        'days=$numDays names=${candidates.map((e) => e.name).join(" -> ")}',
      );
      final result = await _repo.planRoute(candidates, days: numDays);
      final vroom = result.vroomResponse;
      debugPrint(
        '[PlanQueryProvider] requestPlanRoute result '
        'overview=${vroom?.overviewGeometry?.length ?? 0} '
        'routes=${vroom?.routes.length ?? 0} '
        'daily=${vroom?.dailyItineraries.length ?? 0} '
        'error=${result.errorMessage}',
      );

      if (vroom == null ||
          (vroom.routes.isEmpty && vroom.dailyItineraries.isEmpty)) {
        _analytics.logEvent(
          'plan_generate_error',
          params: {
            'message': result.errorMessage ?? 'empty_vroom',
          },
        );
        state = _clearGeneratedPlanState(
          errorMessage: result.errorMessage ?? '服务繁忙，请稍后再试',
          preserveSelectedCandidates: true,
        );
        return;
      }

      final locations = candidates
          .asMap()
          .entries
          .map(
            (e) => TravelLocation(
              id: 'loc_${e.key + 1}',
              name: e.value.name,
              latitude: e.value.latitude,
              longitude: e.value.longitude,
            ),
          )
          .toList();
      final daily = _vroomToDailyItineraries(vroom, locations: locations);

      final plan = TravelPlan(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: candidates.map((c) => c.name).join(' → '),
        userId: 'local',
        locations: locations,
        routes: const [],
        dailyItineraries: daily,
        overviewGeometry: vroom.overviewGeometry,
      );

      await _applyServerResult(
        plan: plan,
        vroomResponse: vroom,
      );
    } catch (_) {
      _analytics.logEvent(
        'plan_generate_error',
        params: {
          'message': 'exception',
        },
      );
      state = _clearGeneratedPlanState(
        errorMessage: '服务繁忙，请稍后再试',
        preserveSelectedCandidates: true,
      );
    }
  }

  /// Phase 3：把当前草稿发给 /api/plan/recompute，回填 geometry 与真实统计。
  Future<void> recomputeRouteFromDraft() async {
    return recomputeRouteFromDraftWithOptions();
  }

  Future<void> recomputeRouteFromDraftWithOptions({
    bool silent = false,
  }) async {
    final snapshot = state.serverSnapshot;
    final draft = state.editableDraft;
    if (snapshot == null || draft == null || state.selectedPlan == null) return;

    if (!silent) {
      state = state.copyWith(
        phase: PlanQueryPhase.searching,
        clearErrorMessage: true,
      );
    }

    final placesPayload = snapshot.places
        .map(
          (p) => {
            'id': p.id,
            'name': p.name,
            'latitude': p.latitude,
            'longitude': p.longitude,
          },
        )
        .toList(growable: false);

    final dayPayload = _normalizeDailyAssignments(
      order: draft.placeOrder,
      dayAssignments: draft.dayAssignments,
    );

    final notesPayload = {
      'global': draft.globalNote,
      'day': draft.dayNotes.map((k, v) => MapEntry('$k', v)),
      'place': draft.placeNotes,
    };

    final result = await _repo.routePlanningService.recomputePlan(
      planId: snapshot.planId,
      baseRevision: snapshot.revision,
      travelMode: snapshot.travelMode,
      places: placesPayload,
      order: draft.placeOrder,
      dailyAssignments: dayPayload,
      notes: notesPayload,
    );

    if (result.vroomResponse == null) {
      _analytics.logEvent(
        'plan_recompute_error',
        params: {
          'message': result.errorMessage ?? 'empty_vroom',
        },
      );
      if (!silent) {
        state = state.copyWith(
          phase: PlanQueryPhase.error,
          errorMessage: result.errorMessage ?? '服务繁忙，请稍后再试',
        );
      }
      return;
    }

    final mergedPlan = PlanEditorTransform.toTravelPlan(
      base: state.selectedPlan!,
      snapshot: snapshot,
      draft: draft,
    );

    await _applyServerResult(
      plan: mergedPlan,
      vroomResponse: result.vroomResponse,
      carryNotes: draft,
      nextRevision: snapshot.revision + 1,
    );

    _analytics.logEvent(
      'plan_recompute_success',
      params: {
        'days': state.dailyItineraries.length,
        'has_placeholder': state.draftStats.hasPlaceholder,
      },
    );
  }

  /// 从已有的 TravelPlan 直接加载到状态（用于分享 / 历史记录打开）
  Future<bool> loadPlan(
    TravelPlan plan, {
    VroomResponse? vroomResponse,
    Map<String, dynamic>? editorMeta,
    String? draftId,
    String? sourceType,
    String? sourcePlanId,
  }) async {
    final nextSourceType =
        _resolveSourceType(explicitSourceType: sourceType, plan: plan);
    var resolvedVroom = vroomResponse;

    if (nextSourceType == 'classic') {
      resolvedVroom = await _resolveClassicRouteVroom(
        plan: plan,
        vroomResponse: vroomResponse,
      );
      if (!_hasDetailedRouteGeometry(
        plan: plan,
        vroomResponse: resolvedVroom,
      )) {
        _setUnavailableRouteState(
          plan,
          errorMessage: '当前路线不可用',
          sourceType: nextSourceType,
          sourcePlanId: sourcePlanId,
        );
        return false;
      }
    }

    await _applyServerResult(
      plan: plan,
      vroomResponse: resolvedVroom,
      editorMeta: editorMeta,
      draftId: draftId,
      sourceType: sourceType,
      sourcePlanId: sourcePlanId,
    );
    return true;
  }

  Future<void> loadWorkspace(String draftId) async {
    final entry = await _workspaceService.getEntry(draftId);
    if (entry == null) return;
    unawaited(
      loadPlan(
        entry.plan,
        vroomResponse: entry.vroomResponse,
        editorMeta: entry.editorMeta,
        draftId: entry.draftId,
        sourceType: entry.sourceType,
        sourcePlanId: entry.sourcePlanId,
      ),
    );
  }

  void reset() {
    ++_requestSeq;
    state = const PlanQueryState();
  }

  Future<SavePlanResult> saveCurrentPlan({
    required bool syncToPocketBase,
  }) async {
    final plan = state.selectedPlan;
    if (plan == null) {
      return const SavePlanResult(
        success: false,
        message: '暂无可保存的旅行计划',
      );
    }

    final pb = PocketBaseService.instance;
    final keyword =
        state.selectedCandidates.map((e) => e.name).join(' ').trim();
    final queryKeyword = keyword.isEmpty ? plan.title : keyword;
    final shouldSync = syncToPocketBase && pb.hasLoggedInUser;
    final planForSave = plan.copyWith(userId: pb.currentUserId ?? plan.userId);

    try {
      final ok = await _repo.saveUserPlan(
        plan: planForSave,
        queryKeyword: queryKeyword,
        vroomResponse: state.vroomResponse,
        editorMeta: _buildEditorMeta(state.editableDraft),
        syncToPocketBase: shouldSync,
      );
      if (!ok) {
        return const SavePlanResult(
          success: false,
          message: '保存失败，请稍后重试',
        );
      }
      return SavePlanResult(
        success: true,
        syncedToPocketBase: shouldSync,
        message: shouldSync ? '保存成功，已开始同步云端' : '已保存到本地（游客模式）',
      );
    } catch (_) {
      return const SavePlanResult(
        success: false,
        message: '保存失败，请稍后重试',
      );
    }
  }

  // ═══════════════════════════════════════════════════════════
  // ── Phase 2：本地编辑草稿（按天调整 + 备注） ────────────────
  // ═══════════════════════════════════════════════════════════

  /// 设置天数（1..地点数），并尽量保留已有分割线位置。
  void setDayCount(int nextDayCount) {
    final draft = state.editableDraft;
    if (draft == null) return;
    final placeCount = draft.placeOrder.length;
    if (placeCount <= 0) return;

    final targetDays = nextDayCount.clamp(1, placeCount);
    final targetCuts = targetDays - 1;

    var cuts = _normalizeDayCuts(state.dayCuts, placeCount: placeCount);
    if (cuts.length > targetCuts) {
      cuts = cuts.sublist(0, targetCuts);
    } else {
      while (cuts.length < targetCuts) {
        final anchors = [0, ...cuts, placeCount];
        var bestStart = 0;
        var bestEnd = placeCount;
        var bestLen = 0;
        for (int i = 0; i < anchors.length - 1; i++) {
          final len = anchors[i + 1] - anchors[i];
          if (len > bestLen) {
            bestLen = len;
            bestStart = anchors[i];
            bestEnd = anchors[i + 1];
          }
        }
        var mid = bestStart + (bestEnd - bestStart) ~/ 2;
        mid = mid.clamp(bestStart + 1, bestEnd - 1);
        if (mid <= 0 || mid >= placeCount || cuts.contains(mid)) {
          mid = _firstAvailableCut(cuts, placeCount);
        }
        if (mid <= 0 || mid >= placeCount || cuts.contains(mid)) break;
        cuts = [...cuts, mid]..sort();
      }
    }

    _applyDayCuts(cuts);
    _scheduleDraftRecompute();
    _analytics.logEvent('plan_day_count_updated', params: {'days': targetDays});
  }

  void setDayCuts(List<int> dayCuts) {
    final draft = state.editableDraft;
    if (draft == null) return;
    final placeCount = draft.placeOrder.length;
    if (placeCount <= 0) return;
    final normalized = _normalizeDayCuts(dayCuts, placeCount: placeCount);
    _applyDayCuts(normalized);
    _scheduleDraftRecompute();
    _analytics.logEvent(
      'plan_day_cuts_updated',
      params: {'count': normalized.length},
    );
  }

  /// 拖拽更新某条分割线位置（位置是 placeOrder 的切分索引）。
  void moveDayCut(int cutIndex, int nextPosition) {
    final draft = state.editableDraft;
    if (draft == null) return;
    final placeCount = draft.placeOrder.length;
    if (placeCount < 2) return;

    final cuts = List<int>.from(
      _normalizeDayCuts(state.dayCuts, placeCount: placeCount),
    );
    if (cutIndex < 0 || cutIndex >= cuts.length) return;

    final moved = _mergeMovedDayCut(
      cuts: cuts,
      cutIndex: cutIndex,
      nextPosition: nextPosition,
      placeCount: placeCount,
    );
    if (listEquals(cuts, moved)) return;

    _applyDayCuts(moved);
    _scheduleDraftRecompute();
    _analytics.logEvent(
      'plan_day_cut_moved',
      params: {
        'cut_index': cutIndex,
        'position': nextPosition.clamp(1, placeCount - 1),
      },
    );
  }

  void movePlaceToDay(String placeId, int targetDay) {
    final draft = state.editableDraft;
    if (draft == null) return;
    if (targetDay < 1) return;

    final assignments = {
      for (final e in draft.dayAssignments.entries)
        e.key: List<String>.from(e.value),
    };

    for (final list in assignments.values) {
      list.remove(placeId);
    }

    final targetList = assignments[targetDay] ?? <String>[];
    targetList.add(placeId);
    assignments[targetDay] = targetList;

    _applyDraftUpdate(
      draft.copyWith(
        dayAssignments: assignments,
        isDirty: true,
      ),
    );
    _scheduleDraftRecompute();
    _analytics.logEvent(
      'plan_draft_move_place',
      params: {
        'place_id': placeId,
        'target_day': targetDay,
      },
    );
  }

  void reorderDayPlaces(int day, int oldIndex, int newIndex) {
    final draft = state.editableDraft;
    if (draft == null) return;
    final list = List<String>.from(draft.dayAssignments[day] ?? const []);
    if (oldIndex < 0 || oldIndex >= list.length) return;
    if (newIndex < 0 || newIndex >= list.length) return;

    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);

    final assignments = {
      for (final e in draft.dayAssignments.entries)
        e.key: List<String>.from(e.value),
    };
    assignments[day] = list;

    _applyDraftUpdate(
      draft.copyWith(
        dayAssignments: assignments,
        isDirty: true,
      ),
    );
    _scheduleDraftRecompute();
  }

  void setGlobalNote(String text) {
    final draft = state.editableDraft;
    if (draft == null) return;
    _applyDraftUpdate(
      draft.copyWith(globalNote: text, isDirty: true),
    );
    _analytics.logEvent('plan_note_global_updated');
  }

  void setDayNote(int day, String text) {
    final draft = state.editableDraft;
    if (draft == null) return;
    final dayNotes = {...draft.dayNotes};
    if (text.trim().isEmpty) {
      dayNotes.remove(day);
    } else {
      dayNotes[day] = text;
    }
    _applyDraftUpdate(
      draft.copyWith(dayNotes: dayNotes, isDirty: true),
    );
    _analytics.logEvent('plan_note_day_updated', params: {'day': day});
  }

  void setPlaceNote(String placeId, String text) {
    final draft = state.editableDraft;
    if (draft == null) return;
    final placeNotes = {...draft.placeNotes};
    if (text.trim().isEmpty) {
      placeNotes.remove(placeId);
    } else {
      placeNotes[placeId] = text;
    }
    _applyDraftUpdate(
      draft.copyWith(placeNotes: placeNotes, isDirty: true),
    );
    _analytics
        .logEvent('plan_note_place_updated', params: {'place_id': placeId});
  }

  // ═══════════════════════════════════════════════════════════
  // ── 私有辅助 ───────────────────────────────────────────────
  // ═══════════════════════════════════════════════════════════

  Future<void> _applyServerResult({
    required TravelPlan plan,
    VroomResponse? vroomResponse,
    EditableDraft? carryNotes,
    Map<String, dynamic>? editorMeta,
    int nextRevision = 0,
    String? draftId,
    String? sourceType,
    String? sourcePlanId,
  }) async {
    final snapshot = ServerSnapshot.fromPlan(
      plan: plan,
      vroomResponse: vroomResponse,
      revision: nextRevision,
    );

    var draft = EditableDraft.fromSnapshot(snapshot);

    if (editorMeta != null) {
      draft = _mergeEditorMeta(draft, editorMeta);
    }

    if (carryNotes != null) {
      draft = draft.copyWith(
        globalNote: carryNotes.globalNote,
        dayNotes: carryNotes.dayNotes,
        placeNotes: carryNotes.placeNotes,
      );
    }

    draft = _normalizeDraftForFixedOrder(draft);

    final stats = PlanEditorCalculator.computeStats(
      snapshot: snapshot,
      draft: draft,
    );

    final basePlan = PlanEditorTransform.toTravelPlan(
      base: plan,
      snapshot: snapshot,
      draft: draft,
    );

    final previewVroom = vroomResponse ??
        PlanEditorTransform.toPreviewVroom(
          snapshot: snapshot,
          draft: draft,
          stats: stats,
        );
    debugPrint(
      '[PlanQueryProvider] _applyServerResult places=${draft.placeOrder.length} '
      'overview=${previewVroom.overviewGeometry?.length ?? 0} '
      'routes=${previewVroom.routes.length} '
      'daily=${previewVroom.dailyItineraries.length}',
    );

    final ordered = draft.placeOrder
        .map((id) => snapshot.placeById[id])
        .whereType<ServerPlace>()
        .toList(growable: false);

    final selectedCandidates = ordered
        .map(
          (p) => GeoCandidate(
            name: p.name,
            latitude: p.latitude,
            longitude: p.longitude,
          ),
        )
        .toList(growable: false);

    final dayCuts = _dayCutsFromAssignments(
      order: draft.placeOrder,
      dayAssignments: draft.dayAssignments,
    );
    final dayCount = _effectiveDayCount(
      placeCount: draft.placeOrder.length,
      dayCuts: dayCuts,
    );
    final nextDraftId =
        _resolveDraftId(explicitDraftId: draftId, sourceType: sourceType);
    final nextSourceType =
        _resolveSourceType(explicitSourceType: sourceType, plan: plan);
    final nextSourcePlanId = _resolveSourcePlanId(
      explicitSourcePlanId: sourcePlanId,
      nextSourceType: nextSourceType,
      plan: plan,
    );
    final nextActiveDayIndex = _activeDayIndexForSelection(
      draft: draft,
      fallback: state.activeDayIndex,
    );

    state = state.copyWith(
      phase: PlanQueryPhase.planReady,
      selectedPlan: basePlan,
      activeLocations: basePlan.locations.where((l) => !l.isDeleted).toList(),
      selectedCandidates: selectedCandidates,
      dailyItineraries: basePlan.dailyItineraries,
      vroomResponse: previewVroom,
      activeDayIndex: nextActiveDayIndex,
      serverSnapshot: snapshot,
      editableDraft: draft,
      draftStats: stats,
      dayCuts: dayCuts,
      dayCount: dayCount,
      currentDraftId: nextDraftId,
      currentDraftSourceType: nextSourceType,
      currentDraftSourcePlanId: nextSourcePlanId,
      clearErrorMessage: true,
    );

    unawaited(_persistWorkspace());
  }

  void _applyDraftUpdate(
    EditableDraft draft, {
    ServerSnapshot? snapshotOverride,
  }) {
    final snapshot = snapshotOverride ?? state.serverSnapshot;
    final selectedPlan = state.selectedPlan;
    if (snapshot == null || selectedPlan == null) return;

    final normalizedDraft = _normalizeDraftForFixedOrder(draft);

    final stats = PlanEditorCalculator.computeStats(
      snapshot: snapshot,
      draft: normalizedDraft,
    );

    final nextPlan = PlanEditorTransform.toTravelPlan(
      base: selectedPlan,
      snapshot: snapshot,
      draft: normalizedDraft,
    );

    final preview = PlanEditorTransform.toPreviewVroom(
      snapshot: snapshot,
      draft: normalizedDraft,
      stats: stats,
    );

    final ordered = normalizedDraft.placeOrder
        .map((id) => snapshot.placeById[id])
        .whereType<ServerPlace>()
        .toList(growable: false);

    final dayCuts = _dayCutsFromAssignments(
      order: normalizedDraft.placeOrder,
      dayAssignments: normalizedDraft.dayAssignments,
    );
    final dayCount = _effectiveDayCount(
      placeCount: normalizedDraft.placeOrder.length,
      dayCuts: dayCuts,
    );
    final nextActiveDayIndex = _activeDayIndexForSelection(
      draft: normalizedDraft,
      fallback: state.activeDayIndex,
    );

    state = state.copyWith(
      selectedPlan: nextPlan,
      activeLocations: nextPlan.locations.where((l) => !l.isDeleted).toList(),
      dailyItineraries: nextPlan.dailyItineraries,
      vroomResponse: preview,
      serverSnapshot: snapshot,
      editableDraft: normalizedDraft,
      draftStats: stats,
      selectedCandidates: ordered
          .map(
            (p) => GeoCandidate(
              name: p.name,
              latitude: p.latitude,
              longitude: p.longitude,
            ),
          )
          .toList(growable: false),
      dayCuts: dayCuts,
      dayCount: dayCount,
      activeDayIndex: nextActiveDayIndex,
      phase: PlanQueryPhase.planReady,
      clearErrorMessage: true,
    );

    unawaited(_persistWorkspace());
  }

  void _applyDayCuts(List<int> rawCuts) {
    final draft = state.editableDraft;
    if (draft == null) return;

    final order = draft.placeOrder;
    if (order.isEmpty) return;
    final cuts = _normalizeDayCuts(rawCuts, placeCount: order.length);
    final dayAssignments = _dayAssignmentsFromCuts(order: order, dayCuts: cuts);
    final validMaxDay = dayAssignments.length;
    final dayNotes = <int, String>{
      for (final entry in draft.dayNotes.entries)
        if (entry.key >= 1 && entry.key <= validMaxDay) entry.key: entry.value,
    };

    _applyDayCutsWithoutRouteMutation(
      draft.copyWith(
        dayAssignments: dayAssignments,
        dayNotes: dayNotes,
        isDirty: true,
      ),
    );
  }

  void _applyDayCutsWithoutRouteMutation(EditableDraft draft) {
    final snapshot = state.serverSnapshot;
    final selectedPlan = state.selectedPlan;
    if (snapshot == null || selectedPlan == null) return;

    final normalizedDraft = _normalizeDraftForFixedOrder(draft);
    final stats = PlanEditorCalculator.computeStats(
      snapshot: snapshot,
      draft: normalizedDraft,
    );
    final nextPlan = PlanEditorTransform.toTravelPlan(
      base: selectedPlan,
      snapshot: snapshot,
      draft: normalizedDraft,
    );
    final dayCuts = _dayCutsFromAssignments(
      order: normalizedDraft.placeOrder,
      dayAssignments: normalizedDraft.dayAssignments,
    );
    final dayCount = _effectiveDayCount(
      placeCount: normalizedDraft.placeOrder.length,
      dayCuts: dayCuts,
    );
    final nextActiveDayIndex = _activeDayIndexForSelection(
      draft: normalizedDraft,
      fallback: state.activeDayIndex,
    );

    state = state.copyWith(
      selectedPlan: nextPlan,
      activeLocations: nextPlan.locations.where((l) => !l.isDeleted).toList(),
      dailyItineraries: nextPlan.dailyItineraries,
      editableDraft: normalizedDraft,
      draftStats: stats,
      dayCuts: dayCuts,
      dayCount: dayCount,
      activeDayIndex: nextActiveDayIndex,
      phase: PlanQueryPhase.planReady,
      clearErrorMessage: true,
    );

    unawaited(_persistWorkspace());
  }

  EditableDraft _normalizeDraftForFixedOrder(EditableDraft draft) {
    final order = List<String>.from(draft.placeOrder);
    if (order.isEmpty) {
      return draft.copyWith(dayAssignments: const {1: <String>[]});
    }

    final cuts = _dayCutsFromAssignments(
      order: order,
      dayAssignments: draft.dayAssignments,
    );
    final normalizedAssignments = _dayAssignmentsFromCuts(
      order: order,
      dayCuts: cuts,
    );
    final dayCount = normalizedAssignments.length;
    final dayNotes = <int, String>{
      for (final entry in draft.dayNotes.entries)
        if (entry.key >= 1 && entry.key <= dayCount) entry.key: entry.value,
    };

    return draft.copyWith(
      dayAssignments: normalizedAssignments,
      dayNotes: dayNotes,
    );
  }

  int _effectiveDayCount({
    required int placeCount,
    required List<int> dayCuts,
  }) {
    if (placeCount <= 0) return 1;
    return dayCuts.length + 1;
  }

  List<int> _dayCutsFromAssignments({
    required List<String> order,
    required Map<int, List<String>> dayAssignments,
  }) {
    final placeCount = order.length;
    if (placeCount < 2) return const [];

    final orderSet = order.toSet();
    final seen = <String>{};
    final sortedDays = dayAssignments.keys.toList()..sort();
    final counts = <int>[];

    for (final day in sortedDays) {
      final list = dayAssignments[day] ?? const <String>[];
      var count = 0;
      for (final id in list) {
        if (!orderSet.contains(id)) continue;
        if (!seen.add(id)) continue;
        count++;
      }
      if (count > 0) counts.add(count);
    }

    final missing = placeCount - seen.length;
    if (counts.isEmpty) {
      counts.add(placeCount);
    } else if (missing > 0) {
      counts[counts.length - 1] = counts.last + missing;
    }

    final cuts = <int>[];
    var offset = 0;
    for (int i = 0; i < counts.length - 1; i++) {
      offset += counts[i];
      if (offset > 0 && offset < placeCount) {
        cuts.add(offset);
      }
    }
    return _normalizeDayCuts(cuts, placeCount: placeCount);
  }

  Map<int, List<String>> _dayAssignmentsFromCuts({
    required List<String> order,
    required List<int> dayCuts,
  }) {
    if (order.isEmpty) {
      return const {1: <String>[]};
    }
    final cuts = _normalizeDayCuts(dayCuts, placeCount: order.length);
    final assignments = <int, List<String>>{};

    var start = 0;
    var day = 1;
    for (final cut in cuts) {
      assignments[day] = List<String>.from(order.sublist(start, cut));
      start = cut;
      day++;
    }
    assignments[day] = List<String>.from(order.sublist(start));
    return assignments;
  }

  List<int> _normalizeDayCuts(
    List<int> cuts, {
    required int placeCount,
  }) {
    if (placeCount < 2) return const [];
    final normalized =
        cuts.where((e) => e > 0 && e < placeCount).toSet().toList()..sort();
    return normalized;
  }

  String? _placeIdAt(int index) {
    final draft = state.editableDraft;
    if (draft == null) return null;
    if (index < 0 || index >= draft.placeOrder.length) return null;
    return draft.placeOrder[index];
  }

  int _activeDayIndexForSelection({
    required EditableDraft draft,
    required int fallback,
  }) {
    final maxIndex =
        draft.dayAssignments.isEmpty ? 0 : draft.dayAssignments.length - 1;
    return fallback.clamp(0, maxIndex);
  }

  int _firstAvailableCut(List<int> cuts, int placeCount) {
    for (int i = 1; i < placeCount; i++) {
      if (!cuts.contains(i)) return i;
    }
    return -1;
  }

  List<int> _mergeMovedDayCut({
    required List<int> cuts,
    required int cutIndex,
    required int nextPosition,
    required int placeCount,
  }) {
    if (placeCount < 2) return const [];
    if (cutIndex < 0 || cutIndex >= cuts.length) return List<int>.from(cuts);
    final sorted = [...cuts]..sort();
    final oldPos = sorted[cutIndex];
    final targetPos = nextPosition.clamp(1, placeCount - 1);
    if (targetPos == oldPos) return sorted;

    final merged = <int>[];
    for (int i = 0; i < sorted.length; i++) {
      if (i == cutIndex) continue;
      final cut = sorted[i];
      if (targetPos > oldPos) {
        if (cut <= oldPos || cut > targetPos) {
          merged.add(cut);
        }
      } else {
        if (cut < targetPos || cut >= oldPos) {
          merged.add(cut);
        }
      }
    }
    merged.add(targetPos);
    return _normalizeDayCuts(merged, placeCount: placeCount);
  }

  List<Map<String, dynamic>> _normalizeDailyAssignments({
    required List<String> order,
    required Map<int, List<String>> dayAssignments,
  }) {
    if (order.isEmpty) {
      return const <Map<String, dynamic>>[];
    }

    final orderSet = order.toSet();
    final seen = <String>{};
    final normalized = <Map<String, dynamic>>[];
    final sortedDays = dayAssignments.keys.toList()..sort();

    for (final day in sortedDays) {
      final raw = dayAssignments[day] ?? const <String>[];
      final ids = <String>[];
      for (final placeId in raw) {
        if (!orderSet.contains(placeId)) continue;
        if (!seen.add(placeId)) continue;
        ids.add(placeId);
      }
      if (ids.isEmpty) continue;
      normalized.add({'day': day, 'placeIds': ids});
    }

    final missing = order.where((id) => !seen.contains(id)).toList();
    if (missing.isNotEmpty) {
      if (normalized.isEmpty) {
        normalized.add({'day': 1, 'placeIds': missing});
      } else {
        final tail = normalized.removeLast();
        final day = tail['day'] as int? ?? 1;
        final tailIds = (tail['placeIds'] as List?)?.cast<String>() ?? const [];
        normalized.add({
          'day': day,
          'placeIds': <String>[...tailIds, ...missing],
        });
      }
    }

    if (normalized.isEmpty) {
      return [
        {
          'day': 1,
          'placeIds': List<String>.from(order),
        },
      ];
    }
    return normalized;
  }

  PlanQueryState _clearGeneratedPlanState({
    required String errorMessage,
    required bool preserveSelectedCandidates,
  }) {
    final selectedCandidates = preserveSelectedCandidates
        ? state.selectedCandidates
        : const <GeoCandidate>[];
    return PlanQueryState(
      phase: PlanQueryPhase.error,
      errorMessage: errorMessage,
      selectedCandidates: selectedCandidates,
      isEditMode: state.isEditMode,
    );
  }

  void _setUnavailableRouteState(
    TravelPlan plan, {
    required String errorMessage,
    required String sourceType,
    String? sourcePlanId,
  }) {
    final selectedCandidates = plan.locations
        .where((location) => !location.isDeleted)
        .map(
          (location) => GeoCandidate(
            name: location.name,
            latitude: location.latitude,
            longitude: location.longitude,
          ),
        )
        .toList(growable: false);
    state = PlanQueryState(
      phase: PlanQueryPhase.error,
      errorMessage: errorMessage,
      selectedCandidates: selectedCandidates,
      currentDraftSourceType: sourceType,
      currentDraftSourcePlanId: sourcePlanId,
    );
  }

  void _scheduleAutoReplan() {
    _autoReplanTimer?.cancel();
    if (state.selectedCandidates.length < 2) return;
    _autoReplanTimer = Timer(const Duration(milliseconds: 650), () {
      if (state.phase == PlanQueryPhase.searching) return;
      unawaited(requestPlanRoute());
    });
  }

  void _scheduleDraftRecompute({
    bool silent = false,
  }) {
    _autoReplanTimer?.cancel();
    final draft = state.editableDraft;
    if (draft == null || draft.placeOrder.length < 2) return;
    _autoReplanTimer = Timer(const Duration(milliseconds: 650), () {
      if (!silent && state.phase == PlanQueryPhase.searching) return;
      unawaited(recomputeRouteFromDraftWithOptions(silent: silent));
    });
  }

  Future<VroomResponse?> _resolveClassicRouteVroom({
    required TravelPlan plan,
    VroomResponse? vroomResponse,
  }) async {
    if (_hasDetailedRouteGeometry(plan: plan, vroomResponse: vroomResponse)) {
      return vroomResponse;
    }

    final activeLocations = plan.locations
        .where((location) => !location.isDeleted)
        .toList(growable: false);
    if (activeLocations.length < 2) return vroomResponse;

    final snapshot = ServerSnapshot.fromPlan(
      plan: plan,
      vroomResponse: vroomResponse,
    );
    final draft = _normalizeDraftForFixedOrder(
      EditableDraft.fromSnapshot(snapshot),
    );
    if (draft.placeOrder.length < 2) return vroomResponse;

    final placesPayload = snapshot.places
        .map(
          (p) => {
            'id': p.id,
            'name': p.name,
            'latitude': p.latitude,
            'longitude': p.longitude,
          },
        )
        .toList(growable: false);
    final dayPayload = _normalizeDailyAssignments(
      order: draft.placeOrder,
      dayAssignments: draft.dayAssignments,
    );

    final result = await _repo.routePlanningService.recomputePlan(
      planId: snapshot.planId,
      baseRevision: snapshot.revision,
      travelMode: snapshot.travelMode,
      places: placesPayload,
      order: draft.placeOrder,
      dailyAssignments: dayPayload,
      notes: {
        'global': draft.globalNote,
        'day': draft.dayNotes.map((k, v) => MapEntry('$k', v)),
        'place': draft.placeNotes,
      },
    );
    final recomputedVroom = result.vroomResponse;
    if (recomputedVroom == null) return null;
    if (!_hasDetailedRouteGeometry(
      plan: plan,
      vroomResponse: recomputedVroom,
    )) {
      return null;
    }
    return recomputedVroom;
  }

  bool _hasDetailedRouteGeometry({
    required TravelPlan plan,
    VroomResponse? vroomResponse,
  }) {
    if ((vroomResponse?.overviewGeometry ?? '').trim().isNotEmpty) {
      return true;
    }
    if (vroomResponse != null) {
      final hasVroomLegGeometry = vroomResponse.routes.any(
        (route) =>
            (route.geometry ?? '').trim().isNotEmpty ||
            route.legs.any((leg) => (leg.geometry ?? '').trim().isNotEmpty),
      );
      if (hasVroomLegGeometry) return true;
    }

    if ((plan.overviewGeometry ?? '').trim().isNotEmpty) return true;
    return plan.routes.any((route) => (route.geometry ?? '').trim().isNotEmpty);
  }

  String _resolveDraftId({
    required String? explicitDraftId,
    required String? sourceType,
  }) {
    final raw = explicitDraftId?.trim();
    if (raw != null && raw.isNotEmpty) return raw;
    final current = state.currentDraftId?.trim();
    if (current != null && current.isNotEmpty) return current;
    final source = sourceType?.trim();
    if (source == 'classic' && state.currentDraftSourcePlanId != null) {
      return 'classic:${state.currentDraftSourcePlanId}';
    }
    return _workspaceService.generateDraftId();
  }

  String _resolveSourceType({
    required String? explicitSourceType,
    required TravelPlan plan,
  }) {
    final raw = explicitSourceType?.trim();
    if (raw != null && raw.isNotEmpty) return raw;
    final current = state.currentDraftSourceType?.trim();
    if (current != null && current.isNotEmpty) return current;
    return plan.userId == 'system' ? 'classic' : 'input';
  }

  String? _resolveSourcePlanId({
    required String? explicitSourcePlanId,
    required String nextSourceType,
    required TravelPlan plan,
  }) {
    final raw = explicitSourcePlanId?.trim();
    if (raw != null && raw.isNotEmpty) return raw;
    if (nextSourceType == 'input') return plan.id;
    final current = state.currentDraftSourcePlanId?.trim();
    if (current != null && current.isNotEmpty) return current;
    return plan.id;
  }

  Future<void> _persistWorkspace() async {
    final plan = state.selectedPlan;
    final draft = state.editableDraft;
    final draftId = state.currentDraftId;
    if (plan == null || draft == null || draftId == null) return;
    await _workspaceService.saveBundle(
      draftId: draftId,
      title: plan.title,
      sourceType: state.currentDraftSourceType ?? 'input',
      sourcePlanId: state.currentDraftSourcePlanId,
      plan: plan,
      vroomResponse: state.vroomResponse,
      editorMeta: _buildEditorMeta(draft),
    );
    _ref.invalidate(recentPlanDraftsProvider);
  }

  Map<String, dynamic>? _buildEditorMeta(EditableDraft? draft) {
    if (draft == null) return null;
    return {
      'globalNote': draft.globalNote,
      'dayNotes': draft.dayNotes.map((k, v) => MapEntry('$k', v)),
      'placeNotes': draft.placeNotes,
      'isDirty': draft.isDirty,
    };
  }

  EditableDraft _mergeEditorMeta(
    EditableDraft draft,
    Map<String, dynamic> editorMeta,
  ) {
    final globalNote = '${editorMeta['globalNote'] ?? draft.globalNote}';
    final rawDayNotes = editorMeta['dayNotes'];
    final rawPlaceNotes = editorMeta['placeNotes'];

    final dayNotes = {...draft.dayNotes};
    if (rawDayNotes is Map) {
      for (final entry in rawDayNotes.entries) {
        final day = int.tryParse('${entry.key}');
        if (day == null) continue;
        final note = '${entry.value ?? ''}';
        if (note.trim().isEmpty) continue;
        dayNotes[day] = note;
      }
    }

    final placeNotes = {...draft.placeNotes};
    if (rawPlaceNotes is Map) {
      for (final entry in rawPlaceNotes.entries) {
        final placeId = '${entry.key}';
        final note = '${entry.value ?? ''}';
        if (placeId.trim().isEmpty || note.trim().isEmpty) continue;
        placeNotes[placeId] = note;
      }
    }

    return draft.copyWith(
      globalNote: globalNote,
      dayNotes: dayNotes,
      placeNotes: placeNotes,
    );
  }

  /// 将 VroomResponse 转为 DailyItinerary 列表（每辆车 = 每天）
  static List<DailyItinerary> _vroomToDailyItineraries(
    VroomResponse vroom, {
    required List<TravelLocation> locations,
  }) {
    if (vroom.dailyItineraries.isNotEmpty) {
      final nameBuckets = <String, List<String>>{};
      for (final loc in locations) {
        (nameBuckets[loc.name] ??= []).add(loc.id);
      }
      final consumed = <String, int>{};

      return vroom.dailyItineraries.map((day) {
        final ids = <String>[];
        for (final placeName in day.places) {
          final bucket = nameBuckets[placeName];
          if (bucket == null || bucket.isEmpty) continue;
          final index = consumed[placeName] ?? 0;
          if (index < bucket.length) {
            ids.add(bucket[index]);
            consumed[placeName] = index + 1;
          } else {
            ids.add(bucket.last);
          }
        }
        return DailyItinerary(
          day: day.day,
          locationIds: ids,
          routeIds: const [],
          totalDuration: (day.totalDurationHours * 60).round(),
        );
      }).toList();
    }

    return vroom.routes.map((route) {
      final jobSteps = route.steps
          .where((s) => s.type == VroomStepType.job && s.jobId != null)
          .toList();
      return DailyItinerary(
        day: route.vehicleId,
        locationIds: jobSteps.map((s) => 'loc_${s.jobId}').toList(),
        routeIds: const [],
        totalDuration: route.duration ~/ 60,
      );
    }).toList();
  }

  @override
  void dispose() {
    _autoReplanTimer?.cancel();
    super.dispose();
  }
}

final planQueryProvider =
    StateNotifierProvider<PlanQueryNotifier, PlanQueryState>((ref) {
  return PlanQueryNotifier(ref.watch(planRepositoryProvider), ref);
});
