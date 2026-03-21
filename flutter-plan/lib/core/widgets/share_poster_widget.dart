import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../features/plan/domain/models/travel_plan.dart';

// ─────────────────────────────────────────────────────────────
// SharePosterWidget
//
// 用于将旅行计划渲染成可分享的海报图片。
// 海报包含：
//   - 地图截图（可选，传入 mapImageBytes）
//   - 计划标题、目的地摘要
//   - 每日行程（最多展示前 4 天）
//   - WanderPlan 品牌标识
//   - QR 码（指向公开链接，仅 public 模式使用）
// ─────────────────────────────────────────────────────────────

class SharePosterWidget extends StatelessWidget {
  const SharePosterWidget({
    super.key,
    required this.plan,
    this.mapImageBytes,
    this.qrData,
  });

  final TravelPlan plan;

  /// 地图区域截图字节（来自 RepaintBoundary.toImage）
  final Uint8List? mapImageBytes;

  /// 二维码数据（公开链接 URL / deep link）
  /// 为 null 时不展示二维码
  final String? qrData;

  @override
  Widget build(BuildContext context) {
    const posterWidth = 375.0;

    return SizedBox(
      width: posterWidth,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1A1A2E), Color(0xFF16213E), Color(0xFF0F3460)],
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── 地图截图 ───────────────────────────────────────
            if (mapImageBytes != null)
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(0),
                  topRight: Radius.circular(0),
                ),
                child: Image.memory(
                  mapImageBytes!,
                  width: posterWidth,
                  height: 200,
                  fit: BoxFit.cover,
                ),
              )
            else
              Container(
                height: 200,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                ),
                child: const Center(
                  child: Icon(Icons.map_outlined,
                      size: 60, color: Colors.white38),
                ),
              ),

            // ── 内容区 ─────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 标题
                  Text(
                    plan.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),

                  // 统计信息
                  Row(
                    children: [
                      _InfoChip(
                        icon: Icons.location_on_outlined,
                        label: '${plan.locations.length} 处地点',
                      ),
                      const SizedBox(width: 12),
                      if (plan.dailyItineraries.isNotEmpty)
                        _InfoChip(
                          icon: Icons.calendar_today_outlined,
                          label: '${plan.dailyItineraries.length} 天行程',
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 日程摘要
                  if (plan.dailyItineraries.isNotEmpty) ...[
                    _buildItinerarySummary(plan),
                    const SizedBox(height: 16),
                  ] else if (plan.locations.isNotEmpty) ...[
                    _buildLocationList(plan),
                    const SizedBox(height: 16),
                  ],
                ],
              ),
            ),

            // ── 底栏：品牌 + 二维码 ────────────────────────────
            Container(
              margin: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  // 品牌区
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.explore,
                                color: Color(0xFF4FC3F7), size: 18),
                            const SizedBox(width: 6),
                            const Text(
                              'WanderPlan',
                              style: TextStyle(
                                color: Color(0xFF4FC3F7),
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'AI 旅行规划助手',
                          style: TextStyle(
                            color: Colors.white54,
                            fontSize: 11,
                          ),
                        ),
                        if (qrData == null) ...[
                          const SizedBox(height: 6),
                          const Text(
                            '扫码查看完整计划',
                            style: TextStyle(
                              color: Colors.white38,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // QR 码（仅 public 模式）
                  if (qrData != null)
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.all(6),
                      child: QrImageView(
                        data: qrData!,
                        version: QrVersions.auto,
                        size: 72,
                        gapless: false,
                        backgroundColor: Colors.white,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItinerarySummary(TravelPlan plan) {
    final locMap = {for (final l in plan.locations) l.id: l.name};
    final days = plan.dailyItineraries.take(4).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '行程亮点',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 11,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 8),
        ...days.map((d) {
          final names =
              d.locationIds.map((id) => locMap[id] ?? id).join(' → ');
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: const Color(0xFF4FC3F7).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${d.day}',
                    style: const TextStyle(
                      color: Color(0xFF4FC3F7),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    names,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      height: 1.4,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          );
        }),
        if (plan.dailyItineraries.length > 4)
          Text(
            '…还有 ${plan.dailyItineraries.length - 4} 天',
            style: const TextStyle(color: Colors.white38, fontSize: 11),
          ),
      ],
    );
  }

  Widget _buildLocationList(TravelPlan plan) {
    final locs = plan.locations.take(6).toList();
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: locs
          .map((l) => Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.15)),
                ),
                child: Text(
                  l.name,
                  style:
                      const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ))
          .toList(),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 内部小组件
// ─────────────────────────────────────────────────────────────

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.white54, size: 13),
        const SizedBox(width: 4),
        Text(label,
            style: const TextStyle(color: Colors.white54, fontSize: 12)),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 海报截图工具
// ─────────────────────────────────────────────────────────────

class PosterCapture {
  PosterCapture._();

  /// 将任意 Widget 渲染为 PNG 字节（像素比 3.0）
  ///
  /// 用法：
  /// ```dart
  /// final key = GlobalKey();
  /// // 把 RepaintBoundary(key: key, child: poster) 置入 Overlay
  /// final bytes = await PosterCapture.captureWithKey(key);
  /// ```
  static Future<Uint8List?> captureWithKey(
    GlobalKey repaintKey, {
    double pixelRatio = 3.0,
  }) async {
    try {
      final boundary = repaintKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return null;
      final image = await boundary.toImage(pixelRatio: pixelRatio);
      final byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (e) {
      debugPrint('[PosterCapture] 截图失败: $e');
      return null;
    }
  }

  /// 截取地图部分（传入地图 RepaintBoundary 的 GlobalKey）
  static Future<Uint8List?> captureMap(
    GlobalKey mapRepaintKey, {
    double pixelRatio = 2.0,
  }) =>
      captureWithKey(mapRepaintKey, pixelRatio: pixelRatio);
}
