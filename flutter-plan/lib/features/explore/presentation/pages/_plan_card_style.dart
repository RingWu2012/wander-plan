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

String? resolvePreferredClassicPlanCover({
  required TravelPlan plan,
  String? coverImage,
  String? fallback,
  String? planTitle,
}) {
  final locationNameById = {
    for (final location in plan.locations) location.id: location.name,
  };
  final candidates = <_ClassicCoverCandidate>[];
  var order = 0;

  void addCandidate(
    String? url, {
    String? title,
    String? relationType,
    String? context,
    int sourceBoost = 0,
  }) {
    final resolvedUrl = resolveClassicPlanCoverUrl(url);
    if (resolvedUrl == null || resolvedUrl.trim().isEmpty) {
      return;
    }
    candidates.add(
      _ClassicCoverCandidate(
        url: resolvedUrl,
        text: [
          if (title != null && title.trim().isNotEmpty) title.trim(),
          if (context != null && context.trim().isNotEmpty) context.trim(),
          if (planTitle != null && planTitle.trim().isNotEmpty)
            planTitle.trim(),
        ].join(' '),
        relationType: relationType,
        sourceBoost: sourceBoost,
        order: order++,
      ),
    );
  }

  addCandidate(
    coverImage,
    title: planTitle,
    relationType: 'cover',
    sourceBoost: 8,
  );
  addCandidate(
    fallback,
    title: planTitle,
    relationType: 'cover',
    sourceBoost: 6,
  );

  for (final image in classicPlanRepresentativeImages(plan)) {
    addCandidate(
      image.url,
      title: image.title,
      relationType: image.relationType,
      sourceBoost: 3,
    );
  }

  final representativeByLocationId = classicPlanRepresentativeImagesByLocation(
    plan,
  );
  representativeByLocationId.forEach((locationId, image) {
    final locationName = locationNameById[locationId];
    addCandidate(
      image.url,
      title: image.title,
      relationType: image.relationType,
      context: locationName,
      sourceBoost: 5,
    );
  });

  for (final location in plan.locations) {
    final image = representativeByLocationId[location.id];
    if (image == null) continue;
    addCandidate(
      image.url,
      title: image.title,
      relationType: image.relationType,
      context: location.name,
      sourceBoost: 4,
    );
  }

  if (candidates.isEmpty) {
    return null;
  }

  final deduped = <String, _ClassicCoverCandidate>{};
  for (final candidate in candidates) {
    final existing = deduped[candidate.url];
    if (existing == null ||
        _scoreClassicCoverCandidate(candidate) >
            _scoreClassicCoverCandidate(existing)) {
      deduped[candidate.url] = candidate;
    }
  }

  final ranked = deduped.values.toList(growable: false)
    ..sort((left, right) {
      final byScore = _scoreClassicCoverCandidate(right)
          .compareTo(_scoreClassicCoverCandidate(left));
      if (byScore != 0) return byScore;
      return left.order.compareTo(right.order);
    });
  return ranked.first.url;
}

Map<String, PlanImage> classicPlanRepresentativeImagesByLocation(
  TravelPlan plan,
) {
  final result = <String, PlanImage>{};

  void putIfBetter(
    String locationId,
    PlanImage image, {
    required int sourceBoost,
  }) {
    final rawLocationId = locationId.trim();
    if (rawLocationId.isEmpty) return;
    final url = resolveClassicPlanCoverUrl(image.url);
    if (url == null || url.trim().isEmpty) return;

    final next = PlanImage(
      id: image.id,
      url: url,
      relationType: image.relationType,
      locationId: rawLocationId,
      title: image.title,
      mimeType: image.mimeType,
      width: image.width,
      height: image.height,
      authorName: image.authorName,
      authorUri: image.authorUri,
      authorPhotoUri: image.authorPhotoUri,
    );
    final existing = result[rawLocationId];
    if (existing == null) {
      result[rawLocationId] = next;
      return;
    }
    final nextScore = _scoreClassicCoverCandidate(
      _candidateFromImage(
        image: next,
        context: rawLocationId,
        sourceBoost: sourceBoost,
        order: 0,
      ),
    );
    final existingScore = _scoreClassicCoverCandidate(
      _candidateFromImage(
        image: existing,
        context: rawLocationId,
        sourceBoost: sourceBoost,
        order: 0,
      ),
    );
    if (nextScore > existingScore) {
      result[rawLocationId] = next;
    }
  }

  plan.locationImages.forEach((locationId, images) {
    for (final image in images) {
      putIfBetter(locationId, image, sourceBoost: 5);
    }
  });

  for (final location in plan.locations) {
    for (final image in location.images) {
      putIfBetter(location.id, image, sourceBoost: 4);
    }
  }

  return result;
}

List<PlanImage> classicPlanRepresentativeImages(TravelPlan plan) {
  final representativeByLocation = classicPlanRepresentativeImagesByLocation(
    plan,
  );
  final dedupedByUrl = <String, PlanImage>{};

  for (final image in plan.galleryImages) {
    final resolvedUrl = resolveClassicPlanCoverUrl(image.url);
    if (resolvedUrl == null || resolvedUrl.trim().isEmpty) continue;
    dedupedByUrl.putIfAbsent(
      resolvedUrl,
      () => image.copyWith(url: resolvedUrl),
    );
  }

  for (final location in plan.locations) {
    final image = representativeByLocation[location.id];
    if (image == null) continue;
    dedupedByUrl.putIfAbsent(image.url, () => image);
  }

  return dedupedByUrl.values.toList(growable: false);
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

const _kScenicKeywords = [
  '山',
  '湖',
  '海',
  '江',
  '河',
  '湾',
  '峡',
  '谷',
  '林',
  '森林',
  '草原',
  '雪山',
  '瀑布',
  '公园',
  '湿地',
  '海岸',
  '沙滩',
  '岛',
  '日出',
  '日落',
  '风景',
  '景区',
  'scenic',
  'mount',
  'mountain',
  'lake',
  'river',
  'bay',
  'canyon',
  'waterfall',
  'forest',
  'beach',
  'coast',
  'island',
  'park',
];

const _kLandmarkKeywords = [
  '塔',
  '桥',
  '城堡',
  '宫',
  '宫殿',
  '寺',
  '庙',
  '教堂',
  '纪念碑',
  '博物馆',
  '广场',
  '楼',
  'tower',
  'bridge',
  'castle',
  'palace',
  'temple',
  'church',
  'cathedral',
  'monument',
  'museum',
  'landmark',
];

const _kNegativeCoverKeywords = [
  '酒店',
  '宾馆',
  '餐厅',
  '饭店',
  '咖啡',
  '商场',
  '超市',
  '店',
  '室内',
  '客房',
  '大堂',
  '菜单',
  'hotel',
  'restaurant',
  'cafe',
  'coffee',
  'mall',
  'shop',
  'store',
  'interior',
  'room',
  'lobby',
  'menu',
  'airport',
  'station',
];

int _scoreClassicCoverCandidate(_ClassicCoverCandidate candidate) {
  final text = candidate.text.toLowerCase();
  var score = candidate.sourceBoost;

  if (_containsAnyKeyword(text, _kScenicKeywords)) {
    score += 120;
  }
  if (_containsAnyKeyword(text, _kLandmarkKeywords)) {
    score += 110;
  }
  if (_containsAnyKeyword(text, _kNegativeCoverKeywords)) {
    score -= 160;
  }
  if (candidate.relationType == 'cover') {
    score += 14;
  }
  if (candidate.relationType == 'location') {
    score += 10;
  }

  return score;
}

bool _containsAnyKeyword(String text, List<String> keywords) {
  for (final keyword in keywords) {
    if (text.contains(keyword)) {
      return true;
    }
  }
  return false;
}

class _ClassicCoverCandidate {
  const _ClassicCoverCandidate({
    required this.url,
    required this.text,
    required this.sourceBoost,
    required this.order,
    this.relationType,
  });

  final String url;
  final String text;
  final String? relationType;
  final int sourceBoost;
  final int order;
}

_ClassicCoverCandidate _candidateFromImage({
  required PlanImage image,
  required String context,
  required int sourceBoost,
  required int order,
}) {
  return _ClassicCoverCandidate(
    url: image.url,
    text: [
      if (image.title != null && image.title!.trim().isNotEmpty)
        image.title!.trim(),
      context,
    ].join(' '),
    relationType: image.relationType,
    sourceBoost: sourceBoost,
    order: order,
  );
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
