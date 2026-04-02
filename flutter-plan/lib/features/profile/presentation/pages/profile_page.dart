import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/route_planning_service.dart';
import '../../../../core/widgets/main_scaffold.dart';
import '../../../feedback/presentation/pages/feedback_page.dart';
import '../../../home/data/repositories/plan_repository.dart';
import '../../../home/presentation/providers/plan_query_provider.dart';
import '../../../plan/domain/models/plan_handle.dart';
import '../../../plan/domain/models/saved_plan_entry.dart';
import '../../../plan/domain/models/travel_plan.dart';
import '../../../plan_editor/data/plan_workspace_service.dart';
import '../../../plan_editor/domain/models/plan_editor_models.dart';
import '../../../settings/presentation/pages/settings_page.dart';
import '../providers/user_plans_provider.dart';
import '../widgets/plan_share_sheet.dart';

TravelPlan _buildStoredPlan(SavedPlanEntry e) {
  final locs = e.parseLocations;
  final dailyRaw = e.parseDailyItineraries;
  final vroom = _buildStoredVroom(e);
  return TravelPlan(
    id: e.id.toString(),
    title: e.title,
    userId: 'local',
    routeType: vroom?.routeType,
    locations: locs.asMap().entries.map((ev) {
      final m = ev.value;
      return TravelLocation(
        id: '${m['id'] ?? 'loc_${ev.key + 1}'}',
        name: m['name'] as String? ?? '',
        latitude: (m['lat'] as num?)?.toDouble() ??
            (m['latitude'] as num?)?.toDouble() ??
            0.0,
        longitude: (m['lon'] as num?)?.toDouble() ??
            (m['longitude'] as num?)?.toDouble() ??
            0.0,
        isDeleted: m['isDeleted'] == true,
        order: (m['order'] as num?)?.toInt(),
      );
    }).toList(),
    routes: [],
    dailyItineraries: dailyRaw
        .map((e) => DailyItinerary.fromJson(Map<String, dynamic>.from(e)))
        .toList(growable: false),
  );
}

VroomResponse? _buildStoredVroom(SavedPlanEntry e) {
  try {
    final bundle = e.parseRoutesBundle;
    final raw = bundle['vroom'];
    if (raw is Map<String, dynamic>) {
      return VroomResponse.fromJson(raw);
    }
    if (raw is Map) {
      return VroomResponse.fromJson(Map<String, dynamic>.from(raw));
    }
    return null;
  } catch (_) {
    return null;
  }
}

TravelPlan _resolvePlan(SavedPlanEntry e, PlanQueryState queryState) {
  final live = queryState.selectedPlan;
  if (live != null && live.id == e.id.toString()) return live;
  return _buildStoredPlan(e);
}

VroomResponse? _resolveVroom(SavedPlanEntry e, PlanQueryState queryState) {
  final livePlan = queryState.selectedPlan;
  if (livePlan != null && livePlan.id == e.id.toString()) {
    return queryState.vroomResponse;
  }
  return _buildStoredVroom(e);
}

PlanEditorMeta? _savedPlanEditorMeta(SavedPlanEntry entry) {
  final meta = entry.parseEditorMeta;
  if (meta == null) return null;
  return meta.copyWith(isDirty: false);
}

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plansAsync = ref.watch(userPlansProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF07131F) : const Color(0xFFF2F7FC),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(userPlansProvider),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: _ProfileTopBar(),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: _UserHeader(plansAsync: plansAsync),
            ),
            const SliverToBoxAdapter(
              child: _RecentDraftsBlock(),
            ),
            plansAsync.when(
              loading: () => const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Text(
                    '加载失败：$e',
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              ),
              data: (plans) {
                if (plans.isEmpty) return const _EmptyState();
                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                  sliver: SliverMainAxisGroup(
                    slivers: [
                      const SliverToBoxAdapter(
                        child: _ProfileSectionHeader(
                          title: '已保存计划',
                        ),
                      ),
                      SliverList.builder(
                        itemCount: plans.length,
                        itemBuilder: (ctx, i) => _PlanCard(entry: plans[i]),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileTopBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '我的',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        _TopBarAction(
          icon: Icons.feedback_outlined,
          tooltip: '反馈',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const FeedbackPage()),
          ),
        ),
        const SizedBox(width: 10),
        _TopBarAction(
          icon: Icons.settings_outlined,
          tooltip: '设置',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const SettingsPage()),
          ),
        ),
      ],
    );
  }
}

class _TopBarAction extends StatelessWidget {
  const _TopBarAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Ink(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF132433).withValues(alpha: 0.9)
                  : Colors.white.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color:
                    isDark ? const Color(0xFF2D475E) : const Color(0xFFD9E7F5),
              ),
            ),
            child: Icon(
              icon,
              size: 20,
              color: isDark ? const Color(0xFFF1F6FB) : const Color(0xFF183650),
            ),
          ),
        ),
      ),
    );
  }
}

class _UserHeader extends StatelessWidget {
  const _UserHeader({required this.plansAsync});

  final AsyncValue<List<SavedPlanEntry>> plansAsync;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final count = plansAsync.valueOrNull?.length ?? 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [Color(0xFF102131), Color(0xFF163754)]
                : const [Color(0xFFF8FBFF), Color(0xFFE6F0FB)],
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: isDark ? const Color(0xFF2B465D) : const Color(0xFFD8E6F4),
          ),
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? Colors.black.withValues(alpha: 0.24)
                  : const Color(0xFF48709A).withValues(alpha: 0.12),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6BBCFF), Color(0xFF2E7CF6)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF2E7CF6).withValues(alpha: 0.22),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: Colors.white,
                    size: 34,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '旅行者',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: isDark
                              ? const Color(0xFFF3F7FB)
                              : const Color(0xFF17324D),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _StatChip(label: '保存路线', value: count)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF162838).withValues(alpha: 0.9)
            : Colors.white.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF304A61) : const Color(0xFFD8E6F4),
        ),
      ),
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: '$value ',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: theme.colorScheme.primary,
              ),
            ),
            TextSpan(
              text: label,
              style: TextStyle(
                fontSize: 12,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileSectionHeader extends StatelessWidget {
  const _ProfileSectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _PlanCard extends ConsumerWidget {
  const _PlanCard({required this.entry});

  final SavedPlanEntry entry;

  void _openPlan(BuildContext context, WidgetRef ref) {
    final queryState = ref.read(planQueryProvider);
    final plan = _resolvePlan(entry, queryState);
    final vroom = _resolveVroom(entry, queryState);
    unawaited(
      ref.read(planQueryProvider.notifier).loadPlan(
            plan,
            vroomResponse: vroom,
            editorMeta: _savedPlanEditorMeta(entry),
            handle: PlanHandle(
              draftId: 'saved:${entry.id}',
              origin: PlanOrigin.saved,
              sourcePlanId: '${entry.id}',
              savedPlanId: entry.id,
            ),
          ),
    );
    ref.read(bottomNavIndexProvider.notifier).state = 0;
  }

  Future<void> _sharePlan(BuildContext context, WidgetRef ref) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => PlanShareSheet(
        entry: entry,
        mapImageBytes: null,
        onVisibilityChanged: () => ref.invalidate(userPlansProvider),
      ),
    );
  }

  Future<void> _deletePlan(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除计划'),
        content: Text('确定删除「${entry.title}」吗？此操作不可撤销。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirm != true || !context.mounted) return;
    await ref.read(planRepositoryProvider).deleteUserPlan(entry.id);
    ref.invalidate(userPlansProvider);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('已删除'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final createdStr = entry.createdAt != null
        ? '${entry.createdAt!.year}-'
            '${entry.createdAt!.month.toString().padLeft(2, '0')}-'
            '${entry.createdAt!.day.toString().padLeft(2, '0')}'
        : '未知日期';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => _openPlan(context, ref),
          child: Ink(
            padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF122333).withValues(alpha: 0.94)
                  : Colors.white.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color:
                    isDark ? const Color(0xFF2D475E) : const Color(0xFFDCE8F5),
              ),
              boxShadow: [
                BoxShadow(
                  color: isDark
                      ? Colors.black.withValues(alpha: 0.18)
                      : const Color(0xFF4E6F92).withValues(alpha: 0.08),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF67B7FF), Color(0xFF2E7CF6)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.route_rounded, color: Colors.white),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '创建于 $createdStr · ${entry.locationCount} 个地点',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (entry.locationNames.isNotEmpty)
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: entry.locationNames.take(5).map((name) {
                            return _LocationTag(name: name);
                          }).toList(),
                        ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  icon: Icon(
                    Icons.more_horiz_rounded,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  onSelected: (value) {
                    if (value == 'edit') _openPlan(context, ref);
                    if (value == 'share') _sharePlan(context, ref);
                    if (value == 'delete') _deletePlan(context, ref);
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: ListTile(
                        leading: Icon(Icons.edit_outlined),
                        title: Text('编辑'),
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    PopupMenuItem(
                      value: 'share',
                      child: ListTile(
                        leading: Icon(Icons.share_outlined),
                        title: Text('分享'),
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: ListTile(
                        leading: Icon(Icons.delete_outline, color: Colors.red),
                        title: Text('删除', style: TextStyle(color: Colors.red)),
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LocationTag extends StatelessWidget {
  const _LocationTag({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1B3042) : const Color(0xFFF2F7FC),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isDark ? const Color(0xFF355067) : const Color(0xFFDDE9F5),
        ),
      ),
      child: Text(
        name,
        style: theme.textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: isDark ? const Color(0xFFD5E2EE) : const Color(0xFF35526E),
        ),
      ),
    );
  }
}

class _RecentDraftsBlock extends ConsumerWidget {
  const _RecentDraftsBlock();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draftsAsync = ref.watch(recentPlanDraftsProvider);
    return draftsAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (drafts) {
        if (drafts.isEmpty) return const SizedBox.shrink();
        final latestDraft = drafts.first;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _ProfileSectionHeader(
                title: '最近编辑',
              ),
              _DraftCard(entry: latestDraft),
            ],
          ),
        );
      },
    );
  }
}

class _DraftCard extends ConsumerWidget {
  const _DraftCard({required this.entry});

  final PlanWorkspaceEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final subtitle = entry.locationNames.take(3).join(' · ');

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () {
          ref.read(planQueryProvider.notifier).loadWorkspace(entry.draftId);
          ref.read(bottomNavIndexProvider.notifier).state = 0;
        },
        child: Ink(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? const [Color(0xFF112232), Color(0xFF1A3B58)]
                  : const [Color(0xFFF8FBFF), Color(0xFFE3F0FF)],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: isDark ? const Color(0xFF31506A) : const Color(0xFFD7E6F5),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.history_rounded,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _draftSourceLabel(entry.sourceType),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                entry.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle.isEmpty ? '暂无地点' : subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${entry.locationCount} 个地点',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _draftSourceLabel(String type) {
    switch (type) {
      case 'classic':
        return '经典计划';
      case 'saved':
        return '已保存计划';
      case 'shared':
        return '共享计划';
      default:
        return '最近编辑';
    }
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF122333).withValues(alpha: 0.94)
                : Colors.white.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: isDark ? const Color(0xFF2D475E) : const Color(0xFFDCE8F5),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Icon(
                  Icons.map_outlined,
                  size: 34,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                '还没有保存的旅行计划',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
