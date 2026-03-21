import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../plan_editor/data/plan_workspace_service.dart';
import '../providers/plan_query_provider.dart';

class RecentDraftsSection extends ConsumerWidget {
  const RecentDraftsSection({
    super.key,
    required this.compact,
  });

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draftsAsync = ref.watch(recentPlanDraftsProvider);
    final currentDraftId = ref.watch(planQueryProvider).currentDraftId;

    return draftsAsync.when(
      loading: () => compact ? const SizedBox.shrink() : const _LoadingCard(),
      error: (_, __) => const SizedBox.shrink(),
      data: (drafts) {
        if (drafts.isEmpty) return const SizedBox.shrink();
        return compact
            ? _CompactRecentDrafts(
                drafts: drafts,
                currentDraftId: currentDraftId,
              )
            : _FullRecentDrafts(
                drafts: drafts,
                currentDraftId: currentDraftId,
              );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            Icons.history_rounded,
            size: 15,
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '最近编辑',
          style: (compact
                  ? theme.textTheme.labelLarge
                  : theme.textTheme.titleSmall)
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}

class _FullRecentDrafts extends StatelessWidget {
  const _FullRecentDrafts({
    required this.drafts,
    required this.currentDraftId,
  });

  final List<PlanWorkspaceEntry> drafts;
  final String? currentDraftId;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(compact: false),
          const SizedBox(height: 8),
          ...drafts.take(4).map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _DraftCard(
                    entry: entry,
                    isActive: entry.draftId == currentDraftId,
                    compact: false,
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _CompactRecentDrafts extends StatelessWidget {
  const _CompactRecentDrafts({
    required this.drafts,
    required this.currentDraftId,
  });

  final List<PlanWorkspaceEntry> drafts;
  final String? currentDraftId;

  @override
  Widget build(BuildContext context) {
    final visibleCount = drafts.length > 6 ? 6 : drafts.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(compact: true),
          const SizedBox(height: 8),
          SizedBox(
            height: 108,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemBuilder: (context, index) {
                final entry = drafts[index];
                return SizedBox(
                  width: 246,
                  child: _DraftCard(
                    entry: entry,
                    isActive: entry.draftId == currentDraftId,
                    compact: true,
                  ),
                );
              },
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemCount: visibleCount,
            ),
          ),
        ],
      ),
    );
  }
}

class _DraftCard extends ConsumerWidget {
  const _DraftCard({
    required this.entry,
    required this.isActive,
    required this.compact,
  });

  final PlanWorkspaceEntry entry;
  final bool isActive;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final subtitle = entry.locationNames.take(3).join(' · ');

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () =>
            ref.read(planQueryProvider.notifier).loadWorkspace(entry.draftId),
        child: Ink(
          padding: EdgeInsets.fromLTRB(
            compact ? 12 : 14,
            compact ? 10 : 12,
            compact ? 12 : 14,
            compact ? 10 : 12,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isActive
                  ? [
                      theme.colorScheme.primaryContainer,
                      theme.colorScheme.secondaryContainer,
                    ]
                  : [
                      theme.colorScheme.surface,
                      theme.colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.42),
                    ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isActive
                  ? theme.colorScheme.primary.withValues(alpha: 0.85)
                  : theme.colorScheme.outlineVariant.withValues(alpha: 0.45),
            ),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: theme.colorScheme.primary.withValues(alpha: 0.14),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : const [],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _SourceBadge(sourceType: entry.sourceType),
                  const Spacer(),
                  Text(
                    _formatRelative(entry.updatedAt),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.outline,
                      fontWeight: FontWeight.w600,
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
                maxLines: compact ? 1 : 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${entry.locationCount} 个地点',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatRelative(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    if (diff.inMinutes < 1) return '刚刚';
    if (diff.inHours < 1) return '${diff.inMinutes} 分钟前';
    if (diff.inDays < 1) return '${diff.inHours} 小时前';
    if (diff.inDays < 7) return '${diff.inDays} 天前';
    final month = time.month.toString().padLeft(2, '0');
    final day = time.day.toString().padLeft(2, '0');
    return '$month-$day';
  }
}

class _SourceBadge extends StatelessWidget {
  const _SourceBadge({required this.sourceType});

  final String sourceType;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = switch (sourceType) {
      'classic' => '经典',
      'saved' => '已保存',
      'shared' => '分享',
      _ => '草稿',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSecondaryContainer,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(12, 6, 12, 0),
      child: LinearProgressIndicator(minHeight: 2),
    );
  }
}
