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
      canEditPlaces: state.hasEditor,
      canEditDays: state.hasEditor && placeItems.length > 1,
      canSave: state.hasEditor,
      isPlanning: state.phase == PlanQueryPhase.searching,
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
    required this.canEditPlaces,
    required this.canEditDays,
    required this.canSave,
    required this.isPlanning,
  });

  final List<_PlaceItem> placeItems;
  final List<_RenderItem> renderItems;
  final int dayCount;
  final bool canEditPlaces;
  final bool canEditDays;
  final bool canSave;
  final bool isPlanning;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final helperTextColor =
        isDark ? const Color(0xFF98AEC1) : const Color(0xFF6F879F);
    final listColor = isDark
        ? const Color(0xFF122332).withValues(alpha: 0.82)
        : Colors.white.withValues(alpha: 0.72);
    final listBorder = isDark
        ? const Color(0xFF2A445A).withValues(alpha: 0.88)
        : Colors.white.withValues(alpha: 0.82);
    final listShadow = isDark
        ? Colors.black.withValues(alpha: 0.22)
        : const Color(0xFF54708B).withValues(alpha: 0.08);

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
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
              color: helperTextColor,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: listColor,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: listBorder,
              ),
              boxShadow: [
                BoxShadow(
                  color: listShadow,
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: ReorderableListView.builder(
                primary: false,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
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
                    canEdit: canEditPlaces,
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
      margin: const EdgeInsets.only(bottom: 10),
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
    required bool canEdit,
  }) {
    return Container(
      key: ValueKey('row-${item.placeId}'),
      margin: const EdgeInsets.only(bottom: 10),
      child: Dismissible(
        key: ValueKey('dismiss-${item.placeId}'),
        direction:
            canEdit ? DismissDirection.endToStart : DismissDirection.none,
        background: const SizedBox.shrink(),
        secondaryBackground: const _DeleteBackground(),
        onDismissed:
            canEdit ? (_) => _onPlaceDismissed(context, ref, item) : null,
        child: _PlaceCard(item: item),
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

    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    final controller = messenger.showSnackBar(
      SnackBar(
        content: Text('已删除 ${item.candidate.name}'),
        duration: const Duration(seconds: 3),
        action: SnackBarAction(
          label: '撤销',
          onPressed: () {
            messenger.hideCurrentSnackBar();
            ref.read(planQueryProvider.notifier).insertGeoCandidate(
                  item.index,
                  removed.candidate,
                  placeId: removed.placeId,
                  day: removed.day,
                );
          },
        ),
      ),
    );
    Future<void>.delayed(const Duration(milliseconds: 3400), () {
      controller.close();
    });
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
    final isDark = theme.brightness == Brightness.dark;
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF182A39).withValues(alpha: 0.9)
                  : Colors.white.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color:
                    isDark ? const Color(0xFF334F65) : const Color(0xFFD9E7F5),
              ),
            ),
            child: Row(
              children: [
                _SmallCapsuleButton(
                  icon: Icons.remove_rounded,
                  onTap: canDecreaseDay ? onDecreaseDay : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '行程拆分',
                        style: TextStyle(
                          color: isDark
                              ? const Color(0xFF9CB0C3)
                              : const Color(0xFF6C86A0),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$dayCount 天 · $placeCount 个地点',
                        style: TextStyle(
                          color: isDark
                              ? const Color(0xFFF0F5FA)
                              : const Color(0xFF14304A),
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                _SmallCapsuleButton(
                  icon: Icons.add_rounded,
                  onTap: canIncreaseDay ? onIncreaseDay : null,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        _ToolbarActionButton(
          icon: Icons.add_location_alt_outlined,
          label: '地点',
          onTap: onAddPlace,
          filled: false,
        ),
        const SizedBox(width: 8),
        _ToolbarActionButton(
          icon: isPlanning ? null : Icons.save_outlined,
          label: '保存',
          onTap: canSave && !isPlanning ? onSave : null,
          filled: true,
          loading: isPlanning,
        ),
      ],
    );
  }
}

class _SmallCapsuleButton extends StatelessWidget {
  const _SmallCapsuleButton({
    required this.icon,
    required this.onTap,
  });

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: enabled
                ? (isDark ? const Color(0xFF21364A) : const Color(0xFFEAF3FF))
                : (isDark ? const Color(0xFF1B2C3D) : const Color(0xFFF1F5F8)),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            icon,
            size: 17,
            color: enabled
                ? const Color(0xFF357CEC)
                : (isDark ? const Color(0xFF5E7387) : const Color(0xFF97A7B8)),
          ),
        ),
      ),
    );
  }
}

class _ToolbarActionButton extends StatelessWidget {
  const _ToolbarActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.filled,
    this.loading = false,
  });

  final IconData? icon;
  final String label;
  final VoidCallback? onTap;
  final bool filled;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = filled
        ? const Color(0xFF2F7CF6)
        : (isDark ? const Color(0xFF162839) : Colors.white);
    final foreground = filled
        ? Colors.white
        : (isDark ? const Color(0xFFE2ECF5) : const Color(0xFF27445F));
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color:
                onTap == null ? background.withValues(alpha: 0.55) : background,
            borderRadius: BorderRadius.circular(18),
            border: filled
                ? null
                : Border.all(
                    color: isDark
                        ? const Color(0xFF314B62)
                        : const Color(0xFFD8E6F5),
                  ),
            boxShadow: filled
                ? [
                    BoxShadow(
                      color: const Color(0xFF2F7CF6).withValues(alpha: 0.24),
                      blurRadius: 14,
                      offset: const Offset(0, 7),
                    ),
                  ]
                : null,
          ),
          child: loading
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: foreground,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 17, color: foreground),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      label,
                      style: TextStyle(
                        color: foreground,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
        ),
      ),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1D3245) : const Color(0xFFEAF3FF),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isDark ? const Color(0xFF486985) : const Color(0xFFBDD8FB),
        ),
        boxShadow: canDrag
            ? [
                BoxShadow(
                  color: (isDark
                          ? const Color(0xFF4F8FE5)
                          : const Color(0xFF62A2FF))
                      .withValues(alpha: isDark ? 0.12 : 0.18),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ]
            : const [],
      ),
      child: IconTheme(
        data: const IconThemeData(color: Color(0xFF3179ED)),
        child: child,
      ),
    );
  }
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({required this.item});

  final _PlaceItem item;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      child: Ink(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: BoxDecoration(
          color: isDark
              ? const Color(0xFF162838).withValues(alpha: 0.94)
              : Colors.white.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark ? const Color(0xFF324C61) : const Color(0xFFE0EAF5),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF64B4FF), Color(0xFF2E7CF6)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF377EF0).withValues(alpha: 0.22),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Text(
                '${item.index + 1}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                item.candidate.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: isDark
                          ? const Color(0xFFF2F7FC)
                          : const Color(0xFF17314B),
                    ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color:
                    isDark ? const Color(0xFF22384B) : const Color(0xFFF2F7FC),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'Stop ${item.index + 1}',
                style: TextStyle(
                  color: isDark
                      ? const Color(0xFFA8BACB)
                      : const Color(0xFF617A93),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF432428) : const Color(0xFFFFE4E1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Icon(
        Icons.delete_outline,
        color: isDark ? const Color(0xFFFF8C84) : const Color(0xFFC7483B),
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
