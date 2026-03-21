import 'package:flutter/material.dart';

class AppGradients {
  AppGradients._();

  // 参考探索页经典卡片的风格，统一为首页/我的主题渐变。
  static const List<Color> brand = [
    Color(0xFF00695C),
    Color(0xFF1565C0),
  ];

  static const LinearGradient pageBackground = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0x332B7A78),
      Color(0x141565C0),
      Color(0x00FFFFFF),
    ],
    stops: [0, 0.45, 1],
  );

  static const LinearGradient panelBackground = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xF7F7FBFF),
      Color(0xFFF0F7FF),
    ],
  );

  static const LinearGradient heroHeader = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: brand,
  );

  static const LinearGradient card = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0x1A00695C),
      Color(0x211565C0),
    ],
  );
}
