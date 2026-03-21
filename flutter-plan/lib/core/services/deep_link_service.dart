import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// ─────────────────────────────────────────────────────────────
// DeepLink 事件模型
// ─────────────────────────────────────────────────────────────

enum DeepLinkType { viewPlan, joinPlan }

class DeepLinkEvent {
  const DeepLinkEvent({
    required this.type,
    required this.planId,
    this.token,
  });

  /// view：公开查看计划（wanderplan://view?plan={recordId}）
  /// join：接受邀请（wanderplan://join?token={token}&plan={recordId}）
  final DeepLinkType type;
  final String planId;
  final String? token; // 仅 join 类型存在

  @override
  String toString() => 'DeepLinkEvent($type, plan=$planId, token=$token)';
}

// ─────────────────────────────────────────────────────────────
// DeepLinkService
// ─────────────────────────────────────────────────────────────

/// 解析传入的 deep link：
///
///   邀请链接（join）：
///     wanderplan://join?token=<token>&plan=<recordId>
///
///   公开查看（view）：
///     wanderplan://view?plan=<recordId>
///
///   历史兼容格式（旧 wanderplan://plan/<slug>）：
///     → 按 viewPlan 处理
class DeepLinkService {
  DeepLinkService._();
  static final DeepLinkService instance = DeepLinkService._();

  final AppLinks _appLinks = AppLinks();
  final List<void Function(DeepLinkEvent)> _listeners = [];

  // ── 初始化 ──────────────────────────────────────────────────

  Future<void> init() async {
    // 1. 冷启动链接
    try {
      final initial = await _appLinks.getInitialLink();
      if (initial != null) _handle(initial);
    } catch (e) {
      debugPrint('[DeepLinkService] 冷启动链接解析失败: $e');
    }

    // 2. 热启动链接
    _appLinks.uriLinkStream.listen(
      _handle,
      onError: (e) => debugPrint('[DeepLinkService] 链接流错误: $e'),
    );
  }

  // ── 监听器 ────────────────────────────────────────────────────

  void addListener(void Function(DeepLinkEvent) listener) {
    _listeners.add(listener);
  }

  void removeListener(void Function(DeepLinkEvent) listener) {
    _listeners.remove(listener);
  }

  // ── 内部处理 ──────────────────────────────────────────────────

  void _handle(Uri uri) {
    final event = _parse(uri);
    if (event == null) return;
    debugPrint('[DeepLinkService] 收到深链: $event');
    for (final listener in List.of(_listeners)) {
      listener(event);
    }
  }

  DeepLinkEvent? _parse(Uri uri) {
    final host = uri.host; // e.g. "join" or "view" or "plan"
    final params = uri.queryParameters;

    // wanderplan://join?token=xxx&plan=yyy
    if (host == 'join') {
      final planId = params['plan'];
      final token = params['token'];
      if (planId != null && planId.isNotEmpty &&
          token != null && token.isNotEmpty) {
        return DeepLinkEvent(
            type: DeepLinkType.joinPlan, planId: planId, token: token);
      }
    }

    // wanderplan://view?plan=yyy
    if (host == 'view') {
      final planId = params['plan'];
      if (planId != null && planId.isNotEmpty) {
        return DeepLinkEvent(type: DeepLinkType.viewPlan, planId: planId);
      }
    }

    // 兼容旧格式：wanderplan://plan/<slug> 或 https://wanderplan.app/plan/<slug>
    final segments = uri.pathSegments;
    if (segments.length >= 2 && segments[0] == 'plan') {
      return DeepLinkEvent(type: DeepLinkType.viewPlan, planId: segments[1]);
    }

    return null;
  }
}

// ─────────────────────────────────────────────────────────────
// Riverpod Provider
// ─────────────────────────────────────────────────────────────

final deepLinkServiceProvider =
    Provider<DeepLinkService>((ref) => DeepLinkService.instance);

/// 当前待处理的深链事件（null = 无）
final pendingDeepLinkProvider = StateProvider<DeepLinkEvent?>((ref) => null);
