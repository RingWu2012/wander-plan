import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/map_snapshot_service.dart';
import '../../../../core/services/share_service.dart';
import '../../../../core/widgets/share_poster_widget.dart';
import '../../../home/data/repositories/plan_repository.dart';
import '../../../home/presentation/providers/plan_query_provider.dart';
import '../../../plan/domain/models/saved_plan_entry.dart';
import '../../../plan/domain/models/travel_plan.dart';
import '../utils/saved_plan_utils.dart';

// ─────────────────────────────────────────────────────────────
// PlanShareSheet
//
// 分享底部弹出面板，仅保留两种操作：
//   1. 邀请朋友（shared）  → 生成邀请链接，系统分享面板发送
//   2. 分享海报           → 本地渲染路线海报后系统分享
// ─────────────────────────────────────────────────────────────

class PlanShareSheet extends ConsumerStatefulWidget {
  const PlanShareSheet({
    super.key,
    required this.entry,
    required this.mapImageBytes,
    this.onVisibilityChanged,
  });

  final SavedPlanEntry entry;

  /// 已截好的地图区域 PNG（来自 home_page 的 RepaintBoundary）
  final Uint8List? mapImageBytes;

  /// 可见性发生变化后回调（用于刷新卡片状态）
  final VoidCallback? onVisibilityChanged;

  @override
  ConsumerState<PlanShareSheet> createState() => _PlanShareSheetState();
}

class _PlanShareSheetState extends ConsumerState<PlanShareSheet> {
  bool _loading = false;

  SavedPlanEntry get entry => widget.entry;

  String? get _noteSnippet {
    final queryState = ref.read(planQueryProvider);
    final livePlan = queryState.selectedPlan;
    if (livePlan != null &&
        livePlan.id == entry.id.toString() &&
        queryState.editableDraft != null) {
      return queryState.editableDraft!.globalNote;
    }
    final value = entry.parseEditorMeta?.globalNote;
    if (value == null) return null;
    return value;
  }

  /// 优先使用运行时完整计划（含 dailyItineraries），回退到 Isar 最小版本。
  /// 用于海报渲染、PocketBase 同步等需要完整数据的场景。
  TravelPlan get _plan {
    return resolveSavedPlan(entry, ref.read(planQueryProvider));
  }

  // ── 邀请朋友 ────────────────────────────────────────────────

  Future<void> _handleInvite() async {
    setState(() => _loading = true);
    try {
      final repo = ref.read(planRepositoryProvider);

      // 1. 确保已同步并设为 shared（会自动生成 shareToken）
      if (entry.visibility != 'shared') {
        await repo.updateVisibility(entry.id, 'shared');
      }

      // 2. 取最新 shareToken（updateVisibility 后 Isar 已回写）
      final allPlans = await repo.getAllPlans();
      final updated = allPlans.where((e) => e.id == entry.id).firstOrNull;
      final token = updated?.shareToken ?? entry.shareToken;
      final recordId = updated?.pbRecordId ?? entry.pbRecordId;

      if (token == null || recordId == null) {
        _showError('生成邀请链接失败，请稍后重试');
        return;
      }

      // 3. 通过系统分享面板发送邀请链接
      await ref.read(shareServiceProvider).shareInviteLink(
            plan: _plan,
            shareToken: token,
            recordId: recordId,
            noteSnippet: _noteSnippet,
          );

      widget.onVisibilityChanged?.call();
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _handleSharePoster() async {
    setState(() => _loading = true);
    try {
      final posterBytes = await _renderPoster();
      if (posterBytes == null) {
        _showError('海报生成失败，请稍后重试');
        return;
      }

      await ref.read(shareServiceProvider).sharePosterBytes(
            posterBytes,
            _plan.title,
          );
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── 海报渲染（Overlay + RepaintBoundary）──────────────────

  Future<Uint8List?> _renderPoster() async {
    final key = GlobalKey();
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return null;
    late final OverlayEntry overlayEntry;
    final plan = _plan;
    final mapImageBytes = widget.mapImageBytes ??
        await ref.read(mapSnapshotServiceProvider).captureShareMap(
              plan: plan,
              isDarkMode: Theme.of(context).brightness == Brightness.dark,
            );

    // 挂到 Overlay（Offstage 不会触发布局，用 Positioned 超出屏幕外）
    overlayEntry = OverlayEntry(
      builder: (_) => Positioned(
        left: -10000,
        top: -10000,
        child: RepaintBoundary(
          key: key,
          child: SharePosterWidget(
            plan: plan,
            mapImageBytes: mapImageBytes,
          ),
        ),
      ),
    );

    overlay.insert(overlayEntry);
    await WidgetsBinding.instance.endOfFrame;
    await WidgetsBinding.instance.endOfFrame;
    final bytes = await PosterCapture.captureWithKey(key, pixelRatio: 3.0);
    overlayEntry.remove();
    return bytes;
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // ── UI ────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mediaQuery = MediaQuery.of(context);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: mediaQuery.size.height * 0.82),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            16,
            12,
            16,
            20 + mediaQuery.viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '分享计划',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                entry.title,
                style:
                    TextStyle(fontSize: 13, color: theme.colorScheme.outline),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 16),
              if (_loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                )
              else ...[
                _ActionTile(
                  icon: Icons.group_add_outlined,
                  title: entry.visibility == 'shared' ? '重新邀请朋友' : '邀请朋友查看',
                  subtitle: '生成邀请链接，收到链接的人登录后可查看完整计划',
                  onTap: _handleInvite,
                ),
                const SizedBox(height: 8),
                _ActionTile(
                  icon: Icons.ios_share_outlined,
                  title: '分享海报',
                  subtitle: '生成路线海报，分享到微信、朋友圈、小红书',
                  onTap: _handleSharePoster,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 内部小组件
// ─────────────────────────────────────────────────────────────

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurface;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: theme.colorScheme.outlineVariant,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: color,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: theme.colorScheme.outlineVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
