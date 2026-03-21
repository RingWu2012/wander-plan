import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/main_scaffold.dart';
import '../../../plan/domain/models/classic_plan.dart';
import '../../../plan/domain/models/travel_plan.dart';
import '../../../home/presentation/providers/plan_query_provider.dart';
import '../providers/classic_plan_provider.dart';
import '_plan_card_style.dart';

/// 经典旅行计划详情页
class ClassicPlanDetailPage extends ConsumerWidget {
  const ClassicPlanDetailPage({super.key, required this.plan});

  final ClassicPlan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(classicPlanDetailProvider(plan));
    final displayPlan = detailAsync.valueOrNull ?? plan;
    final theme = Theme.of(context);
    final gradients = planGradientColors(displayPlan.id);
    final emoji = planEmoji(displayPlan.id);
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ── 封面 SliverAppBar ──────────────────────────────
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                displayPlan.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  shadows: [Shadow(color: Colors.black45, blurRadius: 6)],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: gradients,
                  ),
                ),
                child: Center(
                  child: Text(emoji, style: const TextStyle(fontSize: 72)),
                ),
              ),
            ),
          ),

          // ── 正文 ──────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 统计栏
                  Row(
                    children: [
                      _StatChip(
                          icon: Icons.remove_red_eye_outlined,
                          value: _formatCount(displayPlan.viewCount)),
                      const SizedBox(width: 16),
                      _LikeChip(plan: displayPlan),
                      const Spacer(),
                      _TravelModeChip(mode: displayPlan.plan.travelMode),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // 描述
                  if (displayPlan.description.isNotEmpty) ...[
                    Text('简介',
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Text(displayPlan.description,
                        style:
                            theme.textTheme.bodyMedium?.copyWith(height: 1.6)),
                    const SizedBox(height: 20),
                  ],

                  // 所有地点
                  Text('途经地点 (${displayPlan.plan.locations.length})',
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: displayPlan.plan.locations
                        .where((l) => !l.isDeleted)
                        .map((l) => _LocationChip(location: l))
                        .toList(),
                  ),
                  const SizedBox(height: 20),

                  // 每日行程
                  if (displayPlan.plan.dailyItineraries.isNotEmpty) ...[
                    Text('行程安排 (${displayPlan.plan.dailyItineraries.length}天)',
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    ...displayPlan.plan.dailyItineraries.map(
                      (day) => _DayCard(
                        day: day,
                        locations: displayPlan.plan.locations,
                      ),
                    ),
                  ],

                  // 底部安全区留白（FAB 高度 + padding）
                  SizedBox(height: 80 + bottomPad),
                ],
              ),
            ),
          ),
        ],
      ),

      // ── 使用此计划 FAB ──────────────────────────────────────
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: bottomPad > 0 ? 0 : 8),
        child: FloatingActionButton.extended(
          onPressed: () => _usePlan(context, ref, displayPlan),
          icon: const Icon(Icons.near_me_rounded),
          label: const Text('使用此计划',
              style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  void _usePlan(BuildContext context, WidgetRef ref, ClassicPlan targetPlan) {
    ref.read(planQueryProvider.notifier).loadPlan(
          targetPlan.plan,
          draftId: 'classic:${targetPlan.id}',
          sourceType: 'classic',
          sourcePlanId: targetPlan.id,
        );
    ref.read(bottomNavIndexProvider.notifier).state = 0;
    Navigator.of(context).popUntil((r) => r.isFirst);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('已加载「${targetPlan.title}」'),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 子 Widget
// ─────────────────────────────────────────────────────────────

class _StatChip extends StatelessWidget {
  const _StatChip({required this.icon, required this.value});
  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Theme.of(context).colorScheme.outline),
        const SizedBox(width: 4),
        Text(value,
            style: TextStyle(
                fontSize: 12, color: Theme.of(context).colorScheme.outline)),
      ],
    );
  }
}

class _LikeChip extends ConsumerWidget {
  const _LikeChip({required this.plan});
  final ClassicPlan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 从 provider 里读取最新 likeCount（乐观更新后会变化）
    final livePlan = ref
        .watch(classicPlanListProvider)
        .plans
        .where((p) => p.id == plan.id)
        .firstOrNull;
    final likeCount = livePlan?.likeCount ?? plan.likeCount;

    return GestureDetector(
      onTap: () => ref.read(classicPlanListProvider.notifier).likePlan(plan.id),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.favorite_border,
              size: 14, color: Theme.of(context).colorScheme.outline),
          const SizedBox(width: 4),
          Text(_formatCount(likeCount),
              style: TextStyle(
                  fontSize: 12, color: Theme.of(context).colorScheme.outline)),
        ],
      ),
    );
  }
}

class _TravelModeChip extends StatelessWidget {
  const _TravelModeChip({required this.mode});
  final String mode;

  static const _labels = {
    'relaxed': '悠闲',
    'moderate': '适中',
    'intensive': '紧凑',
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color:
            Theme.of(context).colorScheme.secondaryContainer.withOpacity(0.7),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        _labels[mode] ?? mode,
        style: TextStyle(
            fontSize: 11,
            color: Theme.of(context).colorScheme.onSecondaryContainer),
      ),
    );
  }
}

class _LocationChip extends StatelessWidget {
  const _LocationChip({required this.location});
  final TravelLocation location;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.place_outlined,
              size: 12, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 4),
          Text(location.name, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({required this.day, required this.locations});
  final DailyItinerary day;
  final List<TravelLocation> locations;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dayLocs = day.locationIds
        .map((id) => locations.where((l) => l.id == id).firstOrNull)
        .whereType<TravelLocation>()
        .toList();
    final hours = day.totalDuration ~/ 60;
    final mins = day.totalDuration % 60;
    final durationStr = hours > 0
        ? '约 ${hours}h${mins > 0 ? ' $mins min' : ''}'
        : '约 ${mins} min';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outlineVariant, width: 0.8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('第 ${day.day} 天',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold)),
                ),
                const SizedBox(width: 8),
                Text(durationStr,
                    style: TextStyle(
                        fontSize: 11, color: theme.colorScheme.outline)),
              ],
            ),
            if (dayLocs.isNotEmpty) ...[
              const SizedBox(height: 8),
              ...dayLocs.asMap().entries.map((e) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        Text('${e.key + 1}.',
                            style: TextStyle(
                                fontSize: 12,
                                color: theme.colorScheme.outline,
                                fontWeight: FontWeight.w500)),
                        const SizedBox(width: 6),
                        Text(e.value.name,
                            style: const TextStyle(fontSize: 13)),
                      ],
                    ),
                  )),
            ],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 工具函数（与卡片共用）
// ─────────────────────────────────────────────────────────────

String _formatCount(int n) {
  if (n >= 10000) return '${(n / 10000).toStringAsFixed(1)}万';
  if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}k';
  return n.toString();
}
