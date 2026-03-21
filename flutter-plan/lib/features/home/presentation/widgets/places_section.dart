import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/geo_search_service.dart';
import '../../../../core/services/pocketbase_service.dart';
import '../../../../features/plan/domain/models/travel_plan.dart';
import '../../../../features/plan_editor/domain/models/plan_editor_models.dart';
import '../../../settings/presentation/pages/settings_page.dart';
import '../pages/add_place_page.dart';
import '../providers/plan_query_provider.dart';

class PlacesSection extends ConsumerWidget {
  const PlacesSection({super.key, required this.locations});

  final List<TravelLocation> locations;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(planQueryProvider);
    final snapshot = state.serverSnapshot;
    final draft = state.editableDraft;

    if (snapshot == null || draft == null) {
      return const SizedBox.shrink();
    }

    final items = _buildPlaceItems(
      snapshot: snapshot,
      draft: draft,
      candidates: state.selectedCandidates,
    );

    return _PlacesSectionContent(
      items: items,
      dayCount: state.dayCount,
      dayCuts: state.dayCuts,
      selectedPlaceId: state.selectedPlaceId,
      activeDayIndex: state.activeDayIndex,
      isPlanning: state.phase == PlanQueryPhase.searching,
      stats: state.draftStats,
      noteValue: draft.globalNote,
      canSave: state.hasEditor,
    );
  }

  static List<_PlaceListItem> _buildPlaceItems({
    required ServerSnapshot snapshot,
    required EditableDraft draft,
    required List<GeoCandidate> candidates,
  }) {
    final candidateByIndex = <int, GeoCandidate>{};
    for (int i = 0; i < candidates.length; i++) {
      candidateByIndex[i] = candidates[i];
    }

    final items = <_PlaceListItem>[];
    final cuts = <int>{...PlanQueryPlacesHelpers.normalizedCuts(draft)};

    for (int i = 0; i < draft.placeOrder.length; i++) {
      final placeId = draft.placeOrder[i];
      final place = snapshot.placeById[placeId];
      if (place == null) continue;
      items.add(
        _PlaceListItem(
          placeId: placeId,
          name: place.name,
          candidate: candidateByIndex[i] ??
              GeoCandidate(
                name: place.name,
                latitude: place.latitude,
                longitude: place.longitude,
              ),
          index: i,
          day: PlanQueryPlacesHelpers.dayAtIndex(i, cuts),
        ),
      );
    }
    return items;
  }
}

class _PlacesSectionContent extends ConsumerStatefulWidget {
  const _PlacesSectionContent({
    required this.items,
    required this.dayCount,
    required this.dayCuts,
    required this.selectedPlaceId,
    required this.activeDayIndex,
    required this.isPlanning,
    required this.stats,
    required this.noteValue,
    required this.canSave,
  });

  final List<_PlaceListItem> items;
  final int dayCount;
  final List<int> dayCuts;
  final String? selectedPlaceId;
  final int activeDayIndex;
  final bool isPlanning;
  final DraftStats stats;
  final String noteValue;
  final bool canSave;

  @override
  ConsumerState<_PlacesSectionContent> createState() =>
      _PlacesSectionContentState();
}

class _PlacesSectionContentState extends ConsumerState<_PlacesSectionContent> {
  List<int>? _previewCuts;
  int? _draggingCutIndex;

  void _openAddPlace() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AddPlacePage()),
    );
  }

  void _selectPlace(_PlaceListItem item) {
    ref.read(planQueryProvider.notifier).selectPlace(item.placeId);
  }

  void _setActiveDay(int day) {
    ref.read(planQueryProvider.notifier).setActiveDay(day - 1);
  }

  void _changeDayCount(int delta) {
    ref.read(planQueryProvider.notifier).setDayCount(widget.dayCount + delta);
  }

  void _startDayPreview(int cutIndex) {
    setState(() {
      _draggingCutIndex = cutIndex;
      _previewCuts = List<int>.from(widget.dayCuts);
    });
  }

  void _previewDayMove(int cutIndex, int nextPosition) {
    final preview = _movedCuts(
      baseCuts: widget.dayCuts,
      cutIndex: cutIndex,
      nextPosition: nextPosition,
      placeCount: widget.items.length,
    );
    if (listEquals(preview, _previewCuts)) return;
    setState(() {
      _draggingCutIndex = cutIndex;
      _previewCuts = preview;
    });
  }

  void _commitDayMove(int cutIndex, int nextPosition) {
    _clearDayPreview();
    ref.read(planQueryProvider.notifier).moveDayCut(cutIndex, nextPosition);
  }

  void _clearDayPreview() {
    if (_previewCuts == null && _draggingCutIndex == null) return;
    setState(() {
      _previewCuts = null;
      _draggingCutIndex = null;
    });
  }

  Future<void> _savePlan() async {
    final pb = PocketBaseService.instance;
    if (pb.hasLoggedInUser) {
      final result = await ref
          .read(planQueryProvider.notifier)
          .saveCurrentPlan(syncToPocketBase: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
      return;
    }

    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('登录后可云端同步'),
        content: const Text('当前为游客模式。你可以先登录再保存，或仅保存到本地 Isar。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'local'),
            child: const Text('游客保存'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, 'login'),
            child: const Text('去登录'),
          ),
        ],
      ),
    );

    if (!mounted || choice == null) return;
    if (choice == 'login') {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const SettingsPage()),
      );
      if (!mounted) return;
      if (!PocketBaseService.instance.hasLoggedInUser) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('未检测到登录，已取消保存')),
        );
        return;
      }
      final result = await ref
          .read(planQueryProvider.notifier)
          .saveCurrentPlan(syncToPocketBase: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
      return;
    }

    final result = await ref
        .read(planQueryProvider.notifier)
        .saveCurrentPlan(syncToPocketBase: false);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.message)),
    );
  }

  void _onPlaceDismissed(_PlaceListItem item) {
    final removed =
        ref.read(planQueryProvider.notifier).removePlaceAt(item.index);
    if (removed == null || !mounted) return;

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('已删除 ${item.name}'),
          action: SnackBarAction(
            label: '撤销',
            onPressed: () {
              ref
                  .read(planQueryProvider.notifier)
                  .insertGeoCandidate(item.index, removed);
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveCuts = (_previewCuts ?? widget.dayCuts).toSet();
    final actualCuts = widget.dayCuts.toSet();

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Toolbar(
            dayCount: widget.dayCount,
            placeCount: widget.items.length,
            onDecreaseDay:
                widget.dayCount <= 1 ? null : () => _changeDayCount(-1),
            onIncreaseDay: widget.dayCount >= widget.items.length
                ? null
                : () => _changeDayCount(1),
            onAddPlace: _openAddPlace,
          ),
          const SizedBox(height: 10),
          _DraftStatsCard(stats: widget.stats),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.45),
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 360),
              child: Scrollbar(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                  children: [
                    for (int i = 0; i < widget.items.length; i++) ...[
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 230),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        child: (i == 0 || effectiveCuts.contains(i))
                            ? _DayDragTarget(
                                key: ValueKey(
                                  'day-target-$i-${PlanQueryPlacesHelpers.dayAtIndex(i, effectiveCuts)}',
                                ),
                                slotIndex: i,
                                enabled: i > 0,
                                onPreview: _previewDayMove,
                                onAccept: _commitDayMove,
                                childBuilder: (isHovering) => _DayChip(
                                  day: PlanQueryPlacesHelpers.dayAtIndex(
                                    i,
                                    effectiveCuts,
                                  ),
                                  isActive: widget.activeDayIndex ==
                                      PlanQueryPlacesHelpers.dayAtIndex(
                                            i,
                                            effectiveCuts,
                                          ) -
                                          1,
                                  isHovering: isHovering,
                                  draggableCutIndex:
                                      PlanQueryPlacesHelpers.dayAtIndex(
                                                i,
                                                effectiveCuts,
                                              ) <=
                                              1
                                          ? null
                                          : PlanQueryPlacesHelpers.dayAtIndex(
                                                i,
                                                effectiveCuts,
                                              ) -
                                              2,
                                  onTap: () => _setActiveDay(
                                    PlanQueryPlacesHelpers.dayAtIndex(
                                      i,
                                      effectiveCuts,
                                    ),
                                  ),
                                  onDragStarted: _startDayPreview,
                                  onDragCanceled: _clearDayPreview,
                                  onDragCompleted: _clearDayPreview,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      AnimatedSlide(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutCubic,
                        offset: PlanQueryPlacesHelpers.dayAtIndex(
                                  i,
                                  effectiveCuts,
                                ) !=
                                PlanQueryPlacesHelpers.dayAtIndex(
                                  i,
                                  actualCuts,
                                )
                            ? const Offset(0, -0.03)
                            : Offset.zero,
                        child: _DayDragTarget(
                          slotIndex: i,
                          enabled: i > 0,
                          onPreview: _previewDayMove,
                          onAccept: _commitDayMove,
                          childBuilder: (isHovering) => Dismissible(
                            key: ValueKey('place-${widget.items[i].placeId}'),
                            direction: DismissDirection.endToStart,
                            background: const SizedBox.shrink(),
                            secondaryBackground: const _DeleteBackground(
                              label: '删除地点',
                            ),
                            onDismissed: (_) =>
                                _onPlaceDismissed(widget.items[i]),
                            child: _PlaceTile(
                              item: widget.items[i],
                              day: PlanQueryPlacesHelpers.dayAtIndex(
                                i,
                                effectiveCuts,
                              ),
                              isPreviewing: _draggingCutIndex != null,
                              isHovering: isHovering,
                              isSelected: widget.selectedPlaceId ==
                                  widget.items[i].placeId,
                              onTap: () => _selectPlace(widget.items[i]),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          _GlobalNoteCard(
            key: ValueKey('note-${widget.noteValue.hashCode}'),
            initialValue: widget.noteValue,
            onSaved: (text) =>
                ref.read(planQueryProvider.notifier).setGlobalNote(text),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: widget.isPlanning
                  ? null
                  : (widget.canSave ? _savePlan : null),
              icon: widget.isPlanning
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined, size: 18),
              label: Text(widget.isPlanning ? '规划中…' : '保存'),
            ),
          ),
        ],
      ),
    );
  }

  List<int> _movedCuts({
    required List<int> baseCuts,
    required int cutIndex,
    required int nextPosition,
    required int placeCount,
  }) {
    if (placeCount < 2) return const [];
    final cuts = List<int>.from(baseCuts)..sort();
    if (cutIndex < 0 || cutIndex >= cuts.length) return cuts;
    final oldPos = cuts[cutIndex];
    final targetPos = nextPosition.clamp(1, placeCount - 1);
    if (oldPos == targetPos) return cuts;

    final merged = <int>[];
    for (int i = 0; i < cuts.length; i++) {
      if (i == cutIndex) continue;
      final cut = cuts[i];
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
    return merged.toSet().where((e) => e > 0 && e < placeCount).toList()
      ..sort();
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.dayCount,
    required this.placeCount,
    required this.onDecreaseDay,
    required this.onIncreaseDay,
    required this.onAddPlace,
  });

  final int dayCount;
  final int placeCount;
  final VoidCallback? onDecreaseDay;
  final VoidCallback? onIncreaseDay;
  final VoidCallback onAddPlace;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: onDecreaseDay,
                visualDensity: VisualDensity.compact,
                splashRadius: 16,
                icon: const Icon(Icons.remove_circle_outline, size: 17),
              ),
              Text(
                '$dayCount 天 · $placeCount 个地点',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              IconButton(
                onPressed: onIncreaseDay,
                visualDensity: VisualDensity.compact,
                splashRadius: 16,
                icon: const Icon(Icons.add_circle_outline, size: 17),
              ),
            ],
          ),
        ),
        const Spacer(),
        FilledButton.icon(
          onPressed: onAddPlace,
          icon: const Icon(Icons.add_location_alt_outlined, size: 18),
          label: const Text('添加地点'),
        ),
      ],
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.day,
    required this.isActive,
    required this.isHovering,
    required this.draggableCutIndex,
    required this.onTap,
    required this.onDragStarted,
    required this.onDragCanceled,
    required this.onDragCompleted,
  });

  final int day;
  final bool isActive;
  final bool isHovering;
  final int? draggableCutIndex;
  final VoidCallback onTap;
  final ValueChanged<int> onDragStarted;
  final VoidCallback onDragCanceled;
  final VoidCallback onDragCompleted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chip = _TimelineCard(
      width: 164,
      isHovering: isHovering,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      color: isActive
          ? theme.colorScheme.primaryContainer
          : theme.colorScheme.tertiaryContainer.withValues(alpha: 0.55),
      borderColor: isActive
          ? theme.colorScheme.primary
          : theme.colorScheme.tertiary.withValues(alpha: 0.6),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Row(
          children: [
            Icon(
              Icons.calendar_today_rounded,
              size: 14,
              color: isActive
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onTertiaryContainer,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Day $day',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: isActive
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onTertiaryContainer,
                ),
              ),
            ),
            if (draggableCutIndex != null)
              Icon(
                Icons.drag_indicator_rounded,
                size: 18,
                color: isActive
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onTertiaryContainer,
              ),
          ],
        ),
      ),
    );

    if (draggableCutIndex == null) return chip;

    return LongPressDraggable<int>(
      data: draggableCutIndex,
      onDragStarted: () => onDragStarted(draggableCutIndex!),
      onDraggableCanceled: (_, __) => onDragCanceled(),
      onDragCompleted: onDragCompleted,
      onDragEnd: (_) => onDragCanceled(),
      feedback: Material(
        color: Colors.transparent,
        child: Opacity(
          opacity: 0.95,
          child: chip,
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.45, child: chip),
      child: chip,
    );
  }
}

class _DayDragTarget extends StatelessWidget {
  const _DayDragTarget({
    super.key,
    required this.slotIndex,
    required this.enabled,
    required this.onPreview,
    required this.onAccept,
    required this.childBuilder,
  });

  final int slotIndex;
  final bool enabled;
  final void Function(int cutIndex, int nextPosition) onPreview;
  final void Function(int cutIndex, int nextPosition) onAccept;
  final Widget Function(bool isHovering) childBuilder;

  @override
  Widget build(BuildContext context) {
    if (!enabled) {
      return childBuilder(false);
    }

    return DragTarget<int>(
      onWillAcceptWithDetails: (_) => true,
      onMove: (details) => onPreview(details.data, slotIndex),
      onAcceptWithDetails: (details) => onAccept(details.data, slotIndex),
      builder: (context, candidateData, rejectedData) {
        return childBuilder(candidateData.isNotEmpty);
      },
    );
  }
}

class _TimelineCard extends StatelessWidget {
  const _TimelineCard({
    required this.child,
    required this.color,
    required this.borderColor,
    required this.padding,
    this.width,
    this.isHovering = false,
  });

  final Widget child;
  final Color color;
  final Color borderColor;
  final EdgeInsetsGeometry padding;
  final double? width;
  final bool isHovering;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.only(bottom: 8),
      width: width,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
        boxShadow: isHovering
            ? [
                BoxShadow(
                  color: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.16),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ]
            : const [],
      ),
      child: child,
    );
  }
}

class _PlaceTile extends StatelessWidget {
  const _PlaceTile({
    required this.item,
    required this.day,
    required this.isPreviewing,
    required this.isHovering,
    required this.isSelected,
    required this.onTap,
  });

  final _PlaceListItem item;
  final int day;
  final bool isPreviewing;
  final bool isHovering;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: _TimelineCard(
          isHovering: isHovering,
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          color: isSelected
              ? theme.colorScheme.primaryContainer.withValues(alpha: 0.85)
              : (isPreviewing
                  ? theme.colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.62,
                    )
                  : theme.colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.44,
                    )),
          borderColor: isSelected
              ? theme.colorScheme.primary
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.36),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.primary.withValues(alpha: 0.12),
                ),
                child: Text(
                  '${item.index + 1}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isSelected
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Day $day · 点击地图聚焦，左滑删除',
                      style: TextStyle(
                        fontSize: 11,
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: theme.colorScheme.outline,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.centerRight,
      decoration: BoxDecoration(
        color: Colors.red.shade500,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          const Icon(Icons.delete_outline, color: Colors.white, size: 18),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _DraftStatsCard extends StatelessWidget {
  const _DraftStatsCard({required this.stats});

  final DraftStats stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: _StatItem(
              label: '总里程',
              value: '${stats.totalDistanceKm.toStringAsFixed(1)} km',
            ),
          ),
          Expanded(
            child: _StatItem(
              label: '总时长',
              value: '${stats.totalDurationHours.toStringAsFixed(1)} h',
            ),
          ),
          if (stats.hasPlaceholder)
            Tooltip(
              message: '含本地估算路段，保存后可获取真实路线',
              child: Icon(
                Icons.info_outline,
                size: 16,
                color: theme.colorScheme.primary,
              ),
            ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Theme.of(context).colorScheme.outline,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _GlobalNoteCard extends StatefulWidget {
  const _GlobalNoteCard({
    super.key,
    required this.initialValue,
    required this.onSaved,
  });

  final String initialValue;
  final ValueChanged<String> onSaved;

  @override
  State<_GlobalNoteCard> createState() => _GlobalNoteCardState();
}

class _GlobalNoteCardState extends State<_GlobalNoteCard> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialValue);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context)
              .colorScheme
              .outlineVariant
              .withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '备注',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _controller,
            maxLines: 3,
            minLines: 2,
            decoration: const InputDecoration(
              hintText: '输入行程备注（如住宿、饮食、预算提醒）',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => widget.onSaved(_controller.text),
              child: const Text('保存备注'),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaceListItem {
  const _PlaceListItem({
    required this.placeId,
    required this.name,
    required this.candidate,
    required this.index,
    required this.day,
  });

  final String placeId;
  final String name;
  final GeoCandidate candidate;
  final int index;
  final int day;
}

class PlanQueryPlacesHelpers {
  static List<int> normalizedCuts(EditableDraft draft) {
    final order = draft.placeOrder;
    final dayAssignments = draft.dayAssignments;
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

    final missing = order.length - seen.length;
    if (counts.isEmpty) {
      counts.add(order.length);
    } else if (missing > 0) {
      counts[counts.length - 1] = counts.last + missing;
    }

    final cuts = <int>[];
    var offset = 0;
    for (int i = 0; i < counts.length - 1; i++) {
      offset += counts[i];
      if (offset > 0 && offset < order.length) {
        cuts.add(offset);
      }
    }
    return cuts;
  }

  static int dayAtIndex(int index, Set<int> cuts) {
    var day = 1;
    for (final cut in cuts.toList()..sort()) {
      if (index >= cut) {
        day++;
      } else {
        break;
      }
    }
    return day;
  }
}
