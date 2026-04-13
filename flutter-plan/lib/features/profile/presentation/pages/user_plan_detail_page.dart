import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/map_snapshot_service.dart';
import '../../../../core/services/route_snapshot_store.dart';
import '../../../home/data/repositories/plan_repository.dart';
import '../../../home/presentation/providers/plan_query_provider.dart';
import '../../../plan/domain/models/saved_plan_entry.dart';
import '../../../plan/domain/models/travel_plan.dart';
import '../providers/user_plans_provider.dart';
import '../utils/saved_plan_utils.dart';
import '../widgets/plan_share_sheet.dart';

class UserPlanDetailPage extends ConsumerStatefulWidget {
  const UserPlanDetailPage({
    super.key,
    required this.entry,
  });

  final SavedPlanEntry entry;

  @override
  ConsumerState<UserPlanDetailPage> createState() => _UserPlanDetailPageState();
}

class _UserPlanDetailPageState extends ConsumerState<UserPlanDetailPage> {
  bool _snapshotStarted = false;
  bool _snapshotLoading = false;
  Uint8List? _snapshotBytes;

  SavedPlanEntry get entry => widget.entry;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_snapshotStarted) return;
    _snapshotStarted = true;
    _ensureSnapshotLoaded();
  }

  Future<void> _ensureSnapshotLoaded() async {
    setState(() => _snapshotLoading = true);
    try {
      final isDarkMode = Theme.of(context).brightness == Brightness.dark;
      final cached =
          await RouteSnapshotStore.instance.load(entry.coverImagePath);
      if (cached != null && mounted) {
        setState(() {
          _snapshotBytes = cached;
          _snapshotLoading = false;
        });
        return;
      }

      final plan = resolveSavedPlan(entry, ref.read(planQueryProvider));
      final bytes = await ref.read(mapSnapshotServiceProvider).captureShareMap(
            plan: plan,
            isDarkMode: isDarkMode,
            width: 1280,
            height: 720,
          );
      if (bytes != null) {
        final path = await RouteSnapshotStore.instance.save(
          planId: entry.id,
          planTitle: plan.title,
          bytes: bytes,
        );
        if (path != null) {
          await ref.read(planRepositoryProvider).saveCoverImagePath(
                entry.id,
                path,
              );
        }
      }
      if (!mounted) return;
      setState(() {
        _snapshotBytes = bytes;
        _snapshotLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _snapshotLoading = false);
    }
  }

  Future<void> _openShareSheet() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => PlanShareSheet(
        entry: entry,
        mapImageBytes: _snapshotBytes,
        onVisibilityChanged: () => ref.invalidate(userPlansProvider),
      ),
    );
  }

  Future<void> _editPlan() async {
    final messenger = ScaffoldMessenger.of(context);
    await openSavedPlanEditor(ref, entry);
    if (!mounted) return;
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text('已加载「${entry.title}」'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final queryState = ref.watch(planQueryProvider);
    final plan = resolveSavedPlan(entry, queryState);
    final orderedLocations = orderedSavedPlanLocations(plan);
    final galleryLocations = <TravelLocation>[];
    for (int i = 0; i < orderedLocations.length; i++) {
      if (_resolveLocationImage(plan, orderedLocations[i], index: i) != null) {
        galleryLocations.add(orderedLocations[i]);
      }
    }
    final createdLabel = _formatDate(entry.createdAt);
    final updatedLabel = _formatDate(entry.updatedAt);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          entry.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: '分享',
            onPressed: _openShareSheet,
            icon: const Icon(Icons.share_outlined),
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _RouteSnapshotSection(
                    plan: plan,
                    snapshotBytes: _snapshotBytes,
                    loading: _snapshotLoading,
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _DetailStatChip(
                        icon: Icons.calendar_today_outlined,
                        label: '创建于 $createdLabel',
                      ),
                      _DetailStatChip(
                        icon: Icons.update_outlined,
                        label: '更新于 $updatedLabel',
                      ),
                      _DetailStatChip(
                        icon: Icons.route_outlined,
                        label: '${orderedLocations.length} 个地点',
                      ),
                      if (plan.dailyItineraries.isNotEmpty)
                        _DetailStatChip(
                          icon: Icons.event_note_outlined,
                          label: '${plan.dailyItineraries.length} 天行程',
                        ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Text(
                    '途经地点',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (int i = 0; i < orderedLocations.length; i++)
                        _StopChip(
                          index: i + 1,
                          location: orderedLocations[i],
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    galleryLocations.isNotEmpty ? '地点照片' : '地点照片待补充',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    galleryLocations.isNotEmpty
                        ? '已优先展示当前计划里已有的地点图片，每个地点最多 1 张。'
                        : '当前这份用户计划还没有同步景点图片，后续补图后会显示在这里。',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 176,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: orderedLocations.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final location = orderedLocations[index];
                        return _LocationPhotoCard(
                          index: index + 1,
                          location: location,
                          image: _resolveLocationImage(
                            plan,
                            location,
                            index: index,
                          ),
                        );
                      },
                    ),
                  ),
                  if (plan.dailyItineraries.isNotEmpty) ...[
                    const SizedBox(height: 26),
                    Text(
                      '行程安排',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...plan.dailyItineraries.map(
                      (itinerary) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _ItineraryDayCard(
                          itinerary: itinerary,
                          orderedLocations: orderedLocations,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: FilledButton.icon(
            onPressed: _editPlan,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('编辑计划'),
          ),
        ),
      ),
    );
  }
}

class _RouteSnapshotSection extends StatelessWidget {
  const _RouteSnapshotSection({
    required this.plan,
    required this.snapshotBytes,
    required this.loading,
  });

  final TravelPlan plan;
  final Uint8List? snapshotBytes;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      height: 224,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            theme.colorScheme.primary.withValues(alpha: 0.18),
            theme.colorScheme.secondary.withValues(alpha: 0.12),
          ],
        ),
        border: Border.all(
          color: theme.colorScheme.outlineVariant,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (snapshotBytes != null)
            Image.memory(
              snapshotBytes!,
              fit: BoxFit.cover,
            )
          else
            _RouteSnapshotFallback(plan: plan),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.54),
                ],
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '路线快照',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _buildRouteSummary(plan),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.88),
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          if (loading)
            const Positioned(
              top: 16,
              right: 16,
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.2),
              ),
            ),
        ],
      ),
    );
  }
}

class _RouteSnapshotFallback extends StatelessWidget {
  const _RouteSnapshotFallback({required this.plan});

  final TravelPlan plan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final names = orderedSavedPlanLocations(plan)
        .take(4)
        .map((location) => location.name)
        .toList(growable: false);
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF15314B),
            Color(0xFF1C4D7A),
            Color(0xFF2E79B8),
          ],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.alt_route_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
            const Spacer(),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: names
                  .map(
                    (name) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        name,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  )
                  .toList(growable: false),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationPhotoCard extends StatelessWidget {
  const _LocationPhotoCard({
    required this.index,
    required this.location,
    required this.image,
  });

  final int index;
  final TravelLocation location;
  final PlanImage? image;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 152,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_isNetworkImage(image?.url))
              CachedNetworkImage(
                imageUrl: image!.url,
                fit: BoxFit.cover,
                placeholder: (_, __) => _LocationPhotoFallback(
                  index: index,
                  location: location,
                ),
                errorWidget: (_, __, ___) => _LocationPhotoFallback(
                  index: index,
                  location: location,
                ),
              )
            else
              _LocationPhotoFallback(
                index: index,
                location: location,
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.58),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '第$index站',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    location.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationPhotoFallback extends StatelessWidget {
  const _LocationPhotoFallback({
    required this.index,
    required this.location,
  });

  final int index;
  final TravelLocation location;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(const Color(0xFF214461), const Color(0xFF3D6E95), 0.4)!,
            Color.lerp(const Color(0xFF3D6E95), const Color(0xFF77A7CF), 0.5)!,
          ],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.photo_camera_back_outlined,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '待补充图片',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ItineraryDayCard extends StatelessWidget {
  const _ItineraryDayCard({
    required this.itinerary,
    required this.orderedLocations,
  });

  final DailyItinerary itinerary;
  final List<TravelLocation> orderedLocations;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final namesById = {
      for (final location in orderedLocations) location.id: location.name,
    };
    final routeText = itinerary.locationIds
        .map((locationId) => namesById[locationId] ?? locationId)
        .join(' → ');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${itinerary.day}',
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '第 ${itinerary.day} 天',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  routeText,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.55),
                ),
                if (itinerary.totalDuration > 0) ...[
                  const SizedBox(height: 8),
                  Text(
                    '约 ${(itinerary.totalDuration / 60).toStringAsFixed(1)} 小时',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailStatChip extends StatelessWidget {
  const _DetailStatChip({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _StopChip extends StatelessWidget {
  const _StopChip({
    required this.index,
    required this.location,
  });

  final int index;
  final TravelLocation location;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '$index',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onPrimary,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            location.name,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

PlanImage? _resolveLocationImage(
  TravelPlan plan,
  TravelLocation location, {
  int? index,
}) {
  final byPlan = plan.locationImages[location.id];
  if (byPlan != null && byPlan.isNotEmpty) return byPlan.first;
  if (location.images.isNotEmpty) return location.images.first;
  final galleryImages = plan.galleryImages;
  if (galleryImages.isNotEmpty && index != null) {
    return galleryImages[index % galleryImages.length];
  }
  return null;
}

bool _isNetworkImage(String? url) {
  if (url == null || url.trim().isEmpty) return false;
  final uri = Uri.tryParse(url.trim());
  return uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
}

String _buildRouteSummary(TravelPlan plan) {
  final locations = orderedSavedPlanLocations(plan)
      .map((location) => location.name)
      .where((name) => name.trim().isNotEmpty)
      .toList(growable: false);
  if (locations.isEmpty) return '当前路线暂无可展示地点';
  if (locations.length <= 5) return locations.join(' → ');
  return '${locations.take(5).join(' → ')} 等 ${locations.length} 站';
}

String _formatDate(DateTime? dateTime) {
  if (dateTime == null) return '未知';
  return '${dateTime.year}-'
      '${dateTime.month.toString().padLeft(2, '0')}-'
      '${dateTime.day.toString().padLeft(2, '0')}';
}
