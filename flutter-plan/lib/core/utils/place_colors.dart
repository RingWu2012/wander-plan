import 'package:flutter/material.dart';

/// 地点颜色映射（最多 10 色循环）
const List<Color> placeChipColors = [
  Color(0xFFE53935), // red
  Color(0xFF8E24AA), // purple
  Color(0xFF1E88E5), // blue
  Color(0xFF00897B), // teal
  Color(0xFF43A047), // green
  Color(0xFFF4511E), // deep orange
  Color(0xFF3949AB), // indigo
  Color(0xFF00ACC1), // cyan
  Color(0xFFE91E63), // pink
  Color(0xFF6D4C41), // brown
];

Color placeColor(int index) =>
    placeChipColors[index % placeChipColors.length];
