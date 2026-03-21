import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../features/plan/domain/models/travel_plan.dart';
import '../widgets/share_poster_widget.dart';
import 'pocketbase_service.dart';

// ─────────────────────────────────────────────────────────────
// ShareService
// ─────────────────────────────────────────────────────────────

/// 分享服务
///
/// 两种分享模式：
///
/// 【邀请朋友 - shared 模式】
///   生成邀请 deep link（wanderplan://join?token=...&plan=...），
///   通过系统分享面板以文字形式发送（微信/短信/AirDrop 等）。
///   受邀者点击链接后需登录才能查看完整计划。
///
/// 【发布到广场 - public 模式】
///   渲染计划海报图（含地图截图 + 行程摘要 + 二维码），
///   通过系统分享面板以图片形式发送，适合发布到小红书/微博/朋友圈。
///   海报二维码指向公开只读链接，不含敏感信息（日期等）。
class ShareService {
  ShareService._();
  static final ShareService instance = ShareService._();

  // ── 邀请朋友（shared 模式）────────────────────────────────

  /// 生成邀请链接并通过系统分享面板发送
  ///
  /// [shareToken] 由 PocketBaseService.generateToken() 生成
  /// [recordId] PocketBase user_plans record ID
  Future<ShareResult> shareInviteLink({
    required TravelPlan plan,
    required String shareToken,
    required String recordId,
    String? noteSnippet,
  }) async {
    final link =
        PocketBaseService.instance.buildInviteLink(shareToken, recordId);
    final note = noteSnippet?.trim();
    final text = StringBuffer()
      ..write('我用 WanderPlan 规划了一趟旅行「${plan.title}」，邀请你一起看看！')
      ..write('\n');
    if (note != null && note.isNotEmpty) {
      text.write('备注：${_shorten(note, 60)}\n');
    }
    text.write(link);

    if (kIsWeb) {
      await Clipboard.setData(ClipboardData(text: text.toString()));
      return const ShareResult('copied', ShareResultStatus.success);
    }
    return Share.share(text.toString(), subject: '邀请你查看我的旅行计划');
  }

  /// 仅复制邀请链接到剪贴板
  Future<void> copyInviteLink(String shareToken, String recordId) async {
    final link =
        PocketBaseService.instance.buildInviteLink(shareToken, recordId);
    await Clipboard.setData(ClipboardData(text: link));
  }

  // ── 发布到广场（public 模式 - 海报图）──────────────────────

  /// 渲染海报图并通过系统分享面板以图片形式发布
  ///
  /// [posterKey]    包裹 SharePosterWidget 的 RepaintBoundary GlobalKey
  /// [mapImageBytes] 已截好的地图区域 PNG 字节（可为 null）
  ///
  /// 调用前请确保 posterKey 对应的 Widget 已挂载到 Overlay 并完成布局。
  Future<ShareResult> sharePublicPoster({
    required GlobalKey posterKey,
    required TravelPlan plan,
    required String recordId,
  }) async {
    final bytes =
        await PosterCapture.captureWithKey(posterKey, pixelRatio: 3.0);
    if (bytes == null) {
      return const ShareResult('capture_failed', ShareResultStatus.unavailable);
    }
    return _sharePosterBytes(bytes, plan.title);
  }

  /// 直接用已有字节分享海报（适合离线场景）
  Future<ShareResult> sharePosterBytes(
    Uint8List bytes,
    String planTitle,
  ) =>
      _sharePosterBytes(bytes, planTitle);

  Future<ShareResult> _sharePosterBytes(
      Uint8List bytes, String planTitle) async {
    if (kIsWeb) {
      // Web 不支持图片分享，降级复制文字
      await Clipboard.setData(
          ClipboardData(text: '我在 WanderPlan 发布了旅行计划「$planTitle」'));
      return const ShareResult('copied', ShareResultStatus.success);
    }

    // 写入临时文件
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/wander_poster.png');
    await file.writeAsBytes(bytes);

    return Share.shareXFiles(
      [XFile(file.path, mimeType: 'image/png')],
      subject: '我的旅行计划·$planTitle',
      text: '用 WanderPlan 生成的旅行计划，扫码看全程路线 🗺️',
    );
  }

  // ── 纯文字分享（通用降级）────────────────────────────────

  /// 复制计划纯文字摘要
  Future<void> copyPlanText(TravelPlan plan) async {
    await Clipboard.setData(ClipboardData(text: _formatPlanText(plan)));
  }

  String _formatPlanText(TravelPlan plan) {
    final buf = StringBuffer();
    buf.writeln('✈️ ${plan.title}');
    buf.writeln();
    if (plan.locations.isNotEmpty) {
      buf.writeln('📍 途经（${plan.locations.length} 处）：');
      for (final loc in plan.locations) {
        buf.writeln('  · ${loc.name}');
      }
    }
    buf.writeln('—— 由 WanderPlan 生成 🗺️');
    return buf.toString();
  }

  String _shorten(String input, int maxLen) {
    if (input.length <= maxLen) return input;
    return '${input.substring(0, maxLen)}...';
  }
}

// ─────────────────────────────────────────────────────────────
// Provider
// ─────────────────────────────────────────────────────────────

final shareServiceProvider =
    Provider<ShareService>((ref) => ShareService.instance);
