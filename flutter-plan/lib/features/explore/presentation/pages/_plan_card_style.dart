import 'package:flutter/material.dart';

// ─────────────────────────────────────────────────────────────
// 确定性渐变色 & Emoji（由计划 ID hash 映射，保证每次一致）
// ─────────────────────────────────────────────────────────────

const _kGradients = [
  [Color(0xFF8E24AA), Color(0xFF1E88E5)],
  [Color(0xFFE53935), Color(0xFFF4511E)],
  [Color(0xFF00897B), Color(0xFF1E88E5)],
  [Color(0xFF43A047), Color(0xFF00ACC1)],
  [Color(0xFFE91E63), Color(0xFF9C27B0)],
  [Color(0xFF3949AB), Color(0xFF00ACC1)],
  [Color(0xFF6D4C41), Color(0xFF43A047)],
  [Color(0xFF1E88E5), Color(0xFF43A047)],
  [Color(0xFFFF6F00), Color(0xFFE91E63)],
  [Color(0xFF00695C), Color(0xFF1565C0)],
];

const _kEmojis = [
  '🗼', '🌆', '🏯', '🐼', '🏔️', '🌊', '🌸', '🍃',
  '🏖️', '🌺', '🎭', '🗻', '🏕️', '🌴', '🎪', '🌅',
];

List<Color> planGradientColors(String id) {
  final idx = id.hashCode.abs() % _kGradients.length;
  return _kGradients[idx];
}

String planEmoji(String id) {
  final idx = (id.hashCode.abs() ~/ _kGradients.length) % _kEmojis.length;
  return _kEmojis[idx];
}

String formatCount(int n) {
  if (n >= 10000) return '${(n / 10000).toStringAsFixed(1)}万';
  if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}k';
  return n.toString();
}
