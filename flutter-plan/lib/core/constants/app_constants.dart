import 'package:flutter/material.dart';

/// 应用常量
class AppConstants {
  AppConstants._();

  /// 应用名称
  static const String appName = '漫游计划';

  /// 默认动画时长
  static const Duration defaultAnimationDuration = Duration(milliseconds: 300);

  /// 默认内边距
  static const double defaultPadding = 16.0;

  /// 卡片圆角
  static const double cardBorderRadius = 12.0;

  /// 底部Sheet最大高度比例
  static const double bottomSheetMaxHeightRatio = 0.75;
}

/// 颜色常量
class AppColors {
  AppColors._();

  /// 位置指示器颜色
  static const Color locationIndicator = Colors.blue;

  /// Marker选中颜色
  static const Color markerSelected = Colors.red;

  /// Marker未选中颜色
  static const Color markerUnselected = Colors.blue;

  /// 路线颜色
  static const Color routeLine = Colors.purple;

  /// 多边形填充颜色
  static Color polygonFill = Colors.green.withOpacity(0.3);

  /// 多边形边框颜色
  static const Color polygonStroke = Colors.green;
}

/// 图层ID常量
class LayerIds {
  LayerIds._();

  static const String locationIndicator = 'location-indicator-layer';
  static const String markers = 'markers-layer';
  static const String routeLine = 'route-line-layer';
  static const String polygon = 'polygon-layer';
}

/// 数据源ID常量
class SourceIds {
  SourceIds._();

  static const String locationIndicator = 'location-indicator-source';
  static const String markers = 'markers-source';
  static const String routeLine = 'route-line-source';
  static const String polygon = 'polygon-source';
}
