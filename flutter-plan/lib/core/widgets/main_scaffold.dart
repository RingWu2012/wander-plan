import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/explore/presentation/pages/explore_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/plan/domain/models/plan_handle.dart';
import '../../features/plan/domain/models/travel_plan.dart';
import '../../features/home/presentation/providers/plan_query_provider.dart';
import '../services/deep_link_service.dart';
import '../services/pocketbase_service.dart';

/// 底部导航索引Provider
final bottomNavIndexProvider = StateProvider<int>((ref) => 0);

/// 主脚手架 - 包含底部导航栏 + 深链接处理
class MainScaffold extends ConsumerStatefulWidget {
  const MainScaffold({super.key});

  @override
  ConsumerState<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends ConsumerState<MainScaffold> {
  @override
  void initState() {
    super.initState();
    // 注册深链监听器：收到事件 → 拉取计划 → 展示
    DeepLinkService.instance.addListener(_onDeepLinkEvent);
  }

  @override
  void dispose() {
    DeepLinkService.instance.removeListener(_onDeepLinkEvent);
    super.dispose();
  }

  Future<void> _onDeepLinkEvent(DeepLinkEvent event) async {
    if (!mounted) return;

    if (event.type == DeepLinkType.joinPlan) {
      // 接受邀请——把自己加入 sharedWith
      final joined = await PocketBaseService.instance
          .joinPlanByToken(event.token!, event.planId);
      if (!mounted) return;
      if (joined == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('邀请链接已失效或该计划已设为私密')),
        );
        return;
      }
      // 加入成功后加载该计划
      await _loadPlanById(event.planId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已加入该分享计划，可在「我的」查看')),
      );
      return;
    }

    // viewPlan
    await _loadPlanById(event.planId);
  }

  Future<void> _loadPlanById(String planId) async {
    final data = await PocketBaseService.instance.fetchPlanById(planId);
    if (data == null || !mounted) return;
    try {
      final locationsRaw = data['locations_json'] as String? ?? '[]';
      final locations =
          (jsonDecode(locationsRaw) as List<dynamic>).asMap().entries.map((e) {
        final m = e.value as Map<String, dynamic>;
        return TravelLocation(
          id: 'loc_${e.key + 1}',
          name: m['name'] as String? ?? '',
          latitude: (m['lat'] as num?)?.toDouble() ?? 0,
          longitude: (m['lon'] as num?)?.toDouble() ?? 0,
        );
      }).toList();
      final plan = TravelPlan(
        id: planId,
        title: data['title'] as String? ?? '分享计划',
        userId: data['owner'] as String? ?? 'remote',
        locations: locations,
        routes: [],
        dailyItineraries: [],
      );
      unawaited(
        ref.read(planQueryProvider.notifier).loadPlan(
              plan,
              handle: PlanHandle(
                draftId: 'shared:$planId',
                origin: PlanOrigin.shared,
                sourcePlanId: planId,
              ),
            ),
      );
      ref.read(bottomNavIndexProvider.notifier).state = 0;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已加载分享计划：${plan.title}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('无法加载分享的计划')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = ref.watch(bottomNavIndexProvider);

    const pages = [
      HomePage(),
      ExplorePage(),
      ProfilePage(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: currentIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (index) {
          ref.read(bottomNavIndexProvider.notifier).state = index;
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.near_me_outlined),
            selectedIcon: Icon(Icons.near_me),
            label: '首页',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: '探索',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: '我的',
          ),
        ],
      ),
    );
  }
}
