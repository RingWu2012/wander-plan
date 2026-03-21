import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 旅行模式Provider
final travelModeProvider = StateProvider<String>((ref) => 'moderate');

/// 当前选中天数Provider
final selectedDayProvider = StateProvider<int>((ref) => 0);

/// 路径展示区域
class RouteDisplaySection extends ConsumerWidget {
  const RouteDisplaySection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final travelMode = ref.watch(travelModeProvider);
    final selectedDay = ref.watch(selectedDayProvider);

    // TODO: 从provider获取实际数据
    final hasData = false;

    if (!hasData) {
      return const SizedBox.shrink();
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 旅行模式选择
          _buildTravelModeSelector(context, ref, travelMode),
          const SizedBox(height: 16),
          
          // 地点标签
          _buildLocationTags(context),
          const SizedBox(height: 16),
          
          // 每日行程Tab
          _buildDailyItineraryTabs(context, ref, selectedDay),
          const SizedBox(height: 16),
          
          // 保存按钮
          FilledButton.icon(
            onPressed: () => _savePlan(context),
            icon: const Icon(Icons.save),
            label: const Text('保存计划'),
          ),
        ],
      ),
    );
  }

  Widget _buildTravelModeSelector(BuildContext context, WidgetRef ref, String travelMode) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '旅行节奏',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(
              value: 'relaxed',
              label: Text('轻松'),
              icon: Icon(Icons.directions_walk),
            ),
            ButtonSegment(
              value: 'moderate',
              label: Text('充实'),
              icon: Icon(Icons.directions_run),
            ),
            ButtonSegment(
              value: 'intensive',
              label: Text('特种兵'),
              icon: Icon(Icons.flash_on),
            ),
          ],
          selected: {travelMode},
          onSelectionChanged: (Set<String> selected) {
            ref.read(travelModeProvider.notifier).state = selected.first;
          },
        ),
        const SizedBox(height: 4),
        Text(
          _getTravelModeDescription(travelMode),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  String _getTravelModeDescription(String mode) {
    switch (mode) {
      case 'relaxed':
        return '每天约6小时行程，轻松舒适';
      case 'intensive':
        return '每天约14小时行程，充实紧凑';
      default:
        return '每天约10小时行程，适中充实';
    }
  }

  Widget _buildLocationTags(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '出行地点',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            TextButton.icon(
              onPressed: () {
                // TODO: 添加新地点
                _showAddLocationDialog(context);
              },
              icon: const Icon(Icons.add),
              label: const Text('添加'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildLocationChip(context, '天安门', false),
            _buildLocationChip(context, '故宫', false),
            _buildLocationChip(context, '长城', false),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          '备选地点',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildLocationChip(context, '颐和园', true),
          ],
        ),
      ],
    );
  }

  Widget _buildLocationChip(BuildContext context, String label, bool isDeleted) {
    return ActionChip(
      label: Text(label),
      avatar: const Icon(Icons.location_on, size: 16),
      onPressed: () {
        if (isDeleted) {
          // TODO: 恢复地点
        } else {
          // TODO: 移除地点
        }
      },
    );
  }

  Widget _buildDailyItineraryTabs(BuildContext context, WidgetRef ref, int selectedDay) {
    // TODO: 根据实际天数生成
    final days = 3;

    return DefaultTabController(
      length: days,
      initialIndex: selectedDay,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '每日行程',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          TabBar(
            isScrollable: true,
            onTap: (index) {
              ref.read(selectedDayProvider.notifier).state = index;
            },
            tabs: List.generate(
              days,
              (index) => Tab(text: '第${index + 1}天'),
            ),
          ),
          SizedBox(
            height: 200,
            child: TabBarView(
              children: List.generate(
                days,
                (index) => _buildDayItinerary(context, index + 1),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayItinerary(BuildContext context, int day) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      children: [
        _buildItineraryItem('天安门', '9:00', '1小时'),
        _buildItineraryItem('故宫', '10:30', '2小时'),
        _buildItineraryItem('午餐', '12:30', '1小时'),
        _buildItineraryItem('长城', '14:00', '3小时'),
      ],
    );
  }

  Widget _buildItineraryItem(String location, String time, String duration) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Colors.blue,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  location,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '$time · $duration',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAddLocationDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('添加地点'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: '输入地点名称',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              // TODO: 添加地点
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('已添加: ${controller.text}')),
              );
            },
            child: const Text('添加'),
          ),
        ],
      ),
    );
  }

  void _savePlan(BuildContext context) {
    // TODO: 检查登录状态
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('保存成功'),
        content: const Text('旅行计划已保存，是否分享给朋友？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('暂不分享'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              _showShareDialog(context);
            },
            child: const Text('分享'),
          ),
        ],
      ),
    );
  }

  void _showShareDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('分享计划'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: '接收用户',
                hintText: '输入用户ID或邮箱',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int>(
              value: 7,
              decoration: const InputDecoration(
                labelText: '有效期',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 1, child: Text('1天')),
                DropdownMenuItem(value: 7, child: Text('7天')),
                DropdownMenuItem(value: 30, child: Text('30天')),
                DropdownMenuItem(value: 0, child: Text('永久')),
              ],
              onChanged: (value) {},
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              // TODO: 生成分享链接
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('分享链接已生成')),
              );
            },
            child: const Text('生成链接'),
          ),
        ],
      ),
    );
  }
}
