import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/app_env.dart';

// ─────────────────────────────────────────────────────────────
// Geo 候选数据模型
// ─────────────────────────────────────────────────────────────

/// 地名搜索候选结果
class GeoCandidate {
  const GeoCandidate({
    required this.name,
    required this.latitude,
    required this.longitude,
    this.address,
    this.level = 'poi',
    this.countryCode,
    this.province,
    this.city,
  });

  final String name;
  final double latitude;
  final double longitude;
  final String? address;

  /// 级别：country / province / city / district / poi
  final String level;
  final String? countryCode;
  final String? province;
  final String? city;

  @override
  String toString() => '$name ($latitude, $longitude)';

  Map<String, dynamic> toJson() => {
        'name': name,
        'latitude': latitude,
        'longitude': longitude,
        if (address != null) 'address': address,
        'level': level,
        if (countryCode != null) 'countryCode': countryCode,
        if (province != null) 'province': province,
        if (city != null) 'city': city,
      };

  factory GeoCandidate.fromJson(Map<String, dynamic> json) => GeoCandidate(
        name: json['name'] as String,
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        address: json['address'] as String?,
        level: json['level'] as String? ?? 'poi',
        countryCode: json['countryCode'] as String?,
        province: json['province'] as String?,
        city: json['city'] as String?,
      );
}

// ─────────────────────────────────────────────────────────────
// Geo Search Service
// ─────────────────────────────────────────────────────────────

/// 地名地理编码搜索服务（独立 REST 服务，占位符 Host）
///
/// 占位符 base URL 需替换为真实部署地址：
///   _baseUrl → YOUR_GEO_SEARCH_HOST
///
/// 期望的 API 响应格式（JSON）：
/// {
///   "candidates": [
///     {
///       "name": "西湖",
///       "latitude": 30.2590,
///       "longitude": 120.1490,
///       "address": "浙江省杭州市西湖区",
///       "level": "poi",
///       "province": "浙江省",
///       "city": "杭州市"
///     },
///     ...
///   ]
/// }
class GeoSearchService {
  GeoSearchService._();
  static final GeoSearchService instance = GeoSearchService._();

  static const String _baseUrl = AppEnv.geoSearchBaseUrl;
  static const int _maxResults = 12;

  late final Dio _dio = Dio(
    BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout:
          const Duration(milliseconds: AppEnv.geoApiConnectTimeoutMs),
      receiveTimeout:
          const Duration(milliseconds: AppEnv.geoApiReceiveTimeoutMs),
      headers: {'Accept': 'application/json'},
    ),
  );

  /// 根据关键词搜索候选地名列表。
  ///
  /// 返回空列表而非抛出异常（占位符阶段正常）。
  Future<List<GeoCandidate>> search(
    String keyword, {
    int limit = _maxResults,
    String? region, // 限定搜索区域（可选，如 "china"）
  }) async {
    final name = keyword.trim();
    if (name.isEmpty) return [];
    try {
      final response = await _dio.get(
        '/api/place/decode',
        queryParameters: {
          // 后端接口必填参数：name
          'name': name,
          // 兼容旧网关/旧服务（若仍使用 q）
          'q': name,
          'limit': limit,
          if (region != null) 'region': region,
        },
      );
      if (response.statusCode == 200) {
        final payload = response.data;
        if (payload is! Map) return [];
        final data = Map<String, dynamic>.from(payload);

        // 兼容旧接口：{ candidates: [...] }
        final legacyCandidates = data['candidates'];
        if (legacyCandidates is List) {
          return legacyCandidates
              .whereType<Map>()
              .map((c) => GeoCandidate.fromJson(Map<String, dynamic>.from(c)))
              .toList();
        }

        // 当前后端接口：{ success, code, message, data: { name, lat, lon, ... } }
        final decoded = data['data'];
        if (decoded is! Map) return [];
        final item = Map<String, dynamic>.from(decoded);

        final wrappedCandidates = item['candidates'];
        if (wrappedCandidates is List) {
          final parsed = wrappedCandidates
              .whereType<Map>()
              .map((e) => _candidateFromBackend(Map<String, dynamic>.from(e)))
              .whereType<GeoCandidate>()
              .toList(growable: false);
          if (parsed.isNotEmpty) return parsed;
        }

        final one = _candidateFromBackend(item, fallbackName: name);
        return one == null ? [] : [one];
      }
      return [];
    } on DioException catch (e) {
      debugPrint('[GeoSearchService] 搜索失败（占位符 URL？）: $e');
      return [];
    }
  }

  /// 批量解析地名（提取后逐一查询），返回成功解析的 [GeoCandidate] 列表
  Future<List<GeoCandidate>> resolveAll(List<String> placeNames) async {
    final results = <GeoCandidate>[];
    for (final name in placeNames) {
      final candidates = await search(name, limit: 1);
      if (candidates.isNotEmpty) {
        results.add(candidates.first);
      }
    }
    return results;
  }

  double? _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  String _levelFromAdmin(dynamic adminLevel) {
    final level = adminLevel is num
        ? adminLevel.toInt()
        : int.tryParse('${adminLevel ?? ''}');
    if (level == null) return 'poi';
    if (level <= 2) return 'country';
    if (level <= 4) return 'province';
    if (level <= 6) return 'city';
    if (level <= 9) return 'district';
    return 'poi';
  }

  GeoCandidate? _candidateFromBackend(
    Map<String, dynamic> item, {
    String? fallbackName,
  }) {
    final latitude = _toDouble(item['latitude'] ?? item['lat']);
    final longitude = _toDouble(item['longitude'] ?? item['lon']);
    if (latitude == null || longitude == null) return null;

    final candidateName = '${item['name'] ?? fallbackName ?? ''}'.trim();
    if (candidateName.isEmpty) return null;

    final level = _levelFromAdmin(item['adminLevel']);
    final province = _pickText(
      item,
      const ['province', 'state', 'region'],
    );
    final city = _pickText(
      item,
      const ['city', 'county', 'district', 'locality'],
    );
    final countryCode = _pickText(
      item,
      const ['countryCode', 'country_code', 'country'],
    );
    final address = _buildAddress(item);

    return GeoCandidate(
      name: candidateName,
      latitude: latitude,
      longitude: longitude,
      address: address.isEmpty ? null : address,
      level: level,
      countryCode: countryCode,
      province: province,
      city: city,
    );
  }

  String? _pickText(Map<String, dynamic> item, List<String> keys) {
    for (final key in keys) {
      final raw = item[key];
      if (raw == null) continue;
      final text = '$raw'.trim();
      if (text.isNotEmpty) return text;
    }
    return null;
  }

  String _buildAddress(Map<String, dynamic> item) {
    final parts = <String>[];
    final seen = <String>{};

    void add(dynamic value) {
      if (value == null) return;
      final text = '$value'.trim();
      if (text.isEmpty) return;
      if (seen.contains(text)) return;
      seen.add(text);
      parts.add(text);
    }

    add(item['place']);
    add(item['district']);
    add(item['city']);
    add(item['state']);
    add(item['country']);
    add(item['amenity']);
    add(item['tourism']);
    add(item['shop']);
    add(item['highway']);
    return parts.join(' · ');
  }
}
