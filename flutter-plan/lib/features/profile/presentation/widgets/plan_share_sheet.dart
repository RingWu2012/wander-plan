import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/map_snapshot_service.dart';
import '../../../../core/services/pocketbase_service.dart';
import '../../../../core/services/share_service.dart';
import '../../../../core/widgets/share_poster_widget.dart';
import '../../../home/data/repositories/plan_repository.dart';
import '../../../home/presentation/providers/plan_query_provider.dart';
import '../../../plan/domain/models/saved_plan_entry.dart';
import '../../../plan/domain/models/travel_plan.dart';

// ─────────────────────────────────────────────────────────────
// PlanShareSheet
//
// 分享底部弹出面板，包含三种操作：
//   1. 邀请朋友（shared）  → 生成邀请链接，系统分享面板发送
//   2. 发布到广场（public）→ 二次确认 → 渲染海报图 → 系统分享
//   3. 取消公开 / 管理分享 → 改为 private 或管理成员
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
    final live = ref.read(planQueryProvider).selectedPlan;
    if (live != null && live.id == entry.id.toString()) return live;

    // 回退：从 Isar 持久化数据重建（含 dailyItineraries）
    final locs = entry.parseLocations;
    final dailyRaw = entry.parseDailyItineraries;
    final bundle = entry.parseRoutesBundle;
    final vroom = bundle['vroom'] is Map<String, dynamic>
        ? bundle['vroom'] as Map<String, dynamic>
        : bundle['vroom'] is Map
            ? Map<String, dynamic>.from(bundle['vroom'] as Map)
            : null;
    final orderedPlaceIds = _readStringList(vroom?['order']);
    final overviewGeometry = _readTrimmedString(vroom?['overviewGeometry']);
    return TravelPlan(
      id: entry.id.toString(),
      title: entry.title,
      userId: 'local',
      routeType: vroom?['routeType'] as String?,
      orderedPlaceIds: orderedPlaceIds,
      overviewGeometry: overviewGeometry,
      locations: locs.asMap().entries.map((e) {
        final m = e.value;
        return TravelLocation(
          id: '${m['id'] ?? 'loc_${e.key + 1}'}',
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

  List<String> _readStringList(Object? raw) {
    if (raw is! List) return const [];
    return raw
        .map((value) => '$value'.trim())
        .where((value) => value.isNotEmpty)
        .toList(growable: false);
  }

  String? _readTrimmedString(Object? raw) {
    if (raw is! String) return null;
    final value = raw.trim();
    return value.isEmpty ? null : value;
  }

  Future<_PreparedPoster?> _preparePosterForShare() async {
    final repo = ref.read(planRepositoryProvider);

    await repo.updateVisibility(entry.id, 'public');

    final allPlans = await repo.getAllPlans();
    final updated = allPlans.where((e) => e.id == entry.id).firstOrNull;
    final recordId = updated?.pbRecordId ?? entry.pbRecordId;
    if (recordId == null) {
      _showError('发布失败，请稍后重试');
      return null;
    }

    final qrData = PocketBaseService.instance.buildPublicLink(recordId);
    final posterBytes = await _renderPoster(qrData: qrData);
    if (posterBytes == null) {
      _showError('海报生成失败，请稍后重试');
      return null;
    }

    await PocketBaseService.instance.uploadCoverImage(recordId, posterBytes);
    widget.onVisibilityChanged?.call();
    return _PreparedPoster(
      bytes: posterBytes,
    );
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

  // ── 发布到广场 ──────────────────────────────────────────────

  Future<void> _handlePublish() async {
    // 二次确认
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('发布到广场'),
        content: const Text(
          '公开后，任何人都能看到这份计划的路线和行程摘要。\n\n'
          '你的出行日期等敏感信息不会对外展示。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('确认发布'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _loading = true);
    try {
      final prepared = await _preparePosterForShare();
      if (prepared == null) return;

      await ref.read(shareServiceProvider).sharePosterBytes(
            prepared.bytes,
            _plan.title,
          );

      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _handleSavePoster() async {
    setState(() => _loading = true);
    try {
      final prepared = await _preparePosterForShare();
      if (prepared == null) return;

      final saved =
          await ref.read(shareServiceProvider).savePosterBytesToGallery(
                prepared.bytes,
                _plan.title,
              );
      if (!saved) {
        _showError('保存到相册失败，请稍后重试');
        return;
      }
      _showSuccess('已保存到相册');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── 取消公开 ────────────────────────────────────────────────

  Future<void> _handleRevoke() async {
    setState(() => _loading = true);
    try {
      await ref
          .read(planRepositoryProvider)
          .updateVisibility(entry.id, 'private');
      widget.onVisibilityChanged?.call();
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── 海报渲染（Overlay + RepaintBoundary）──────────────────

  Future<Uint8List?> _renderPoster({required String qrData}) async {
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
            qrData: qrData,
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

  void _showSuccess(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // ── UI ────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vis = entry.visibility;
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
              const SizedBox(height: 20),
              _VisibilityBadge(visibility: vis),
              const SizedBox(height: 16),
              if (_loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                )
              else ...[
                if (vis != 'public')
                  _ActionTile(
                    icon: Icons.group_add_outlined,
                    title: vis == 'shared' ? '重新邀请朋友' : '邀请朋友查看',
                    subtitle: '生成邀请链接，收到链接的人登录后可查看完整计划',
                    onTap: _handleInvite,
                  ),
                const SizedBox(height: 8),
                if (vis != 'public')
                  _ActionTile(
                    icon: Icons.public,
                    title: '分享海报',
                    subtitle: '生成路线海报，分享到微信、朋友圈、小红书',
                    onTap: _handlePublish,
                    isHighlight: true,
                  )
                else
                  _ActionTile(
                    icon: Icons.public_off_outlined,
                    title: '取消公开',
                    subtitle: '改为私密，公开链接立即失效。已邀请的朋友不受影响',
                    onTap: _handleRevoke,
                    isDanger: true,
                  ),
                const SizedBox(height: 8),
                _ActionTile(
                  icon: Icons.photo_library_outlined,
                  title: '保存海报到相册',
                  subtitle: '生成路线海报并保存到系统相册',
                  onTap: _handleSavePoster,
                ),
                if (entry.sharedWithIds.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _ActionTile(
                    icon: Icons.manage_accounts_outlined,
                    title: '管理分享成员（${entry.sharedWithIds.length} 人）',
                    subtitle: '查看或移除已邀请的朋友',
                    onTap: () {
                      Navigator.pop(context);
                      // TODO: 跳转成员管理页（后续实现）
                    },
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PreparedPoster {
  const _PreparedPoster({
    required this.bytes,
  });

  final Uint8List bytes;
}

// ─────────────────────────────────────────────────────────────
// 内部小组件
// ─────────────────────────────────────────────────────────────

class _VisibilityBadge extends StatelessWidget {
  const _VisibilityBadge({required this.visibility});
  final String visibility;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (icon, label, color) = switch (visibility) {
      'public' => (Icons.public, '已公开', Colors.green),
      'shared' => (Icons.group, '已邀请分享', theme.colorScheme.primary),
      _ => (Icons.lock_outline, '仅自己可见', theme.colorScheme.outline),
    };

    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: color,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isHighlight = false,
    this.isDanger = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool isHighlight;
  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = isDanger
        ? theme.colorScheme.error
        : isHighlight
            ? theme.colorScheme.primary
            : theme.colorScheme.onSurface;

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
              color: isDanger
                  ? theme.colorScheme.error.withValues(alpha: 0.3)
                  : isHighlight
                      ? theme.colorScheme.primary.withValues(alpha: 0.3)
                      : theme.colorScheme.outlineVariant,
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
