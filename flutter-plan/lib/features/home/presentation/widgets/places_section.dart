import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/geo_search_service.dart';
import '../../../../core/services/pocketbase_service.dart';
import '../../../settings/presentation/pages/settings_page.dart';
import '../pages/add_place_page.dart';
import '../providers/plan_query_provider.dart';

class PlacesSection extends ConsumerWidget {
  const PlacesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(planQueryProvider);
    final candidates = state.selectedCandidates;
    if (candidates.isEmpty) return const SizedBox.shrink();

    final placeItems = <_PlaceItem>[];
    final draft = state.editableDraft;
    final order = draft?.placeOrder ?? const <String>[];
    final cuts = state.dayCuts.toSet();

    for (int i = 0; i < candidates.length; i++) {
      final fallbackId = 'candidate_${i + 1}';
      final placeId = i < order.length ? order[i] : fallbackId;
      placeItems.add(
        _PlaceItem(
          placeId: placeId,
          candidate: candidates[i],
          index: i,
        ),
      );
    }

    final renderItems = <_RenderItem>[];
    for (int i = 0; i < placeItems.length; i++) {
      if (i == 0 || cuts.contains(i)) {
        renderItems.add(
          _RenderItem.day(
            key: 'day-${_dayAtIndex(i, cuts)}-$i',
            day: _dayAtIndex(i, cuts),
          ),
        );
      }
      final item = placeItems[i];
      renderItems.add(
        _RenderItem.place(
          key: 'place-${item.placeId}',
          item: item,
        ),
      );
    }

    return _PlacesSectionContent(
      placeItems: placeItems,
      renderItems: renderItems,
      dayCount: state.dayCount,
      canEditDays: state.hasEditor && placeItems.length > 1,
      canSave: state.hasEditor,
      isPlanning: state.phase == PlanQueryPhase.searching,
      selectedPlaceId: state.selectedPlaceId,
    );
  }

  static int _dayAtIndex(int index, Set<int> cuts) {
    var day = 1;
    for (final cut in cuts) {
      if (cut <= index) day += 1;
    }
    return day;
  }
}

class _PlacesSectionContent extends ConsumerWidget {
  const _PlacesSectionContent({
    required this.placeItems,
    required this.renderItems,
    required this.dayCount,
    required this.canEditDays,
    required this.canSave,
    required this.isPlanning,
    required this.selectedPlaceId,
  });

  final List<_PlaceItem> placeItems;
  final List<_RenderItem> renderItems;
  final int dayCount;
  final bool canEditDays;
  final bool canSave;
  final bool isPlanning;
  final String? selectedPlaceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final listHeight = math.min(
      420.0,
      math.max(124.0, renderItems.length * 72.0),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Toolbar(
            dayCount: dayCount,
            placeCount: placeItems.length,
            canDecreaseDay: canEditDays && dayCount > 1,
            canIncreaseDay: canEditDays && dayCount < placeItems.length,
            isPlanning: isPlanning,
            canSave: canSave,
            onDecreaseDay: () =>
                ref.read(planQueryProvider.notifier).setDayCount(dayCount - 1),
            onIncreaseDay: () =>
                ref.read(planQueryProvider.notifier).setDayCount(dayCount + 1),
            onAddPlace: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AddPlacePage()),
            ),
            onSave: () => _savePlan(context, ref),
          ),
          const SizedBox(height: 10),
          Text(
            canEditDays ? '长按 Day 标签拖动到下一个地点，调整每天的分界位置' : '地点列表',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.outline,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: SizedBox(
              height: listHeight,
              child: ReorderableListView.builder(
                buildDefaultDragHandles: false,
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                itemCount: renderItems.length,
                proxyDecorator: (child, index, animation) {
                  return Material(
                    color: Colors.transparent,
                    child: FadeTransition(
                      opacity: animation.drive(
                        Tween<double>(begin: 0.92, end: 1.0),
                      ),
                      child: child,
                    ),
                  );
                },
                onReorder: canEditDays
                    ? (oldIndex, newIndex) => _onReorderDays(
                          ref,
                          oldIndex: oldIndex,
                          newIndex: newIndex,
                        )
                    : (_, __) {},
                itemBuilder: (context, index) {
                  final renderItem = renderItems[index];
                  if (renderItem.kind == _RenderKind.day) {
                    return _buildDayItem(
                      context,
                      renderItem,
                      canDrag: canEditDays && renderItem.day! > 1,
                    );
                  }
                  return _buildPlaceItem(
                    context,
                    ref,
                    renderItem.item!,
                    isSelected: selectedPlaceId == renderItem.item!.placeId,
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayItem(
    BuildContext context,
    _RenderItem renderItem, {
    required bool canDrag,
  }) {
    final theme = Theme.of(context);
    final chip = Container(
      key: ValueKey(renderItem.key),
      margin: const EdgeInsets.only(bottom: 8),
      child: _DayPill(
        day: renderItem.day!,
        canDrag: canDrag,
        child: Row(
          children: [
            const Icon(Icons.calendar_today_rounded, size: 14),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Day ${renderItem.day}',
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
            if (canDrag)
              Icon(
                Icons.drag_indicator_rounded,
                size: 18,
                color: theme.colorScheme.primary,
              ),
          ],
        ),
      ),
    );

    if (!canDrag) return chip;

    return ReorderableDelayedDragStartListener(
      key: ValueKey('drag-${renderItem.key}'),
      index: renderItems.indexOf(renderItem),
      child: chip,
    );
  }

  Widget _buildPlaceItem(
    BuildContext context,
    WidgetRef ref,
    _PlaceItem item, {
    required bool isSelected,
  }) {
    return Container(
      key: ValueKey('row-${item.placeId}'),
      margin: const EdgeInsets.only(bottom: 8),
      child: Dismissible(
        key: ValueKey('dismiss-${item.placeId}'),
        direction: DismissDirection.endToStart,
        background: const SizedBox.shrink(),
        secondaryBackground: const _DeleteBackground(),
        onDismissed: (_) => _onPlaceDismissed(context, ref, item),
        child: _PlaceCard(
          item: item,
          isSelected: isSelected,
          onTap: () =>
              ref.read(planQueryProvider.notifier).selectPlace(item.placeId),
        ),
      ),
    );
  }

  void _onReorderDays(
    WidgetRef ref, {
    required int oldIndex,
    required int newIndex,
  }) {
    if (oldIndex < 0 || oldIndex >= renderItems.length) return;
    if (newIndex > oldIndex) newIndex -= 1;
    if (newIndex < 0 || newIndex >= renderItems.length) return;

    final dragged = renderItems[oldIndex];
    if (dragged.kind != _RenderKind.day || (dragged.day ?? 1) <= 1) return;

    final reordered = List<_RenderItem>.from(renderItems);
    final moved = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, moved);

    final nextCuts = _extractCuts(reordered, placeItems.length);
    ref.read(planQueryProvider.notifier).setDayCuts(nextCuts);
  }

  List<int> _extractCuts(List<_RenderItem> items, int placeCount) {
    if (placeCount < 2) return const [];

    final cuts = <int>[];
    var seenPlaces = 0;
    for (final item in items) {
      if (item.kind == _RenderKind.place) {
        seenPlaces += 1;
        continue;
      }
      final day = item.day ?? 1;
      if (day <= 1) continue;
      if (seenPlaces > 0 && seenPlaces < placeCount) {
        cuts.add(seenPlaces);
      }
    }
    return cuts.toSet().toList()..sort();
  }

  void _onPlaceDismissed(
    BuildContext context,
    WidgetRef ref,
    _PlaceItem item,
  ) {
    final removed =
        ref.read(planQueryProvider.notifier).removePlaceAt(item.index);
    if (removed == null) return;

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('已删除 ${item.candidate.name}'),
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

  Future<void> _savePlan(BuildContext context, WidgetRef ref) async {
    final pb = PocketBaseService.instance;
    if (pb.hasLoggedInUser) {
      final result = await ref
          .read(planQueryProvider.notifier)
          .saveCurrentPlan(syncToPocketBase: true);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
      return;
    }

    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('登录后可云端同步'),
        content: const Text('当前为游客模式。你可以先登录再保存，或仅保存到本地。'),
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

    if (!context.mounted || choice == null) return;
    if (choice == 'login') {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const SettingsPage()),
      );
      if (!context.mounted) return;
      if (!PocketBaseService.instance.hasLoggedInUser) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('未检测到登录，已取消保存')),
        );
        return;
      }
      final result = await ref
          .read(planQueryProvider.notifier)
          .saveCurrentPlan(syncToPocketBase: true);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
      return;
    }

    final result = await ref
        .read(planQueryProvider.notifier)
        .saveCurrentPlan(syncToPocketBase: false);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.message)),
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.dayCount,
    required this.placeCount,
    required this.canDecreaseDay,
    required this.canIncreaseDay,
    required this.isPlanning,
    required this.canSave,
    required this.onDecreaseDay,
    required this.onIncreaseDay,
    required this.onAddPlace,
    required this.onSave,
  });

  final int dayCount;
  final int placeCount;
  final bool canDecreaseDay;
  final bool canIncreaseDay;
  final bool isPlanning;
  final bool canSave;
  final VoidCallback onDecreaseDay;
  final VoidCallback onIncreaseDay;
  final VoidCallback onAddPlace;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                onPressed: canDecreaseDay ? onDecreaseDay : null,
                visualDensity: VisualDensity.compact,
                splashRadius: 18,
                icon: const Icon(Icons.remove_circle_outline, size: 18),
              ),
              Text(
                '$dayCount 天 · $placeCount 个地点',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              IconButton(
                onPressed: canIncreaseDay ? onIncreaseDay : null,
                visualDensity: VisualDensity.compact,
                splashRadius: 18,
                icon: const Icon(Icons.add_circle_outline, size: 18),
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
        const SizedBox(width: 8),
        IconButton.filledTonal(
          onPressed: canSave && !isPlanning ? onSave : null,
          icon: isPlanning
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save_outlined),
        ),
      ],
    );
  }
}

class _DayPill extends StatelessWidget {
  const _DayPill({
    required this.day,
    required this.canDrag,
    required this.child,
  });

  final int day;
  final bool canDrag;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.75),
        ),
        boxShadow: canDrag
            ? [
                BoxShadow(
                  color: theme.colorScheme.primary.withValues(alpha: 0.14),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ]
            : const [],
      ),
      child: IconTheme(
        data: IconThemeData(color: theme.colorScheme.primary),
        child: child,
      ),
    );
  }
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  final _PlaceItem item;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          decoration: BoxDecoration(
            color: isSelected
                ? theme.colorScheme.primaryContainer.withValues(alpha: 0.92)
                : theme.colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.42,
                  ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${item.index + 1}',
                  style: TextStyle(
                    color: isSelected
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.candidate.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${item.candidate.latitude.toStringAsFixed(4)}, ${item.candidate.longitude.toStringAsFixed(4)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.outline,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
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
  const _DeleteBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(
        Icons.delete_outline,
        color: Theme.of(context).colorScheme.onErrorContainer,
      ),
    );
  }
}

class _PlaceItem {
  const _PlaceItem({
    required this.placeId,
    required this.candidate,
    required this.index,
  });

  final String placeId;
  final GeoCandidate candidate;
  final int index;
}

enum _RenderKind { day, place }

class _RenderItem {
  const _RenderItem._({
    required this.kind,
    required this.key,
    this.day,
    this.item,
  });

  const _RenderItem.day({
    required String key,
    required int day,
  }) : this._(
          kind: _RenderKind.day,
          key: key,
          day: day,
        );

  const _RenderItem.place({
    required String key,
    required _PlaceItem item,
  }) : this._(
          kind: _RenderKind.place,
          key: key,
          item: item,
        );

  final _RenderKind kind;
  final String key;
  final int? day;
  final _PlaceItem? item;
}
