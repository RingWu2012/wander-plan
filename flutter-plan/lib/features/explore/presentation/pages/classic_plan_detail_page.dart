import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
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
    final coverUrl = resolvePreferredClassicPlanCover(
      plan: displayPlan.plan,
      coverImage: displayPlan.coverImage,
      fallback: displayPlan.plan.coverImage,
      planTitle: displayPlan.title,
    );
    final galleryImages = _buildGalleryImages(displayPlan.plan);
    final previewImages = _buildPreviewImages(
      coverUrl: coverUrl,
      coverTitle: displayPlan.title,
      galleryImages: galleryImages,
    );
    final routeType = effectiveRouteType(displayPlan.plan);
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
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (coverUrl != null)
                    GestureDetector(
                      onTap: previewImages.isEmpty
                          ? null
                          : () => _openImagePreview(
                                context,
                                images: previewImages,
                                initialIndex: 0,
                              ),
                      child: CachedNetworkImage(
                        imageUrl: coverUrl,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => _DetailCoverFallback(
                          gradients: gradients,
                          emoji: emoji,
                        ),
                        errorWidget: (_, __, ___) => _DetailCoverFallback(
                          gradients: gradients,
                          emoji: emoji,
                        ),
                      ),
                    )
                  else
                    _DetailCoverFallback(
                      gradients: gradients,
                      emoji: emoji,
                    ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x20000000),
                          Color(0x8A000000),
                        ],
                      ),
                    ),
                  ),
                ],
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
                      const SizedBox(width: 8),
                      _RouteTypeChip(routeType: routeType),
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

                  if (galleryImages.isNotEmpty) ...[
                    Text('精选照片 (${galleryImages.length})',
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 112,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: galleryImages.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (context, index) {
                          final image = galleryImages[index];
                          return _GalleryImageCard(
                            image: image,
                            onTap: () => _openImagePreview(
                              context,
                              images: previewImages,
                              initialIndex:
                                  coverUrl == null ? index : index + 1,
                            ),
                          );
                        },
                      ),
                    ),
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

  Future<void> _usePlan(
    BuildContext context,
    WidgetRef ref,
    ClassicPlan targetPlan,
  ) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    late final ClassicPlan resolvedPlan;
    try {
      resolvedPlan =
          await ref.read(classicPlanDetailProvider(targetPlan).future);
    } catch (error) {
      debugPrint(
        '[ClassicPlanDetailPage] load detail failed id=${targetPlan.id} error=$error',
      );
      if (!context.mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('当前路线不可用'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    debugPrint(
      '[ClassicPlanDetailPage] use plan id=${resolvedPlan.id} '
      'places=${resolvedPlan.plan.locations.where((l) => !l.isDeleted).length}',
    );

    final loaded =
        await ref.read(planQueryProvider.notifier).loadClassicPlanSeed(
              resolvedPlan.plan,
              classicPlanId: resolvedPlan.id,
            );
    if (!loaded) {
      if (!context.mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('当前路线不可用'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }
    ref.read(bottomNavIndexProvider.notifier).state = 0;
    if (!context.mounted) return;
    navigator.popUntil((r) => r.isFirst);
    messenger.showSnackBar(
      SnackBar(
        content: Text('已加载「${resolvedPlan.title}」'),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

class _DetailCoverFallback extends StatelessWidget {
  const _DetailCoverFallback({
    required this.gradients,
    required this.emoji,
  });

  final List<Color> gradients;
  final String emoji;

  @override
  Widget build(BuildContext context) {
    return Container(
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
    );
  }
}

class _GalleryDisplayImage {
  const _GalleryDisplayImage({
    required this.url,
    this.title,
  });

  final String url;
  final String? title;
}

List<_GalleryDisplayImage> _buildGalleryImages(TravelPlan plan) {
  final deduped = <String, _GalleryDisplayImage>{};

  void addImages(Iterable<PlanImage> images) {
    for (final image in images) {
      final resolvedUrl = resolveClassicPlanCoverUrl(image.url);
      if (resolvedUrl == null || resolvedUrl.trim().isEmpty) {
        continue;
      }
      deduped.putIfAbsent(
        resolvedUrl,
        () => _GalleryDisplayImage(
          url: resolvedUrl,
          title: image.title,
        ),
      );
    }
  }

  if (plan.galleryImages.isNotEmpty) {
    addImages(plan.galleryImages);
  }
  if (deduped.isEmpty && plan.locationImages.isNotEmpty) {
    for (final images in plan.locationImages.values) {
      addImages(images);
    }
  }
  if (deduped.isEmpty) {
    for (final location in plan.locations) {
      addImages(location.images);
    }
  }
  return deduped.values.toList(growable: false);
}

List<_GalleryDisplayImage> _buildPreviewImages({
  required String? coverUrl,
  required String coverTitle,
  required List<_GalleryDisplayImage> galleryImages,
}) {
  final images = <_GalleryDisplayImage>[];
  final seen = <String>{};

  void addImage(String? url, {String? title}) {
    final resolvedUrl = resolveClassicPlanCoverUrl(url);
    if (resolvedUrl == null || resolvedUrl.trim().isEmpty) {
      return;
    }
    if (!seen.add(resolvedUrl)) {
      return;
    }
    images.add(_GalleryDisplayImage(url: resolvedUrl, title: title));
  }

  addImage(coverUrl, title: coverTitle);
  for (final image in galleryImages) {
    addImage(image.url, title: image.title);
  }
  return images;
}

void _openImagePreview(
  BuildContext context, {
  required List<_GalleryDisplayImage> images,
  required int initialIndex,
}) {
  if (images.isEmpty) return;
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => _ClassicPlanImagePreviewPage(
        images: images,
        initialIndex: initialIndex,
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────
// 子 Widget
// ─────────────────────────────────────────────────────────────

class _GalleryImageCard extends StatelessWidget {
  const _GalleryImageCard({
    required this.image,
    required this.onTap,
  });

  final _GalleryDisplayImage image;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 132,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CachedNetworkImage(
                imageUrl: image.url,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(
                  color: theme.colorScheme.surfaceContainerHighest,
                ),
                errorWidget: (_, __, ___) => Container(
                  color: theme.colorScheme.surfaceContainerHighest,
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.image_not_supported_outlined,
                    color: theme.colorScheme.outline,
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.45),
                    ],
                  ),
                ),
              ),
              if (image.title != null && image.title!.trim().isNotEmpty)
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 10,
                  child: Text(
                    image.title!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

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

class _RouteTypeChip extends StatelessWidget {
  const _RouteTypeChip({required this.routeType});

  final String routeType;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withOpacity(0.75),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            routeTypeIcon(routeType),
            size: 12,
            color: theme.colorScheme.onPrimaryContainer,
          ),
          const SizedBox(width: 4),
          Text(
            routeTypeLabel(routeType),
            style: TextStyle(
              fontSize: 11,
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
        ],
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

class _ClassicPlanImagePreviewPage extends StatefulWidget {
  const _ClassicPlanImagePreviewPage({
    required this.images,
    required this.initialIndex,
  });

  final List<_GalleryDisplayImage> images;
  final int initialIndex;

  @override
  State<_ClassicPlanImagePreviewPage> createState() =>
      _ClassicPlanImagePreviewPageState();
}

class _ClassicPlanImagePreviewPageState
    extends State<_ClassicPlanImagePreviewPage> {
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, widget.images.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentImage = widget.images[_currentIndex];
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('${_currentIndex + 1}/${widget.images.length}'),
      ),
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: widget.images.length,
            onPageChanged: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            itemBuilder: (context, index) {
              final image = widget.images[index];
              return InteractiveViewer(
                minScale: 1,
                maxScale: 4,
                child: Center(
                  child: CachedNetworkImage(
                    imageUrl: image.url,
                    fit: BoxFit.contain,
                    placeholder: (_, __) =>
                        const CircularProgressIndicator(color: Colors.white70),
                    errorWidget: (_, __, ___) => const Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white54,
                      size: 40,
                    ),
                  ),
                ),
              );
            },
          ),
          if (currentImage.title != null &&
              currentImage.title!.trim().isNotEmpty)
            Positioned(
              left: 16,
              right: 16,
              bottom: 24,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  currentImage.title!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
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
