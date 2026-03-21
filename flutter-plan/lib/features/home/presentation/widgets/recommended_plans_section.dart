import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../map/presentation/providers/map_provider.dart';
import '../../../plan/data/services/plan_api_service.dart';

/// 经典计划推荐Provider
final recommendedPlansProvider = FutureProvider.autoDispose<List<RecommendedPlan>>((ref) async {
  final mapState = ref.watch(mapStateProvider);
  final apiService = ref.watch(planApiServiceProvider);
  
  // 如果有位置信息，使用真实API
  if (mapState.currentLatitude != null && mapState.currentLongitude != null) {
    try {
      final response = await apiService.getRecommendedPlans(
        latitude: mapState.currentLatitude!,
        longitude: mapState.currentLongitude!,
      );
      
      // 解析API响应
      final plans = (response['data'] as List?)?.map((plan) {
        return RecommendedPlan(
          id: plan['id']?.toString() ?? '',
          title: plan['title']?.toString() ?? '',
          coverImage: plan['coverImage']?.toString() ?? 'https://via.placeholder.com/150',
          locationCount: plan['locationCount'] as int? ?? 0,
          dayCount: plan['dayCount'] as int? ?? 0,
        );
      }).toList() ?? [];
      
      return plans;
    } catch (e) {
      debugPrint('获取推荐计划失败: $e');
      // 如果API调用失败，返回空列表
      return [];
    }
  }
  
  // 没有位置信息时返回空列表
  return [];
});

/// 推荐计划数据类
class RecommendedPlan {
  final String id;
  final String title;
  final String coverImage;
  final int locationCount;
  final int dayCount;

  RecommendedPlan({
    required this.id,
    required this.title,
    required this.coverImage,
    required this.locationCount,
    required this.dayCount,
  });
}

/// 经典计划推荐区域
class RecommendedPlansSection extends ConsumerWidget {
  const RecommendedPlansSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plansAsync = ref.watch(recommendedPlansProvider);

    return plansAsync.when(
      data: (plans) {
        if (plans.isEmpty) {
          return const SizedBox.shrink();
        }

        return Container(
          margin: const EdgeInsets.only(top: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '为你推荐',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    TextButton(
                      onPressed: () {
                        // TODO: 跳转到探索页面
                      },
                      child: const Text('查看更多'),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 200,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: plans.length,
                  itemBuilder: (context, index) {
                    final plan = plans[index];
                    return _buildPlanCard(context, plan);
                  },
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const Padding(
        padding: EdgeInsets.all(16),
        child: Center(
          child: CircularProgressIndicator(),
        ),
      ),
      error: (error, stack) => const SizedBox.shrink(),
    );
  }

  Widget _buildPlanCard(BuildContext context, RecommendedPlan plan) {
    return Container(
      width: 160,
      margin: const EdgeInsets.only(right: 12),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            // TODO: 查看计划详情
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('查看: ${plan.title}')),
            );
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 封面图
              Container(
                height: 120,
                color: Colors.grey[300],
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // TODO: 使用 CachedNetworkImage 加载图片
                    // Image.network(plan.coverImage, fit: BoxFit.cover),
                    const Center(
                      child: Icon(Icons.map, size: 48, color: Colors.grey),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${plan.dayCount}天',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // 标题和信息
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plan.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.location_on, size: 14, color: Colors.grey),
                        const SizedBox(width: 4),
                        Text(
                          '${plan.locationCount}个地点',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
