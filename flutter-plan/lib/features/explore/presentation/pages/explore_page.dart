import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../plan/domain/models/classic_plan.dart';
import '../providers/classic_plan_provider.dart';
import 'classic_plan_detail_page.dart';
import '_plan_card_style.dart';

// ─────────────────────────────────────────────────────────────
// 筛选帮助
// ─────────────────────────────────────────────────────────────

const _filterLabels = ['全部', '1天', '2-3天', '4-7天', '长途'];

int _planDays(ClassicPlan plan) {
  final itins = plan.plan.dailyItineraries;
  if (itins.isEmpty) return 1;
  return itins.map((d) => d.day).reduce((a, b) => a > b ? a : b);
}

bool _matchFilter(ClassicPlan plan, int filterIdx) {
  final days = _planDays(plan);
  switch (filterIdx) {
    case 0:
      return true;
    case 1:
      return days == 1;
    case 2:
      return days >= 2 && days <= 3;
    case 3:
      return days >= 4 && days <= 7;
    case 4:
      return days > 7;
    default:
      return true;
  }
}

// ─────────────────────────────────────────────────────────────
// ExplorePage
// ─────────────────────────────────────────────────────────────

class ExplorePage extends ConsumerStatefulWidget {
  const ExplorePage({super.key});

  @override
  ConsumerState<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends ConsumerState<ExplorePage> {
  final TextEditingController _searchCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  int _filterIndex = 0;
  String _searchQuery = '';
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 200) {
      ref.read(classicPlanListProvider.notifier).loadMore();
    }
  }

  List<ClassicPlan> _filtered(List<ClassicPlan> all) {
    return all.where((p) {
      final matchFilter = _matchFilter(p, _filterIndex);
      return matchFilter;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final listState = ref.watch(classicPlanListProvider);
    final plans = _filtered(listState.plans);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => ref.read(classicPlanListProvider.notifier).refresh(),
        child: CustomScrollView(
          controller: _scrollCtrl,
          slivers: [
            // ── AppBar + 搜索框 ─────────────────────────────
            SliverAppBar(
              floating: true,
              snap: true,
              centerTitle: false,
              title: const Text('发现',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(52),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  child: Container(
                    height: 40,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest
                          .withAlpha(120),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (v) {
                        setState(() => _searchQuery = v);
                        _searchDebounce?.cancel();
                        if (v.trim().isEmpty) {
                          ref.read(classicPlanListProvider.notifier).search('');
                          return;
                        }
                        _searchDebounce = Timer(
                          const Duration(milliseconds: 350),
                          () => ref
                              .read(classicPlanListProvider.notifier)
                              .search(v),
                        );
                      },
                      decoration: InputDecoration(
                        hintText: '搜索目的地、路线名',
                        prefixIcon: const Icon(Icons.search, size: 20),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _searchDebounce?.cancel();
                                  _searchCtrl.clear();
                                  setState(() => _searchQuery = '');
                                  ref
                                      .read(classicPlanListProvider.notifier)
                                      .search('');
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 10),
                        isDense: true,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // ── 天数筛选 Chips ───────────────────────────────
            SliverToBoxAdapter(
              child: SizedBox(
                height: 44,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                  itemCount: _filterLabels.length,
                  itemBuilder: (context, i) {
                    final active = _filterIndex == i;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(_filterLabels[i]),
                        selected: active,
                        onSelected: (_) => setState(() => _filterIndex = i),
                        showCheckmark: false,
                        labelStyle: TextStyle(
                          fontWeight:
                              active ? FontWeight.bold : FontWeight.normal,
                          fontSize: 13,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            // ── 结果数量 or 错误提示 ─────────────────────────
            if (listState.activeErrorMessage != null)
              SliverToBoxAdapter(
                child: _ErrorBanner(
                    message: listState.activeErrorMessage!,
                    onRetry: () {
                      final notifier =
                          ref.read(classicPlanListProvider.notifier);
                      if (listState.isSearchMode) {
                        notifier.search(listState.searchQuery,
                            forceRemote: true);
                      } else {
                        notifier.loadFirstPage();
                      }
                    }),
              )
            else
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Text(
                    listState.isSearchMode && listState.isSearching
                        ? '搜索中…'
                        : '${plans.length} 条精选路线',
                    style: TextStyle(
                        fontSize: 12, color: theme.colorScheme.outline),
                  ),
                ),
              ),

            // ── 初始加载中 ──────────────────────────────────
            if (listState.displayIsLoading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              )

            // ── 空状态 ──────────────────────────────────────
            else if (listState.isEmpty || plans.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.explore_off_outlined,
                          size: 56,
                          color: theme.colorScheme.outline.withAlpha(100)),
                      const SizedBox(height: 12),
                      Text(
                        listState.isEmpty ? '暂无路线，下拉刷新试试' : '暂无匹配路线',
                        style: TextStyle(color: theme.colorScheme.outline),
                      ),
                    ],
                  ),
                ),
              )

            // ── 网格列表 ─────────────────────────────────────
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.72,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _PlanGridCard(plan: plans[index]),
                    childCount: plans.length,
                  ),
                ),
              ),

            // ── 加载更多指示器 ───────────────────────────────
            if (listState.displayIsLoadingMore)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),

            // ── 没有更多 ─────────────────────────────────────
            if (!listState.displayHasMore && plans.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text('已显示全部',
                        style: TextStyle(
                            fontSize: 12, color: theme.colorScheme.outline)),
                  ),
                ),
              ),

            // 底部安全区
            const SliverPadding(padding: EdgeInsets.only(bottom: 16)),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 计划卡片（2列网格）
// ─────────────────────────────────────────────────────────────

class _PlanGridCard extends StatelessWidget {
  const _PlanGridCard({required this.plan});

  final ClassicPlan plan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gradients = planGradientColors(plan.id);
    final emoji = planEmoji(plan.id);
    final coverUrl = resolvePreferredClassicPlanCover(
      plan: plan.plan,
      coverImage: plan.coverImage,
      fallback: plan.plan.coverImage,
      planTitle: plan.title,
    );
    final days = _planDays(plan);
    final places =
        plan.plan.locations.where((l) => !l.isDeleted).take(4).toList();

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => ClassicPlanDetailPage(plan: plan),
        )),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 封面
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (coverUrl != null)
                    CachedNetworkImage(
                      imageUrl: coverUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => _PlanCoverFallback(
                        gradients: gradients,
                        emoji: emoji,
                      ),
                      errorWidget: (_, __, ___) => _PlanCoverFallback(
                        gradients: gradients,
                        emoji: emoji,
                      ),
                    )
                  else
                    _PlanCoverFallback(
                      gradients: gradients,
                      emoji: emoji,
                    ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x22000000),
                          Color(0x66000000),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black38,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$days天',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 信息区
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    plan.title,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    runSpacing: 2,
                    children: places.map((l) {
                      return Text(
                        '· ${l.name}',
                        style: TextStyle(
                            fontSize: 10, color: theme.colorScheme.outline),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.remove_red_eye_outlined,
                          size: 12, color: theme.colorScheme.outline),
                      const SizedBox(width: 3),
                      Text(formatCount(plan.viewCount),
                          style: TextStyle(
                              fontSize: 10, color: theme.colorScheme.outline)),
                      const SizedBox(width: 10),
                      Icon(Icons.favorite_border,
                          size: 12, color: theme.colorScheme.outline),
                      const SizedBox(width: 3),
                      Text(formatCount(plan.likeCount),
                          style: TextStyle(
                              fontSize: 10, color: theme.colorScheme.outline)),
                    ],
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

class _PlanCoverFallback extends StatelessWidget {
  const _PlanCoverFallback({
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
        child: Text(emoji, style: const TextStyle(fontSize: 44)),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 错误横幅
// ─────────────────────────────────────────────────────────────

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: Colors.red.shade400, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message,
                style: TextStyle(color: Colors.red.shade700, fontSize: 13)),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text('重试'),
          ),
        ],
      ),
    );
  }
}
