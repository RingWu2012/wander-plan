import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:flutter_plan/core/services/geo_search_service.dart';
import 'package:flutter_plan/core/theme/theme_provider.dart';
import '../../../map/presentation/providers/map_provider.dart';
import '../../../plan/domain/models/travel_plan.dart';
import '../providers/plan_query_provider.dart';
import '../controllers/home_map_controller.dart';
import '../widgets/plan_input_section.dart';
import '../widgets/places_section.dart';
import '../widgets/recent_drafts_section.dart';

/// 首页
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage>
    with WidgetsBindingObserver {
  late final HomeMapController _ctrl;
  bool _mapStyleReady = false;
  Future<void> _mapSyncQueue = Future<void>.value();
  TravelPlan? _lastStablePlan;

  @override
  void initState() {
    super.initState();
    _ctrl = HomeMapController();
    _ctrl.addListener(() => setState(() {}));
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // 加载初始样式
      _refreshStyle();

      // 主题变更时重新加载样式
      ref.listenManual(appThemeModeProvider, (prev, next) {
        if (prev != next) _refreshStyle();
      });

      // plan 就绪后自动展开面板（保留在首页编辑，不再隐式跳页）
      ref.listenManual(planQueryProvider, (prev, next) {
        final becamePlanReady =
            prev?.phase != next.phase && next.phase == PlanQueryPhase.planReady;
        if (becamePlanReady) _ctrl.expandSheet();
        unawaited(_queueHomeMapSync(next));
      });
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ctrl.dispose();
    super.dispose();
  }

  /// 系统亮度变化时自动刷新样式（跨随系统时有效）
  @override
  void didChangePlatformBrightness() {
    if (ref.read(appThemeModeProvider) == AppThemeMode.system) {
      _refreshStyle();
    }
  }

  void _refreshStyle() {
    _mapStyleReady = false;
    final isDark = _ctrl.computeIsDark(ref.read(appThemeModeProvider), context);
    _ctrl.refreshMapStyle(isDark: isDark, isMounted: mounted);
  }

  // ── 界面构建 ──────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // ── 地图（全屏铺底）─────────────────────────────
          Positioned.fill(
            child: _ctrl.mapStyleString == null
                ? Container(
                    color: _ctrl.computeIsDark(
                      ref.read(appThemeModeProvider),
                      context,
                    )
                        ? const Color(0xff1a1a2e)
                        : const Color(0xfff8f4f0),
                    child: const Center(child: CircularProgressIndicator()),
                  )
                : MapLibreMap(
                    styleString: _ctrl.mapStyleString!,
                    initialCameraPosition: CameraPosition(
                      target: LatLng(
                        HomeMapController.defaultCenter.latitude,
                        HomeMapController.defaultCenter.longitude,
                      ),
                      zoom: HomeMapController.defaultZoom,
                    ),
                    onMapCreated: _onMapCreated,
                    onStyleLoadedCallback: _onStyleLoaded,
                    myLocationEnabled: true,
                    myLocationTrackingMode: MyLocationTrackingMode.tracking,
                    myLocationRenderMode: MyLocationRenderMode.compass,
                    trackCameraPosition: true,
                    compassEnabled: false,
                    rotateGesturesEnabled: false,
                    scrollGesturesEnabled: true,
                    tiltGesturesEnabled: false,
                    zoomGesturesEnabled: true,
                  ),
          ),

          // 地图加载占位（样式已就绪但 map 初始化中）
          if (_ctrl.mapStyleString != null && _ctrl.isMapLoading)
            Container(
              color:
                  _ctrl.computeIsDark(ref.read(appThemeModeProvider), context)
                      ? const Color(0xff1a1a2e)
                      : Colors.grey[200],
              child: const Center(child: CircularProgressIndicator()),
            ),

          // 地图错误提示
          if (_ctrl.mapError != null)
            _MapErrorOverlay(message: _ctrl.mapError!),

          // ── 地图浮层按钮（右上角：全屏 + 定位）────────────────
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            right: 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _MapIconButton(
                  icon: _ctrl.isFullscreen
                      ? Icons.fullscreen_exit
                      : Icons.fullscreen,
                  tooltip: _ctrl.isFullscreen ? '退出全屏' : '全屏',
                  onTap: _ctrl.toggleFullscreen,
                ),
                const SizedBox(height: 10),
                _MapIconButton(
                  icon: Icons.my_location,
                  tooltip: '回到当前位置',
                  onTap: _goToCurrentLocation,
                ),
              ],
            ),
          ),

          // ── 底部可拖拽面板（全屏时隐藏）──────────────────────
          if (!_ctrl.isFullscreen)
            DraggableScrollableSheet(
              controller: _ctrl.sheetController,
              initialChildSize: HomeMapController.kSheetInitialSize,
              minChildSize: HomeMapController.kSheetMinSize,
              maxChildSize: HomeMapController.kSheetMaxSize,
              snap: true,
              snapSizes: const [
                HomeMapController.kSheetMinSize,
                HomeMapController.kSheetInitialSize,
                0.45,
                HomeMapController.kSheetMaxSize,
              ],
              builder: (context, scrollController) {
                return _BottomPanel(
                  scrollController: scrollController,
                  sheetController: _ctrl.sheetController,
                );
              },
            ),
        ],
      ),
    );
  }

  void _onMapCreated(MapLibreMapController controller) {
    _mapStyleReady = false;
    _ctrl.onMapCreated(
      controller,
      registerProviders: (c) {
        ref.read(mapControllerProvider.notifier).state = c;
        ref.read(mapStateProvider.notifier).setMapReady(true);
        ref
            .read(mapStateProvider.notifier)
            .updateZoom(HomeMapController.defaultZoom);
        ref.read(mapStateProvider.notifier).updateCurrentLocation(
              HomeMapController.defaultCenter.latitude,
              HomeMapController.defaultCenter.longitude,
            );
      },
      requestLocation: _requestLocationPermission,
    );
    unawaited(_queueHomeMapSync(ref.read(planQueryProvider)));
  }

  void _onStyleLoaded() {
    _mapStyleReady = true;
    _ctrl.onStyleLoaded(ref.read(planQueryProvider));
    unawaited(_queueHomeMapSync(ref.read(planQueryProvider)));
  }

  Future<void> _queueHomeMapSync(PlanQueryState state) {
    _mapSyncQueue = _mapSyncQueue
        .then((_) => _syncRouteToHomeMap(state))
        .catchError((Object error, StackTrace stackTrace) {
      debugPrint('[HomePage] 地图同步失败: $error');
      debugPrintStack(
        label: '[HomePage] 地图同步失败堆栈',
        stackTrace: stackTrace,
      );
    });
    return _mapSyncQueue;
  }

  Future<void> _syncRouteToHomeMap(PlanQueryState state) async {
    if (!_mapStyleReady || !_ctrl.layerController.isAttached) return;
    await _ctrl.layerController.ensureBaseLayers();
    if (state.selectedCandidates.isEmpty) {
      _lastStablePlan = null;
      await _ctrl.layerController.clearAll();
      return;
    }

    if (state.selectedCandidates.length < 2) {
      await _ctrl.layerController.loadRoute(
        _previewPlanFromCandidates(state.selectedCandidates),
        candidates: state.selectedCandidates,
        focusedPlaceId: state.selectedPlaceId,
        activeDayIndex: state.activeDayIndex,
      );
      return;
    }

    if (state.phase == PlanQueryPhase.planReady && state.selectedPlan != null) {
      _lastStablePlan = state.selectedPlan;
      await _ctrl.layerController.loadRoute(
        state.selectedPlan!,
        vroomResponse: state.vroomResponse,
        candidates: state.selectedCandidates,
        focusedPlaceId: state.selectedPlaceId,
        activeDayIndex: state.activeDayIndex,
      );
      return;
    }

    // 重算中保留最后一次成功路线，避免“添加地点后旧路线闪退/消失”。
    if (state.phase == PlanQueryPhase.searching && _lastStablePlan != null) {
      return;
    }

    // 错误态也尽量保留已有稳定路线，避免地图被清空。
    if (state.phase == PlanQueryPhase.error && _lastStablePlan != null) {
      return;
    }

    await _ctrl.layerController.loadRoute(
      _previewPlanFromCandidates(state.selectedCandidates),
      candidates: state.selectedCandidates,
      focusedPlaceId: state.selectedPlaceId,
      activeDayIndex: state.activeDayIndex,
    );
  }

  TravelPlan _previewPlanFromCandidates(List<GeoCandidate> candidates) {
    final locations = <TravelLocation>[];
    for (int i = 0; i < candidates.length; i++) {
      final c = candidates[i];
      locations.add(
        TravelLocation(
          id: 'preview_${i + 1}',
          name: c.name,
          latitude: c.latitude,
          longitude: c.longitude,
        ),
      );
    }
    return TravelPlan(
      id: 'preview',
      title: '预览地点',
      userId: 'local',
      locations: locations,
      routes: const [],
      dailyItineraries: const [],
    );
  }

  Future<void> _goToCurrentLocation() async {
    try {
      await ref.read(mapStateProvider.notifier).moveToCurrentLocation();
    } catch (e) {
      debugPrint('定位失败: $e');
    }
  }

  Future<void> _requestLocationPermission() async {
    await _ctrl.requestLocationPermission(
      onLocationObtained: (lat, lng) {
        ref.read(mapStateProvider.notifier).updateCurrentLocation(lat, lng);
      },
      onError: _ctrl.setMapError,
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 底部面板（内容 + 固定输入栏）
// ─────────────────────────────────────────────────────────────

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
    HomeMapController.kSheetMinSize,
    HomeMapController.kSheetInitialSize,
    0.45,
    HomeMapController.kSheetMaxSize,
  ];

  Offset? _dragStartOffset;
  double? _dragStartSheetSize;
  bool _draggingSheetFromInput = false;

  void _resetInputDragState() {
    _dragStartOffset = null;
    _dragStartSheetSize = null;
    _draggingSheetFromInput = false;
  }

  void _onInputPointerDown(PointerDownEvent event) {
    if (!widget.sheetController.isAttached) return;
    _dragStartOffset = event.position;
    _dragStartSheetSize = widget.sheetController.size;
    _draggingSheetFromInput = false;
  }

  void _onInputPointerMove(PointerMoveEvent event) {
    final startOffset = _dragStartOffset;
    final startSize = _dragStartSheetSize;
    if (startOffset == null || startSize == null) return;
    if (!widget.sheetController.isAttached) return;

    final delta = event.position - startOffset;
    if (!_draggingSheetFromInput) {
      final vertical = delta.dy.abs();
      final horizontal = delta.dx.abs();
      if (vertical < 8 || vertical <= horizontal) return;
      _draggingSheetFromInput = true;
      FocusManager.instance.primaryFocus?.unfocus();
    }

    final screenHeight = MediaQuery.sizeOf(context).height;
    if (screenHeight <= 0) return;

    final next = (startSize - delta.dy / screenHeight).clamp(
      HomeMapController.kSheetMinSize,
      HomeMapController.kSheetMaxSize,
    );
    widget.sheetController.jumpTo(next);
  }

  void _onInputPointerUp(PointerUpEvent _) {
    if (!_draggingSheetFromInput || !widget.sheetController.isAttached) {
      _resetInputDragState();
      return;
    }
    final current = widget.sheetController.size;
    var target = _snapSizes.first;
    var minDistance = (current - target).abs();
    for (final snap in _snapSizes.skip(1)) {
      final distance = (current - snap).abs();
      if (distance < minDistance) {
        minDistance = distance;
        target = snap;
      }
    }
    widget.sheetController.animateTo(
      target,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
    );
    _resetInputDragState();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(planQueryProvider);

    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 14,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      // 用 Column + Expanded(CustomScrollView) 代替 NestedScrollView：
      // - 输入框在 Column 顶部，高度自适应（不受滚动影响）
      // - 剩余空间整个交给 CustomScrollView，高度动态变化也不影响滚动
      child: ScrollConfiguration(
        behavior: _NoGlowScrollBehavior(),
        child: Column(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onVerticalDragEnd: (details) {
                final velocity = details.primaryVelocity ?? 0;
                if (!widget.sheetController.isAttached) return;
                if (velocity < -80) {
                  widget.sheetController.animateTo(
                    HomeMapController.kSheetMaxSize,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                  );
                } else if (velocity > 80) {
                  widget.sheetController.animateTo(
                    HomeMapController.kSheetMinSize,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                  );
                }
              },
              child: Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 2),
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .outlineVariant
                        .withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
            // 输入框：永远在顶部，单行高度固定不破坏滚动
            Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: _onInputPointerDown,
              onPointerMove: _onInputPointerMove,
              onPointerUp: _onInputPointerUp,
              onPointerCancel: (_) => _resetInputDragState(),
              child: PlanInputSection(
                onSubmit: (text) =>
                    ref.read(planQueryProvider.notifier).submitTextQuery(text),
              ),
            ),
            RecentDraftsSection(
              compact: state.hasEditor || state.selectedCandidates.isNotEmpty,
            ),

            // 内容滚动区：占满剩余空间
            Expanded(
              child: CustomScrollView(
                controller: widget.scrollController,
                slivers: [
                  // 已有草稿时持续展示地点列表，避免请求中面板闪退
                  if (state.hasEditor && state.selectedCandidates.isNotEmpty)
                    SliverToBoxAdapter(
                      child: PlacesSection(locations: state.activeLocations),
                    ),

                  // 安全区域补偿
                  SliverPadding(
                    padding: EdgeInsets.only(bottom: bottomPadding + 4),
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

// ─────────────────────────────────────────────────────────────
// 无过滚动光晕
// ─────────────────────────────────────────────────────────────

class _NoGlowScrollBehavior extends ScrollBehavior {
  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) =>
      child;
}

// ─────────────────────────────────────────────────────────────
// 地图错误覆盖层
// ─────────────────────────────────────────────────────────────

class _MapErrorOverlay extends StatelessWidget {
  const _MapErrorOverlay({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.red.shade100.withValues(alpha: 0.85),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: Colors.red.shade600),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.red.shade700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 小型地图图标按钮
// ─────────────────────────────────────────────────────────────

class _MapIconButton extends StatelessWidget {
  const _MapIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.92),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 6,
              ),
            ],
          ),
          child: Icon(icon, size: 22, color: Colors.black87),
        ),
      ),
    );
  }
}
