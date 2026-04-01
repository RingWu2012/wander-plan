import 'package:flutter/material.dart';
import 'package:flutter_plan/core/config/app_env.dart';
import '../../../plan/domain/models/travel_plan.dart';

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
  '🗼',
  '🌆',
  '🏯',
  '🐼',
  '🏔️',
  '🌊',
  '🌸',
  '🍃',
  '🏖️',
  '🌺',
  '🎭',
  '🗻',
  '🏕️',
  '🌴',
  '🎪',
  '🌅',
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

String? resolveClassicPlanCoverUrl(String? coverImage, {String? fallback}) {
  final raw = _firstNonBlank(coverImage, fallback);
  if (raw == null) {
    return null;
  }

  final apiBaseUri = Uri.tryParse(AppEnv.apiBaseUrl);
  if (apiBaseUri == null || !apiBaseUri.hasScheme || !apiBaseUri.hasAuthority) {
    return raw;
  }

  if (raw.startsWith('//')) {
    return '${apiBaseUri.scheme}:$raw';
  }

  if (raw.startsWith('/')) {
    return apiBaseUri.resolve(raw).toString();
  }

  final sourceUri = Uri.tryParse(raw);
  if (sourceUri == null) {
    return apiBaseUri.resolve(raw).toString();
  }

  if (!sourceUri.hasScheme || !sourceUri.hasAuthority) {
    return apiBaseUri.resolveUri(sourceUri).toString();
  }

  if (!_shouldRebaseToApiHost(sourceUri, apiBaseUri)) {
    return raw;
  }

  return Uri(
    scheme: apiBaseUri.scheme,
    host: apiBaseUri.host,
    port: sourceUri.hasPort
        ? sourceUri.port
        : apiBaseUri.hasPort
            ? apiBaseUri.port
            : null,
    path: sourceUri.path,
    query: sourceUri.hasQuery ? sourceUri.query : null,
    fragment: sourceUri.hasFragment ? sourceUri.fragment : null,
  ).toString();
}

bool _shouldRebaseToApiHost(Uri sourceUri, Uri apiBaseUri) {
  final sourceHost = sourceUri.host.toLowerCase();
  final apiHost = apiBaseUri.host.toLowerCase();
  if (sourceHost == apiHost) {
    return false;
  }
  return _isLocalLikeHost(sourceHost);
}

bool _isLocalLikeHost(String host) {
  if (host.isEmpty) return false;
  if (host == 'localhost' || host == '0.0.0.0') return true;
  if (host.startsWith('127.')) return true;
  if (host.startsWith('10.')) return true;
  if (host.startsWith('192.168.')) return true;

  final parts = host.split('.');
  if (parts.length != 4) return false;
  final first = int.tryParse(parts[0]);
  final second = int.tryParse(parts[1]);
  if (first == null || second == null) return false;
  return first == 172 && second >= 16 && second <= 31;
}

String? _firstNonBlank(String? primary, String? fallback) {
  if (primary != null && primary.trim().isNotEmpty) {
    return primary.trim();
  }
  if (fallback != null && fallback.trim().isNotEmpty) {
    return fallback.trim();
  }
  return null;
}

String effectiveRouteType(TravelPlan plan) {
  final raw = plan.routeType?.trim().toLowerCase();
  if (raw == 'loop' || raw == 'point_to_point') {
    return raw!;
  }

  final orderedPlaceIds = plan.orderedPlaceIds;
  if (orderedPlaceIds.length >= 2 &&
      orderedPlaceIds.first.trim().isNotEmpty &&
      orderedPlaceIds.first == orderedPlaceIds.last) {
    return 'loop';
  }

  if (plan.routes.isNotEmpty) {
    final first = plan.routes.first;
    final last = plan.routes.last;
    if (first.fromLocationId.trim().isNotEmpty &&
        first.fromLocationId == last.toLocationId) {
      return 'loop';
    }
  }

  return 'point_to_point';
}

String routeTypeLabel(String routeType) {
  return routeType == 'loop' ? '环线' : '单程';
}

IconData routeTypeIcon(String routeType) {
  return routeType == 'loop' ? Icons.sync_rounded : Icons.trending_flat_rounded;
}
