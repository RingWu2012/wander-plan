import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../settings/presentation/pages/settings_page.dart';
import '../../../feedback/presentation/pages/feedback_page.dart';
import '../providers/user_plans_provider.dart';
import '../../../home/data/repositories/plan_repository.dart';
import '../../../home/presentation/providers/plan_query_provider.dart';
import '../../../plan_editor/data/plan_workspace_service.dart';
import '../../../../core/services/route_planning_service.dart';
import '../../../../core/widgets/main_scaffold.dart';
import '../../../plan/domain/models/saved_plan_entry.dart';
import '../../../plan/domain/models/travel_plan.dart';
import '../widgets/plan_share_sheet.dart';

// ─────────────────────────────────────────────────────────────
// 帮助函数：优先使用运行时完整计划，回退到 Isar 最小版本
// ─────────────────────────────────────────────────────────────

TravelPlan _buildStoredPlan(SavedPlanEntry e) {
  final locs = e.parseLocations;
  final dailyRaw = e.parseDailyItineraries;
  return TravelPlan(
    id: e.id.toString(),
    title: e.title,
    userId: 'local',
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

/// 返回完整运行时计划（若当前已加载且 ID 匹配），否则返回最小版本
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

/// 我的页面
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plansAsync = ref.watch(userPlansProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('我的', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.feedback_outlined),
            tooltip: '反馈',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const FeedbackPage()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: '设置',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsPage()),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(userPlansProvider),
        child: CustomScrollView(
          slivers: [
            // ── 用户信息头部 ──────────────────────────────────────
            SliverToBoxAdapter(
              child: _UserHeader(plansAsync: plansAsync),
            ),
            const SliverToBoxAdapter(
              child: _RecentDraftsBlock(),
            ),
            // ── 计划列表 ─────────────────────────────────────────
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
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              ),
              data: (plans) {
                if (plans.isEmpty) return const _EmptyState();
                return SliverPadding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  sliver: SliverList.builder(
                    itemCount: plans.length,
                    itemBuilder: (ctx, i) => _PlanCard(entry: plans[i]),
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

// ─────────────────────────────────────────────────────────────
// 用户信息头部
// ─────────────────────────────────────────────────────────────

class _UserHeader extends StatelessWidget {
  const _UserHeader({required this.plansAsync});
  final AsyncValue<List<SavedPlanEntry>> plansAsync;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = plansAsync.valueOrNull?.length ?? 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: theme.colorScheme.primaryContainer,
            child: Icon(
              Icons.person,
              size: 36,
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '旅行者',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _StatChip(label: '保存路线', value: count),
                  ],
                ),
              ],
            ),
          ),
        ],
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: '$value ',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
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

// ─────────────────────────────────────────────────────────────
// 计划卡片
// ─────────────────────────────────────────────────────────────

class _PlanCard extends ConsumerWidget {
  const _PlanCard({required this.entry});
  final SavedPlanEntry entry;

  void _openPlan(BuildContext context, WidgetRef ref) {
    final queryState = ref.read(planQueryProvider);
    final plan = _resolvePlan(entry, queryState);
    final vroom = _resolveVroom(entry, queryState);
    ref.read(planQueryProvider.notifier).loadPlan(
          plan,
          vroomResponse: vroom,
          editorMeta: entry.parseEditorMeta,
          draftId: 'saved:${entry.id}',
          sourceType: 'saved',
          sourcePlanId: '${entry.id}',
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
        mapImageBytes: null, // 居对尗没有地图截图，承正可从首页传入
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
    final createdStr = entry.createdAt != null
        ? '${entry.createdAt!.year}-'
            '${entry.createdAt!.month.toString().padLeft(2, '0')}-'
            '${entry.createdAt!.day.toString().padLeft(2, '0')}'
        : '未知日期';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _openPlan(context, ref),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── 左侧信息区 ─────────────────────────────────
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.title,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '创建于 $createdStr · ${entry.locationCount} 个地点',
                      style: TextStyle(
                        fontSize: 11,
                        color: theme.colorScheme.outline,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (entry.locationNames.isNotEmpty)
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: entry.locationNames.take(5).map((name) {
                          return Chip(
                            label: Text(
                              name,
                              style: const TextStyle(fontSize: 10),
                            ),
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            padding: EdgeInsets.zero,
                            labelPadding:
                                const EdgeInsets.symmetric(horizontal: 6),
                            visualDensity: VisualDensity.compact,
                          );
                        }).toList(),
                      ),
                  ],
                ),
              ),
              // ── 右侧菜单 ────────────────────────────────────
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert),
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
                      leading: Icon(
                        Icons.delete_outline,
                        color: Colors.red,
                      ),
                      title: Text(
                        '删除',
                        style: TextStyle(color: Colors.red),
                      ),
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
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '最近编辑',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 118,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: drafts.length > 6 ? 6 : drafts.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    return SizedBox(
                      width: 248,
                      child: _DraftCard(entry: drafts[index]),
                    );
                  },
                ),
              ),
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
    final subtitle = entry.locationNames.take(3).join(' · ');

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          ref.read(planQueryProvider.notifier).loadWorkspace(entry.draftId);
          ref.read(bottomNavIndexProvider.notifier).state = 0;
        },
        child: Ink(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                theme.colorScheme.primaryContainer,
                theme.colorScheme.secondaryContainer,
              ],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: theme.colorScheme.primary.withValues(alpha: 0.4),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.history_rounded,
                    size: 16,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _draftSourceLabel(entry.sourceType),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                entry.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle.isEmpty ? '暂无地点' : subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
              const Spacer(),
              Text(
                '${entry.locationCount} 个地点',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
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

// ─────────────────────────────────────────────────────────────
// 空状态
// ─────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.map_outlined,
              size: 64,
              color: theme.colorScheme.outline.withAlpha(100),
            ),
            const SizedBox(height: 16),
            Text(
              '还没有保存的旅行计划',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              '前往首页搜索目的地，规划你的第一次旅行',
              style: TextStyle(
                fontSize: 13,
                color: theme.colorScheme.outline,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
