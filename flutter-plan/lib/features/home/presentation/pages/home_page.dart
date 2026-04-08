import 'dart:ui';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import 'package:flutter_plan/core/services/route_planning_service.dart';
import 'package:flutter_plan/features/plan/domain/models/travel_plan.dart';
import '../providers/plan_query_provider.dart';
import '../widgets/home_map_view.dart';
import '../widgets/plan_input_section.dart';
import '../widgets/places_section.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  static const double _sheetMinSize = 0.12;
  static const double _sheetInitialSize = 0.16;
  static const double _sheetPeekSize = 0.24;
  static const double _sheetExpandedSize = 0.48;
  static const double _sheetMaxSize = 0.88;

  final DraggableScrollableController _sheetController =
      DraggableScrollableController();

  bool _isFullscreen = false;
  HomeMapCoordinate? _currentLocation;
  String? _lastRouteDebugSignature;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.listenManual(planQueryProvider, (prev, next) {
        final becamePlanReady =
            prev?.phase != next.phase && next.phase == PlanQueryPhase.planReady;
        if (becamePlanReady && !_isFullscreen && _sheetController.isAttached) {
          _sheetController.animateTo(
            _sheetExpandedSize,
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOut,
          );
        }
      });
      unawaited(_goToCurrentLocation());
    });
  }

  @override
  void dispose() {
    _sheetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(planQueryProvider);
    final placeMarkers = _buildPlaceMarkers(state);
    final routePoints = _buildRoutePoints(state, placeMarkers);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final usePlatformNativeMap = defaultTargetPlatform == TargetPlatform.iOS;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF07131F) : const Color(0xFFEAF2FB),
      body: Stack(
        children: [
          Positioned.fill(
            child: HomeMapView(
              places: placeMarkers,
              routePoints: routePoints,
              currentLocation: _currentLocation,
              isFullscreen: _isFullscreen,
              usePlatformNativeMap: usePlatformNativeMap,
              onToggleFullscreen: _toggleFullscreen,
              onRequestCurrentLocation: _goToCurrentLocation,
            ),
          ),
          if (!_isFullscreen)
            Positioned(
              top: MediaQuery.of(context).padding.top + 14,
              left: 16,
              right: 84,
              child: Align(
                alignment: Alignment.topLeft,
                child: _MapHeaderCard(
                  state: state,
                  placeCount: placeMarkers.length,
                ),
              ),
            ),
          if (!_isFullscreen)
            DraggableScrollableSheet(
              controller: _sheetController,
              initialChildSize: _sheetInitialSize,
              minChildSize: _sheetMinSize,
              maxChildSize: _sheetMaxSize,
              snap: true,
              snapSizes: const [
                _sheetMinSize,
                _sheetInitialSize,
                _sheetPeekSize,
                _sheetExpandedSize,
                _sheetMaxSize,
              ],
              builder: (context, scrollController) {
                return _BottomPanel(
                  scrollController: scrollController,
                  sheetController: _sheetController,
                );
              },
            ),
        ],
      ),
    );
  }

  void _toggleFullscreen() {
    setState(() {
      _isFullscreen = !_isFullscreen;
    });
    if (!_isFullscreen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_sheetController.isAttached) {
          _sheetController.animateTo(
            _sheetInitialSize,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  Future<void> _goToCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      if (!mounted) return;
      setState(() {
        _currentLocation = HomeMapCoordinate(
          latitude: position.latitude,
          longitude: position.longitude,
        );
      });
    } catch (error) {
      debugPrint('[HomePage] 获取当前位置失败: $error');
    }
  }

  List<HomeMapPlaceMarker> _buildPlaceMarkers(PlanQueryState state) {
    final plan = state.selectedPlan;
    if (plan != null) {
      final locations = _orderedActiveLocations(plan);
      if (locations.isNotEmpty) {
        return [
          for (int i = 0; i < locations.length; i++)
            HomeMapPlaceMarker(
              index: i + 1,
              name: locations[i].name,
              coordinate: HomeMapCoordinate(
                latitude: locations[i].latitude,
                longitude: locations[i].longitude,
              ),
            ),
        ];
      }
    }

    return [
      for (int i = 0; i < state.selectedCandidates.length; i++)
        HomeMapPlaceMarker(
          index: i + 1,
          name: state.selectedCandidates[i].name,
          coordinate: HomeMapCoordinate(
            latitude: state.selectedCandidates[i].latitude,
            longitude: state.selectedCandidates[i].longitude,
          ),
        ),
    ];
  }

  List<TravelLocation> _orderedActiveLocations(TravelPlan plan) {
    final activeLocations = plan.locations
        .where((location) => !location.isDeleted)
        .toList(growable: false);
    if (activeLocations.isEmpty) return const [];

    final byId = {
      for (final location in activeLocations) location.id: location,
    };
    final ordered = <TravelLocation>[];
    final consumedIds = <String>{};

    void appendLocationId(String? locationId) {
      if (locationId == null || !consumedIds.add(locationId)) return;
      final location = byId[locationId];
      if (location != null) ordered.add(location);
    }

    for (final locationId in plan.orderedPlaceIds) {
      appendLocationId(locationId);
    }

    final sortedDays = plan.dailyItineraries.toList(growable: false)
      ..sort((a, b) => a.day.compareTo(b.day));
    for (final day in sortedDays) {
      for (final locationId in day.locationIds) {
        appendLocationId(locationId);
      }
    }

    final remaining = activeLocations
        .where((location) => !consumedIds.contains(location.id))
        .toList();
    remaining.sort((a, b) {
      final ao = a.order ?? 1 << 20;
      final bo = b.order ?? 1 << 20;
      if (ao != bo) return ao.compareTo(bo);
      return a.name.compareTo(b.name);
    });
    ordered.addAll(remaining);
    return ordered;
  }

  List<HomeMapCoordinate> _buildRoutePoints(
    PlanQueryState state,
    List<HomeMapPlaceMarker> placeMarkers,
  ) {
    final overview =
        decodeVroomPolylineGeometry(state.vroomResponse?.overviewGeometry);
    if (overview.length >= 2) {
      final points = overview
          .map(
            (point) => HomeMapCoordinate(
              latitude: point[1],
              longitude: point[0],
            ),
          )
          .toList(growable: false);
      _logRouteSelection(
        'overviewGeometry',
        points.length,
        placeMarkers.length,
      );
      return points;
    }

    final plan = state.selectedPlan;
    final planOverview = decodeVroomPolylineGeometry(plan?.overviewGeometry);
    if (planOverview.length >= 2) {
      final points = planOverview
          .map(
            (point) => HomeMapCoordinate(
              latitude: point[1],
              longitude: point[0],
            ),
          )
          .toList(growable: false);
      _logRouteSelection(
        'selectedPlan.overviewGeometry',
        points.length,
        placeMarkers.length,
      );
      return points;
    }

    if (plan != null && plan.routes.isNotEmpty) {
      final points = <HomeMapCoordinate>[];
      for (final route in _orderedPlanRoutes(plan)) {
        final decodedGeometry = decodeVroomPolylineGeometry(
          route.geometry,
          fallbackStart: route.points.isNotEmpty
              ? [
                  route.points.first.longitude,
                  route.points.first.latitude,
                ]
              : null,
          fallbackEnd: route.points.length > 1
              ? [
                  route.points.last.longitude,
                  route.points.last.latitude,
                ]
              : null,
        );
        final routePoints = decodedGeometry.length >= 2
            ? decodedGeometry
                .map(
                  (point) => HomeMapCoordinate(
                    latitude: point[1],
                    longitude: point[0],
                  ),
                )
                .toList(growable: false)
            : route.points
                .map(
                  (point) => HomeMapCoordinate(
                    latitude: point.latitude,
                    longitude: point.longitude,
                  ),
                )
                .toList(growable: false);
        for (final next in routePoints) {
          if (points.isNotEmpty && _samePoint(points.last, next)) {
            continue;
          }
          points.add(next);
        }
      }
      if (points.length >= 2) {
        _logRouteSelection(
          'selectedPlan.routes',
          points.length,
          placeMarkers.length,
        );
        return points;
      }
    }

    final vroom = state.vroomResponse;
    if (vroom != null && vroom.routes.isNotEmpty) {
      final points = <HomeMapCoordinate>[];
      for (final route in vroom.routes) {
        final decoded = extractVroomRouteCoordinates(route);
        for (final point in decoded) {
          if (point.length < 2) continue;
          final next = HomeMapCoordinate(
            latitude: point[1],
            longitude: point[0],
          );
          if (points.isNotEmpty && _samePoint(points.last, next)) {
            continue;
          }
          points.add(next);
        }
      }
      if (points.length >= 2) {
        _logRouteSelection('vroom.routes', points.length, placeMarkers.length);
        return points;
      }
    }

    if (state.selectedPlan == null &&
        state.phase != PlanQueryPhase.error &&
        placeMarkers.length >= 2) {
      final points = placeMarkers
          .map((marker) => marker.coordinate)
          .toList(growable: false);
      _logRouteSelection(
        'straight_line_fallback',
        points.length,
        placeMarkers.length,
      );
      return points;
    }

    _logRouteSelection('empty', 0, placeMarkers.length);
    return const [];
  }

  List<TravelRoute> _orderedPlanRoutes(TravelPlan plan) {
    if (plan.routes.length <= 1) return plan.routes;

    final keyedRoutes = plan.routes
        .asMap()
        .entries
        .map(
          (entry) => (
            key: _routeStableKey(entry.key, entry.value),
            route: entry.value,
          ),
        )
        .toList(growable: false);
    final routeByKey = {
      for (final entry in keyedRoutes) entry.key: entry.route,
    };
    final routeKeyById = {
      for (final entry in keyedRoutes)
        if (entry.route.id.trim().isNotEmpty) entry.route.id: entry.key,
    };
    final pairKeys = <String, List<String>>{};
    for (final entry in keyedRoutes) {
      final route = entry.route;
      (pairKeys['${route.fromLocationId}->${route.toLocationId}'] ??= [])
          .add(entry.key);
    }

    final orderedKeys = <String>[];
    final consumedKeys = <String>{};

    void appendRouteKey(String? key) {
      if (key == null || !consumedKeys.add(key)) return;
      orderedKeys.add(key);
    }

    // 优先使用 orderedPlaceIds（TSP 最优顺序，经典计划由 task 预生成）
    final visitOrder = plan.orderedPlaceIds.isNotEmpty
        ? plan.orderedPlaceIds
        : () {
            final ids = <String>[];
            final seen = <String>{};
            final sortedDays = plan.dailyItineraries.toList()
              ..sort((a, b) => a.day.compareTo(b.day));
            for (final day in sortedDays) {
              for (final routeId in day.routeIds) {
                appendRouteKey(routeKeyById[routeId]);
              }
              for (final id in day.locationIds) {
                if (seen.add(id)) ids.add(id);
              }
            }
            return ids;
          }();

    for (int i = 0; i < visitOrder.length - 1; i++) {
      final directKey = _takeFirstUnconsumed(
        pairKeys['${visitOrder[i]}->${visitOrder[i + 1]}'],
        consumedKeys,
      );
      appendRouteKey(directKey);
    }

    for (final entry in keyedRoutes) {
      appendRouteKey(entry.key);
    }

    return orderedKeys
        .map((key) => routeByKey[key])
        .whereType<TravelRoute>()
        .toList(growable: false);
  }

  String _routeStableKey(int index, TravelRoute route) {
    final routeId = route.id.trim();
    if (routeId.isNotEmpty) return routeId;
    return 'route_$index:${route.fromLocationId}->${route.toLocationId}';
  }

  String? _takeFirstUnconsumed(List<String>? keys, Set<String> consumedKeys) {
    if (keys == null || keys.isEmpty) return null;
    for (final key in keys) {
      if (!consumedKeys.contains(key)) return key;
    }
    return null;
  }

  bool _samePoint(HomeMapCoordinate a, HomeMapCoordinate b) {
    return (a.latitude - b.latitude).abs() < 1e-9 &&
        (a.longitude - b.longitude).abs() < 1e-9;
  }

  void _logRouteSelection(String source, int points, int places) {
    final signature = '$source::$points::$places';
    if (_lastRouteDebugSignature == signature) return;
    _lastRouteDebugSignature = signature;
    debugPrint(
      '[HomePage] route source=$source points=$points places=$places',
    );
  }
}

class _BottomPanel extends ConsumerStatefulWidget {
  const _BottomPanel({
    required this.scrollController,
    required this.sheetController,
  });

  final ScrollController scrollController;
  final DraggableScrollableController sheetController;

  @override
  ConsumerState<_BottomPanel> createState() => _BottomPanelState();
}

class _BottomPanelState extends ConsumerState<_BottomPanel> {
  static const List<double> _snapSizes = [
    _HomePageState._sheetMinSize,
    _HomePageState._sheetInitialSize,
    _HomePageState._sheetPeekSize,
    _HomePageState._sheetExpandedSize,
    _HomePageState._sheetMaxSize,
  ];

  double _currentSheetSize = _HomePageState._sheetInitialSize;
  double? _dragStartSize;

  @override
  void initState() {
    super.initState();
    widget.sheetController.addListener(_handleSheetSizeChanged);
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _handleSheetSizeChanged());
  }

  @override
  void didUpdateWidget(covariant _BottomPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sheetController == widget.sheetController) return;
    oldWidget.sheetController.removeListener(_handleSheetSizeChanged);
    widget.sheetController.addListener(_handleSheetSizeChanged);
    _handleSheetSizeChanged();
  }

  @override
  void dispose() {
    widget.sheetController.removeListener(_handleSheetSizeChanged);
    super.dispose();
  }

  void _handleSheetSizeChanged() {
    final next = widget.sheetController.isAttached
        ? widget.sheetController.size
        : _HomePageState._sheetInitialSize;
    if ((next - _currentSheetSize).abs() < 0.0001 || !mounted) return;
    setState(() {
      _currentSheetSize = next;
    });
  }

  void _onHandleDragUpdate(DragUpdateDetails details) {
    if (!widget.sheetController.isAttached) return;
    final screenHeight = MediaQuery.sizeOf(context).height;
    if (screenHeight <= 0) return;

    final next =
        (_currentSheetSize - (details.primaryDelta ?? 0) / screenHeight).clamp(
      _HomePageState._sheetMinSize,
      _HomePageState._sheetMaxSize,
    );
    widget.sheetController.jumpTo(next);
  }

  void _onHandleDragStart(DragStartDetails details) {
    if (!widget.sheetController.isAttached) return;
    _dragStartSize = widget.sheetController.size;
  }

  void _onHandleDragEnd(DragEndDetails details) {
    if (!widget.sheetController.isAttached) return;

    final velocity = details.primaryVelocity ?? 0;
    final current = widget.sheetController.size;
    double target = _nearestSnap(current);
    final dragStartSize = _dragStartSize;
    _dragStartSize = null;

    if (velocity.abs() > 260) {
      final sorted = List<double>.from(_snapSizes)..sort();
      if (velocity < 0) {
        for (final snap in sorted) {
          if (snap > current + 0.01) {
            target = snap;
            break;
          }
        }
      } else {
        for (final snap in sorted.reversed) {
          if (snap < current - 0.01) {
            target = snap;
            break;
          }
        }
      }
    } else if (dragStartSize != null) {
      final dragDelta = current - dragStartSize;
      if (dragDelta.abs() > 0.035) {
        target =
            dragDelta > 0 ? _nextSnapAbove(current) : _nextSnapBelow(current);
      }
    }

    widget.sheetController.animateTo(
      target,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutQuart,
    );
  }

  double _nearestSnap(double current) {
    var target = _snapSizes.first;
    var minDistance = (current - target).abs();
    for (final snap in _snapSizes.skip(1)) {
      final distance = (current - snap).abs();
      if (distance < minDistance) {
        minDistance = distance;
        target = snap;
      }
    }
    return target;
  }

  double _nextSnapAbove(double current) {
    for (final snap in _snapSizes) {
      if (snap > current + 0.01) return snap;
    }
    return _snapSizes.last;
  }

  double _nextSnapBelow(double current) {
    for (final snap in _snapSizes.reversed) {
      if (snap < current - 0.01) return snap;
    }
    return _snapSizes.first;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(planQueryProvider);
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final keyboardInset = MediaQuery.of(context).viewInsets.bottom;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isKeyboardVisible = keyboardInset > 0;
    final isCompact = _currentSheetSize <= 0.20 || isKeyboardVisible;
    final showQuickStart = _currentSheetSize > 0.28 && !isKeyboardVisible;
    final panelColor = isDark
        ? const Color(0xFF0D1A28).withValues(alpha: 0.86)
        : Colors.white.withValues(alpha: 0.76);
    final panelBorder = isDark
        ? const Color(0xFF284157).withValues(alpha: 0.9)
        : Colors.white.withValues(alpha: 0.68);
    final panelShadow = isDark
        ? Colors.black.withValues(alpha: 0.34)
        : const Color(0xFF274C77).withValues(alpha: 0.14);

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          decoration: BoxDecoration(
            color: panelColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border.all(color: panelBorder),
            boxShadow: [
              BoxShadow(
                color: panelShadow,
                blurRadius: 28,
                offset: const Offset(0, -8),
              ),
            ],
          ),
          child: ScrollConfiguration(
            behavior: _NoGlowScrollBehavior(),
            child: CustomScrollView(
              controller: widget.scrollController,
              slivers: [
                SliverToBoxAdapter(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onVerticalDragStart: _onHandleDragStart,
                    onVerticalDragUpdate: _onHandleDragUpdate,
                    onVerticalDragEnd: _onHandleDragEnd,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10, bottom: 4),
                      child: Center(
                        child: Container(
                          width: 42,
                          height: 5,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.outlineVariant.withValues(
                              alpha: 0.9,
                            ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: PlanInputSection(
                    onSubmit: (text) => ref
                        .read(planQueryProvider.notifier)
                        .submitTextQuery(text),
                    dense: isCompact,
                    showQuickStart: showQuickStart,
                  ),
                ),
                if (state.selectedCandidates.isNotEmpty)
                  const SliverToBoxAdapter(
                    child: PlacesSection(),
                  ),
                SliverPadding(
                  padding: EdgeInsets.only(bottom: bottomPadding + 4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MapHeaderCard extends StatelessWidget {
  const _MapHeaderCard({
    required this.state,
    required this.placeCount,
  });

  final PlanQueryState state;
  final int placeCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = isDark
        ? const Color(0xFF102132).withValues(alpha: 0.82)
        : Colors.white.withValues(alpha: 0.72);
    final borderColor = isDark
        ? const Color(0xFF2B445A).withValues(alpha: 0.92)
        : Colors.white.withValues(alpha: 0.74);
    final shadowColor = isDark
        ? Colors.black.withValues(alpha: 0.24)
        : const Color(0xFF355C7D).withValues(alpha: 0.12);
    final titleColor =
        isDark ? const Color(0xFFF2F7FC) : const Color(0xFF17324D);
    final subtitleColor =
        isDark ? const Color(0xFF9EB1C3) : const Color(0xFF4A6785);

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 260),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: borderColor),
            boxShadow: [
              BoxShadow(
                color: shadowColor,
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF67B7FF), Color(0xFF2E7CF6)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.map_outlined,
                  color: Colors.white,
                  size: 19,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _headlineForState(state),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: titleColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _subtitleForState(state, placeCount),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: subtitleColor,
                        height: 1.25,
                        fontWeight: FontWeight.w600,
                      ),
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

String _headlineForState(PlanQueryState state) {
  switch (state.phase) {
    case PlanQueryPhase.searching:
      return '正在生成地图路线';
    case PlanQueryPhase.planReady:
      return '行程已经落到地图上';
    case PlanQueryPhase.error:
      return '这次规划没有完成';
    case PlanQueryPhase.idle:
      return '从地图开始规划下一段旅行';
  }
}

String _subtitleForState(PlanQueryState state, int placeCount) {
  if (state.phase == PlanQueryPhase.planReady && placeCount > 0) {
    return '$placeCount 个地点已同步到路线视图';
  }
  if (state.phase == PlanQueryPhase.searching) {
    return '正在匹配地点、排序路径并拆分天数';
  }
  if (state.phase == PlanQueryPhase.error) {
    return state.errorMessage ?? '稍后再试，或换一个更明确的出行描述';
  }
  return '输入目的地、城市串联或一句旅行想法';
}

class _NoGlowScrollBehavior extends ScrollBehavior {
  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) =>
      child;
}
