import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_plan/core/config/map_config.dart';
import 'package:flutter_plan/core/services/map_style_service.dart';
import 'package:flutter_plan/core/theme/theme_provider.dart';
import 'package:flutter_plan/features/map/presentation/controllers/map_layer_controller.dart';
import '../providers/plan_query_provider.dart';

// ─────────────────────────────────────────────────────────────
// 首页地图控制器
//
// 职责：
//   - 地图生命周期（onMapCreated / onStyleLoaded）
//   - 地图样式动态加载 / 热切换
//   - 位置权限申请 & 定位
//   - DraggableScrollableSheet 状态（展开 / 全屏切换）
// ─────────────────────────────────────────────────────────────

class HomeMapController extends ChangeNotifier {
  HomeMapController();

  // ── 地图 ─────────────────────────────────────────────────

  final MapLayerController layerController = MapLayerController();

  MapLibreMapController? mapLibreController;
  bool isMapLoading = true;
  String? mapError;
  String? mapStyleString;

  // ── 底部面板 ─────────────────────────────────────────────

  final DraggableScrollableController sheetController =
      DraggableScrollableController();
  bool isFullscreen = false;

  static const double kSheetMinSize = 0.10;
  static const double kSheetInitialSize = 0.13;
  static const double kSheetMaxSize = 0.85;

  @override
  void dispose() {
    sheetController.dispose();
    super.dispose();
  }

  // ── 主题 / 样式 ───────────────────────────────────────────

  /// 根据主题模式和当前系统亮度，计算是否使用暗色地图样式。
  bool computeIsDark(AppThemeMode mode, BuildContext context) {
    if (mode == AppThemeMode.dark) return true;
    if (mode == AppThemeMode.light) return false;
    return MediaQuery.platformBrightnessOf(context) == Brightness.dark;
  }

  /// 加载（或热切换）地图样式。
  /// [isDark] 由调用方计算后传入；[isMounted] 用于防止 widget 卸载后写状态。
  Future<void> refreshMapStyle({
    required bool isDark,
    required bool isMounted,
  }) async {
    try {
      final style = await MapStyleService.instance.getStyle(isDark: isDark);
      if (!isMounted) return;
      mapStyleString = style;
      if (mapLibreController != null) {
        await mapLibreController!.setStyle(style);
      } else {
        isMapLoading = true;
      }
      notifyListeners();
    } catch (e) {
      debugPrint('[HomeMapController] 样式加载失败: $e');
    }
  }

  // ── 地图回调 ─────────────────────────────────────────────

  /// MapLibreMap.onMapCreated 回调委托入口。
  ///
  /// [registerProviders] 由调用方注入：将 MapController 注册到
  /// Riverpod providers（避免本类直接依赖 Riverpod）。
  /// [requestLocation] 回调触发位置权限申请。
  void onMapCreated(
    MapLibreMapController controller, {
    required void Function(MapLibreMapController) registerProviders,
    required VoidCallback requestLocation,
  }) {
    mapLibreController = controller;
    isMapLoading = false;
    layerController.attach(controller);
    registerProviders(controller);
    requestLocation();
    notifyListeners();
  }

  /// MaplibreMap.onStyleLoadedCallback 委托入口。
  ///
  /// 样式就绪后补渲染当前路线。
  void onStyleLoaded(PlanQueryState _) {
    debugPrint('[HomeMapController] 地图样式加载完成');
    if (mapLibreController != null) {
      // Style reload clears all runtime sources/layers; reattach to reset cache.
      layerController.attach(mapLibreController!);
    }
  }

  // ── 位置权限 ─────────────────────────────────────────────

  /// 申请位置权限，成功后将镜头移动到当前位置。
  ///
  /// [onLocationObtained] 定位成功；[onError] 权限/服务错误。
  Future<void> requestLocationPermission({
    required void Function(double lat, double lng) onLocationObtained,
    required void Function(String error) onError,
  }) async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        onError('位置服务未启用，请在设置中开启');
        return;
      }
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
        if (perm == LocationPermission.denied) {
          onError('位置权限被拒绝');
          return;
        }
      }
      if (perm == LocationPermission.deniedForever) {
        onError('位置权限被永久拒绝，请在设置中开启');
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      if (mapLibreController != null) {
        await mapLibreController!.animateCamera(
          CameraUpdate.newLatLngZoom(
            LatLng(pos.latitude, pos.longitude),
            14,
          ),
        );
      }
      onLocationObtained(pos.latitude, pos.longitude);
    } catch (e) {
      debugPrint('[HomeMapController] 位置错误: $e');
    }
  }

  /// 设置地图错误信息（null 表示清除）。
  void setMapError(String? error) {
    mapError = error;
    notifyListeners();
  }

  // ── 底部面板 ─────────────────────────────────────────────

  /// 规划结果就绪后自动展开面板到 45%。
  void expandSheet() {
    if (!isFullscreen && sheetController.isAttached) {
      sheetController.animateTo(
        0.45,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOut,
      );
    }
  }

  /// 全屏 / 面板双态切换。
  void toggleFullscreen() {
    isFullscreen = !isFullscreen;
    notifyListeners();
    if (!isFullscreen) {
      // 面板重新插入树后，下一帧才会 attach sheetController
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (sheetController.isAttached) {
          sheetController.animateTo(
            kSheetInitialSize,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  // ── 辅助 ─────────────────────────────────────────────────

  /// 默认中心坐标
  static LatLng get defaultCenter => const LatLng(
        MapConfig.defaultLatitude,
        MapConfig.defaultLongitude,
      );

  /// 默认缩放级别
  static double get defaultZoom => MapConfig.defaultZoom;
}
