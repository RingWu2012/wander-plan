import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/route_planning_service.dart';
import '../../../../features/plan/domain/models/travel_plan.dart';
import '../providers/plan_query_provider.dart';
import 'package:flutter_plan/core/utils/place_colors.dart';

// ─────────────────────────────────────────────────────────────
// 计划区 — 左侧日程导航栏 + 右侧每天行程
// ─────────────────────────────────────────────────────────────

class DailyPlanSection extends ConsumerWidget {
  const DailyPlanSection({
    super.key,
    required this.selectedPlan,
    required this.dailyItineraries,
  });

  final TravelPlan selectedPlan;
  final List<DailyItinerary> dailyItineraries;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(planQueryProvider);
    final activeDayIndex = state.activeDayIndex;
    final isLoading = state.phase == PlanQueryPhase.searching;
    final vroom = state.vroomResponse;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 1),

        // ── 标题行 ──────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 12, 4),
          child: Row(
            children: [
              Icon(Icons.calendar_today_outlined,
                  size: 18, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 6),
              Text(
                '行程计划',
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              if (dailyItineraries.isNotEmpty) ...[
                const SizedBox(width: 6),
                Text(
                  '共 ${dailyItineraries.length} 天',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ],
          ),
        ),

        // ── 生成 / 重新规划按钮 ───────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.tonal(
              onPressed: isLoading
                  ? null
                  : () => ref.read(planQueryProvider.notifier).requestPlanRoute(),
              child: isLoading
                  ? const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 16, height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 8),
                        Text('规划中…'),
                      ],
                    )
                  : Text(dailyItineraries.isEmpty ? '生成旅行计划' : '重新规划'),
            ),
          ),
        ),

        // ── 按天展示 ─────────────────────────────────────────
        if (dailyItineraries.isNotEmpty)
          _DayLayout(
            itineraries: dailyItineraries,
            plan: selectedPlan,
            activeDayIndex: activeDayIndex,
            vroomResponse: vroom,
            onDaySelected: (i) =>
                ref.read(planQueryProvider.notifier).setActiveDay(i),
          ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 左 + 右 布局（NavigationRail 式日程导航 + 内容区）
// ─────────────────────────────────────────────────────────────

class _DayLayout extends StatelessWidget {
  const _DayLayout({
    required this.itineraries,
    required this.plan,
    required this.activeDayIndex,
    required this.vroomResponse,
    required this.onDaySelected,
  });

  final List<DailyItinerary> itineraries;
  final TravelPlan plan;
  final int activeDayIndex;
  final VroomResponse? vroomResponse;
  final ValueChanged<int> onDaySelected;

  @override
  Widget build(BuildContext context) {
    final safeIndex = activeDayIndex.clamp(0, itineraries.length - 1);
    final activeColor = Theme.of(context).colorScheme.primary;

    return SizedBox(
      height: 260,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── 左侧：天数导航 ─────────────────────────────────
          if (itineraries.length > 1)
            Container(
              width: 54,
              decoration: BoxDecoration(
                border: Border(
                  right: BorderSide(color: Colors.grey.shade200, width: 1),
                ),
              ),
              child: SingleChildScrollView(
                child: Column(
                  children: itineraries.asMap().entries.map((e) {
                    final dayNum = e.value.day;
                    final isActive = e.key == safeIndex;
                    return InkWell(
                      onTap: () => onDaySelected(e.key),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: 54,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: isActive
                              ? activeColor.withAlpha(25)
                              : Colors.transparent,
                          border: isActive
                              ? Border(
                                  left: BorderSide(
                                      color: activeColor, width: 3))
                              : null,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '第',
                              style: TextStyle(
                                fontSize: 9,
                                color: isActive ? activeColor : Colors.grey,
                              ),
                            ),
                            Text(
                              '$dayNum',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: isActive
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isActive
                                    ? activeColor
                                    : Colors.grey.shade700,
                              ),
                            ),
                            Text(
                              '天',
                              style: TextStyle(
                                fontSize: 9,
                                color: isActive ? activeColor : Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),

          // ── 右侧：行程内容 ────────────────────────────────
          Expanded(
            child: vroomResponse != null &&
                    safeIndex < vroomResponse!.routes.length
                ? _VroomDayCard(
                    route: vroomResponse!.routes[safeIndex],
                    candidateNames: plan.locations
                        .map((l) => l.name)
                        .toList(),
                  )
                : _DayItineraryCard(
                    itinerary: itineraries[safeIndex],
                    plan: plan,
                  ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// VROOM 路线单天卡片
// ─────────────────────────────────────────────────────────────

class _VroomDayCard extends StatelessWidget {
  const _VroomDayCard({
    required this.route,
    required this.candidateNames,
  });

  final VroomRoute route;
  final List<String> candidateNames;

  @override
  Widget build(BuildContext context) {
    final steps = route.steps;
    final durationH = route.duration ~/ 3600;
    final durationM = (route.duration % 3600) ~/ 60;
    final distanceKm = route.distance / 1000;

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      children: [
        Row(
          children: [
            _StatChip(Icons.timer_outlined,
                '${durationH}h ${durationM}min'),
            const SizedBox(width: 8),
            _StatChip(Icons.straighten,
                '${distanceKm.toStringAsFixed(1)} km'),
          ],
        ),
        const SizedBox(height: 8),
        ...steps.asMap().entries.map((e) {
          final step = e.value;
          return _VroomStepTile(
            step: step,
            index: e.key,
            candidateNames: candidateNames,
            isLast: e.key == steps.length - 1,
          );
        }),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip(this.icon, this.label);
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: Colors.grey),
        const SizedBox(width: 3),
        Text(label,
            style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }
}

class _VroomStepTile extends StatelessWidget {
  const _VroomStepTile({
    required this.step,
    required this.index,
    required this.candidateNames,
    required this.isLast,
  });

  final VroomStep step;
  final int index;
  final List<String> candidateNames;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    late final String name;
    late final IconData icon;
    late final Color dotColor;

    switch (step.type) {
      case VroomStepType.start:
        name = step.description ?? '出发地';
        icon = Icons.radio_button_checked;
        dotColor = Colors.green;
        break;
      case VroomStepType.end:
        name = step.description ?? '返回出发地';
        icon = Icons.flag;
        dotColor = Colors.blue;
        break;
      case VroomStepType.job:
        final jobIdx = (step.jobId ?? 1) - 1;
        name = step.description ??
            (jobIdx >= 0 && jobIdx < candidateNames.length
                ? candidateNames[jobIdx]
                : '地点 ${step.jobId}');
        icon = Icons.place;
        dotColor = placeColor(jobIdx);
        break;
    }

    final arrivalMin = step.arrival ~/ 60;
    final arrH = arrivalMin ~/ 60;
    final arrM = arrivalMin % 60;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 20,
            child: Column(
              children: [
                Icon(icon, size: 14, color: dotColor),
                if (!isLast)
                  Expanded(
                    child:
                        Container(width: 1.5, color: Colors.grey.shade300),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600)),
                  if (step.type == VroomStepType.job)
                    Text(
                      '出发后 ${arrH}h ${arrM}min · 停留约1h',
                      style:
                          const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// TravelPlan 单天卡片（回退方案）
// ─────────────────────────────────────────────────────────────

class _DayItineraryCard extends StatelessWidget {
  const _DayItineraryCard({required this.itinerary, required this.plan});

  final DailyItinerary itinerary;
  final TravelPlan plan;

  @override
  Widget build(BuildContext context) {
    final locations = itinerary.locationIds
        .map((id) {
          try {
            return plan.locations.firstWhere((l) => l.id == id);
          } catch (_) {
            return null;
          }
        })
        .whereType<TravelLocation>()
        .toList();

    final hours = itinerary.totalDuration ~/ 60;
    final minutes = itinerary.totalDuration % 60;

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      children: [
        Text(
          '预计耗时：${hours}h${minutes > 0 ? " ${minutes}min" : ""}',
          style: const TextStyle(fontSize: 11, color: Colors.grey),
        ),
        const SizedBox(height: 6),
        ...locations.asMap().entries.map((e) {
          final loc = e.value;
          final isLast = e.key == locations.length - 1;
          int? travelMin;
          if (!isLast && e.key + 1 < locations.length) {
            final next = locations[e.key + 1];
            try {
              final route = plan.routes.firstWhere(
                (r) =>
                    r.fromLocationId == loc.id &&
                    r.toLocationId == next.id,
              );
              travelMin = route.duration;
            } catch (_) {}
          }
          return _TimelineItem(
            location: loc,
            index: e.key,
            travelMinutesToNext: travelMin,
            isLast: isLast,
          );
        }),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 时间线条目
// ─────────────────────────────────────────────────────────────

class _TimelineItem extends StatelessWidget {
  const _TimelineItem({
    required this.location,
    required this.index,
    this.travelMinutesToNext,
    required this.isLast,
  });

  final TravelLocation location;
  final int index;
  final int? travelMinutesToNext;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final dotColor = placeColor(index);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 20,
            child: Column(
              children: [
                Container(
                  width: 11,
                  height: 11,
                  decoration:
                      BoxDecoration(color: dotColor, shape: BoxShape.circle),
                ),
                if (!isLast)
                  Expanded(
                    child:
                        Container(width: 1.5, color: Colors.grey.shade300),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(location.name,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600)),
                  const Text('逗留约 60 分钟',
                      style:
                          TextStyle(fontSize: 11, color: Colors.grey)),
                  if (travelMinutesToNext != null)
                    Text(
                      '→ 行程约 ${travelMinutesToNext! >= 60 ? "${travelMinutesToNext! ~/ 60}h ${travelMinutesToNext! % 60}min" : "${travelMinutesToNext}min"}',
                      style: const TextStyle(
                          fontSize: 11, color: Colors.blueGrey),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
