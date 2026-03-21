import 'package:flutter/material.dart';
import 'package:flutter_plan/core/services/route_planning_service.dart';
import 'package:flutter_plan/features/plan/domain/models/travel_plan.dart';

/// Day-by-day timeline shown at the bottom of RoutePlanPage.
///
/// Displays a row of day chips at the top and a scrollable list of
/// waypoints for the currently selected day below.
class DayTimeline extends StatelessWidget {
  const DayTimeline({
    required this.plan,
    required this.selectedDay,
    required this.onDayChanged,
    this.vroomResponse,
    super.key,
  });

  final TravelPlan plan;
  final VroomResponse? vroomResponse;
  final int selectedDay;
  final ValueChanged<int> onDayChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final itineraries = plan.dailyItineraries;
    final locations = {for (final l in plan.locations) l.id: l};

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E2E) : Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Column(
        children: [
          // Pull handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 8, bottom: 4),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.black12,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Day tab chips
          if (itineraries.isNotEmpty)
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: itineraries.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final isSelected = i == selectedDay;
                  return GestureDetector(
                    onTap: () => onDayChanged(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? _dayColor(i)
                            : (isDark
                                ? const Color(0xFF2D2D44)
                                : const Color(0xFFF5F5F5)),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '第${i + 1}天',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.normal,
                          color: isSelected
                              ? Colors.white
                              : (isDark ? Colors.white70 : Colors.black87),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

          const SizedBox(height: 4),

          // Location list for selected day
          Expanded(
            child: itineraries.isEmpty
                ? _EmptyState(isDark: isDark)
                : _DayLocationList(
                    itinerary: itineraries[selectedDay],
                    locations: locations,
                    dayIndex: selectedDay,
                    vroomRoute: _getRouteForDay(selectedDay),
                    isDark: isDark,
                  ),
          ),
        ],
      ),
    );
  }

  VroomRoute? _getRouteForDay(int dayIndex) {
    if (vroomResponse == null) return null;
    try {
      return vroomResponse!.routes
          .firstWhere((r) => r.vehicleId - 1 == dayIndex);
    } catch (_) {
      return null;
    }
  }
}

// ─────────────────────────────────────────────────────────────

class _DayLocationList extends StatelessWidget {
  const _DayLocationList({
    required this.itinerary,
    required this.locations,
    required this.dayIndex,
    required this.isDark,
    this.vroomRoute,
  });

  final DailyItinerary itinerary;
  final Map<String, TravelLocation> locations;
  final int dayIndex;
  final VroomRoute? vroomRoute;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final locIds = itinerary.locationIds;
    if (locIds.isEmpty) {
      return _EmptyState(isDark: isDark);
    }

    // Build a step timing map: locationId → VroomStep
    final stepMap = <int, VroomStep>{};
    if (vroomRoute != null) {
      for (final step in vroomRoute!.steps) {
        if (step.type == VroomStepType.job && step.jobId != null) {
          stepMap[step.jobId!] = step;
        }
      }
    }

    final dayColor = _dayColor(dayIndex);

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      itemCount: locIds.length,
      itemBuilder: (context, i) {
        final loc = locations[locIds[i]];
        if (loc == null) return const SizedBox.shrink();

        // Get timing: stepMap key = job id (1-based index in original
        // locations list). We approximate by matching name/index if needed.
        final travelMinutes = _getTravelMinutes(i, vroomRoute);

        return _LocationTile(
          index: i,
          location: loc,
          dayColor: dayColor,
          travelMinutes: travelMinutes,
          isDark: isDark,
          isLast: i == locIds.length - 1,
        );
      },
    );
  }

  /// Approximate travel time to the i-th stop (in minutes).
  int? _getTravelMinutes(int index, VroomRoute? route) {
    if (route == null || index == 0) return null;
    final jobSteps = route.steps
        .where((s) => s.type == VroomStepType.job)
        .toList();
    if (index >= jobSteps.length) return null;
    final prev = jobSteps[index - 1];
    final curr = jobSteps[index];
    final diff = curr.arrival - prev.arrival - prev.duration;
    return (diff / 60).round();
  }
}

// ─────────────────────────────────────────────────────────────

class _LocationTile extends StatelessWidget {
  const _LocationTile({
    required this.index,
    required this.location,
    required this.dayColor,
    required this.isDark,
    required this.isLast,
    this.travelMinutes,
  });

  final int index;
  final TravelLocation location;
  final Color dayColor;
  final bool isDark;
  final bool isLast;
  final int? travelMinutes;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Travel time indicator between stops
        if (travelMinutes != null && travelMinutes! > 0)
          Padding(
            padding: const EdgeInsets.only(left: 19),
            child: Row(
              children: [
                Container(width: 2, height: 20, color: dayColor.withOpacity(0.4)),
                const SizedBox(width: 12),
                Icon(Icons.directions_car_outlined,
                    size: 12,
                    color: isDark ? Colors.white38 : Colors.black38),
                const SizedBox(width: 4),
                Text(
                  '$travelMinutes 分钟',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.white38 : Colors.black45,
                  ),
                ),
              ],
            ),
          ),

        // Location row
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Step number circle
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: dayColor,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Location name + coordinates
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    location.name,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${location.latitude.toStringAsFixed(4)}, '
                    '${location.longitude.toStringAsFixed(4)}',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? Colors.white38 : Colors.black45,
                    ),
                  ),
                ],
              ),
            ),

            // Pin icon
            Icon(
              Icons.location_on_outlined,
              size: 18,
              color: dayColor.withOpacity(0.7),
            ),
          ],
        ),

        // Connector line to next stop
        if (!isLast)
          Padding(
            padding: const EdgeInsets.only(left: 19),
            child: Container(
              width: 2,
              height: 16,
              color: dayColor.withOpacity(0.3),
            ),
          ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.isDark});
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        '该天没有行程安排',
        style: TextStyle(
          color: isDark ? Colors.white38 : Colors.black38,
          fontSize: 14,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────

/// Returns a distinct color for each day index.
Color _dayColor(int dayIndex) {
  const colors = [
    Color(0xFF2196F3), // blue
    Color(0xFFE91E63), // pink
    Color(0xFF4CAF50), // green
    Color(0xFFFF9800), // orange
    Color(0xFF9C27B0), // purple
    Color(0xFF00BCD4), // cyan
    Color(0xFFFF5722), // deep orange
  ];
  return colors[dayIndex % colors.length];
}
