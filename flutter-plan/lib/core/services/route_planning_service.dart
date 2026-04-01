import 'dart:convert';
import 'dart:math' as math;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_plan/core/config/app_env.dart';

// ─────────────────────────────────────────────────────────────
// VROOM 格式数据模型
// ─────────────────────────────────────────────────────────────

/// VROOM Job（待访问的兴趣点）
class VroomJob {
  const VroomJob({
    required this.id,
    required this.location,
    this.service = 0,
    this.description,
  });

  final int id;
  final List<double> location; // [longitude, latitude]
  final int service; // 停留时长（秒）
  final String? description;

  Map<String, dynamic> toJson() => {
        'id': id,
        'location': location,
        if (service > 0) 'service': service,
        if (description != null) 'description': description,
      };
}

/// VROOM Vehicle（运输工具，一辆 = 一天行程）
class VroomVehicle {
  const VroomVehicle({
    required this.id,
    required this.start,
    required this.end,
    this.profile = 'driving',
    this.maxTasks,
  });

  final int id;
  final List<double> start; // [longitude, latitude]
  final List<double> end; // [longitude, latitude]
  final String profile;
  final int? maxTasks; // 最多访问地点数

  Map<String, dynamic> toJson() => {
        'id': id,
        'start': start,
        'end': end,
        'profile': profile,
        if (maxTasks != null) 'max_tasks': maxTasks,
      };
}

/// VROOM 路线步骤类型
enum VroomStepType { start, job, end }

/// VROOM 路线中的单步骤
class VroomStep {
  const VroomStep({
    required this.type,
    required this.location,
    this.jobId,
    this.arrival = 0,
    this.duration = 0,
    this.description,
  });

  final VroomStepType type;
  final List<double> location;
  final int? jobId;
  final int arrival; // 到达时间（秒，基于出发）
  final int duration; // 累计行驶时长（秒）
  final String? description;

  factory VroomStep.fromJson(Map<String, dynamic> json) {
    final typeStr = json['type'] as String? ?? 'job';
    final type = switch (typeStr) {
      'start' => VroomStepType.start,
      'end' => VroomStepType.end,
      _ => VroomStepType.job,
    };
    final loc = (json['location'] as List).cast<num>();
    return VroomStep(
      type: type,
      location: [loc[0].toDouble(), loc[1].toDouble()],
      jobId: json['job'] as int?,
      arrival: json['arrival'] as int? ?? 0,
      duration: json['duration'] as int? ?? 0,
      description: json['description'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'type': switch (type) {
          VroomStepType.start => 'start',
          VroomStepType.end => 'end',
          VroomStepType.job => 'job',
        },
        'location': location,
        if (jobId != null) 'job': jobId,
        'arrival': arrival,
        'duration': duration,
        if (description != null) 'description': description,
      };
}

/// 路线分段（新接口 data.routes / dailyItineraries[].routes）
class VroomLeg {
  const VroomLeg({
    required this.from,
    required this.to,
    required this.distanceKm,
    required this.durationHours,
    this.geometry,
  });

  final String from;
  final String to;
  final double distanceKm;
  final double durationHours;
  final String? geometry;

  int get distanceMeters => (distanceKm * 1000).round();
  int get durationSeconds => (durationHours * 3600).round();

  factory VroomLeg.fromJson(Map<String, dynamic> json) {
    return VroomLeg(
      from: json['from'] as String? ?? '',
      to: json['to'] as String? ?? '',
      distanceKm: _toDouble(json['distance']),
      durationHours: _toDouble(json['duration']),
      geometry: json['geometry'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'from': from,
        'to': to,
        'distance': distanceKm,
        'duration': durationHours,
        if (geometry != null) 'geometry': geometry,
      };
}

/// 每日行程（新接口 data.dailyItineraries）
class VroomDailyItinerary {
  const VroomDailyItinerary({
    required this.day,
    required this.places,
    required this.totalDurationHours,
    required this.driveDurationHours,
    required this.stayDurationHours,
    required this.totalDistanceKm,
    required this.routes,
  });

  final int day;
  final List<String> places;
  final double totalDurationHours;
  final double driveDurationHours;
  final double stayDurationHours;
  final double totalDistanceKm;
  final List<VroomLeg> routes;

  factory VroomDailyItinerary.fromJson(Map<String, dynamic> json) {
    return VroomDailyItinerary(
      day: _toInt(json['day'], fallback: 1),
      places: (json['places'] as List? ?? []).map((e) => '$e').toList(),
      totalDurationHours: _toDouble(json['totalDuration']),
      driveDurationHours: _toDouble(json['driveDuration']),
      stayDurationHours: _toDouble(json['stayDuration']),
      totalDistanceKm: _toDouble(json['totalDistance']),
      routes: _asMapList(json['routes']).map(VroomLeg.fromJson).toList(),
    );
  }

  VroomRoute toVroomRoute() => VroomRoute(
        vehicleId: day,
        steps: const [],
        duration: (driveDurationHours * 3600).round(),
        distance: (totalDistanceKm * 1000).round(),
        legs: routes,
      );

  Map<String, dynamic> toJson() => {
        'day': day,
        'places': places,
        'totalDuration': totalDurationHours,
        'driveDuration': driveDurationHours,
        'stayDuration': stayDurationHours,
        'totalDistance': totalDistanceKm,
        'routes': routes.map((r) => r.toJson()).toList(),
      };
}

/// VROOM 单车（单日）路线
class VroomRoute {
  const VroomRoute({
    required this.vehicleId,
    required this.steps,
    required this.duration,
    required this.distance,
    this.geometry,
    this.legs = const [],
  });

  final int vehicleId;
  final List<VroomStep> steps;
  final int duration; // 总时长（秒）
  final int distance; // 总距离（米）
  final String? geometry; // encoded polyline（可选）
  final List<VroomLeg> legs; // 新接口分段信息（可选）

  factory VroomRoute.fromJson(Map<String, dynamic> json) {
    final stepMaps = _asMapList(json['steps']);
    final legs = _extractLegs(json);

    final vehicleId = _toInt(json['vehicle'], fallback: 0) > 0
        ? _toInt(json['vehicle'], fallback: 1)
        : _toInt(json['day'], fallback: 1);

    final hasLegacyShape = stepMaps.isNotEmpty || json['vehicle'] != null;

    final distance = hasLegacyShape
        ? _toInt(json['distance'], fallback: 0)
        : (_toDouble(
                  json['totalDistance'] ??
                      json['distance'] ??
                      json['distanceKm'],
                ) *
                1000)
            .round();
    final duration = hasLegacyShape
        ? _toInt(json['duration'], fallback: 0)
        : (_toDouble(
                  json['driveDuration'] ??
                      json['duration'] ??
                      json['totalDuration'],
                ) *
                3600)
            .round();

    return VroomRoute(
      vehicleId: vehicleId,
      steps: stepMaps.map(VroomStep.fromJson).toList(),
      duration: duration,
      distance: distance,
      geometry: json['geometry'] as String?,
      legs: legs,
    );
  }

  Map<String, dynamic> toJson() => {
        'vehicle': vehicleId,
        'steps': steps.map((s) => s.toJson()).toList(),
        'duration': duration,
        'distance': distance,
        if (geometry != null) 'geometry': geometry,
        if (legs.isNotEmpty) 'legs': legs.map((l) => l.toJson()).toList(),
      };
}

/// VROOM API 响应
class VroomResponse {
  const VroomResponse({
    required this.routes,
    this.unassigned = const [],
    this.computingTimes,
    this.routeType,
    this.order = const [],
    this.dailyItineraries = const [],
    this.totalDurationHours,
    this.totalDistanceKm,
    this.overviewGeometry,
  });

  final List<VroomRoute> routes;
  final List<int> unassigned; // 无法安排的 job id 列表
  final Map<String, int>? computingTimes;
  final String? routeType;
  final List<String> order; // 新接口：全局地点顺序
  final List<VroomDailyItinerary> dailyItineraries; // 新接口：按天行程
  final double? totalDurationHours; // 新接口：总时长（小时）
  final double? totalDistanceKm; // 新接口：总距离（公里）
  final String? overviewGeometry; // 新接口：完整路线 polyline

  factory VroomResponse.fromJson(Map<String, dynamic> json) {
    // computing_times may live directly on root or inside summary
    final summary = json['summary'] as Map<String, dynamic>?;
    final computingTimesRaw =
        (json['computing_times'] as Map<String, dynamic>?) ??
            (summary?['computing_times'] as Map<String, dynamic>?);

    final dailyItineraries = _asMapList(json['dailyItineraries'])
        .map(VroomDailyItinerary.fromJson)
        .toList();
    final parsedRoutes =
        _asMapList(json['routes']).map(VroomRoute.fromJson).toList();
    final dailyRoutes = dailyItineraries.map((d) => d.toVroomRoute()).toList();
    final hasDailyGeometry = dailyRoutes.any((r) {
      return r.geometry != null || r.legs.any((l) => l.geometry != null);
    });
    final routes = (dailyItineraries.isNotEmpty && hasDailyGeometry)
        ? dailyRoutes
        : parsedRoutes;

    return VroomResponse(
      routes: routes,
      unassigned: (json['unassigned'] as List? ?? [])
          .whereType<Map>()
          .map((u) => _toInt(u['id'], fallback: 0))
          .where((id) => id > 0)
          .toList(),
      computingTimes: computingTimesRaw?.map((k, v) => MapEntry(k, v as int)),
      routeType: json['routeType'] as String?,
      order: (json['order'] as List? ?? []).map((e) => '$e').toList(),
      dailyItineraries: dailyItineraries,
      totalDurationHours: json['totalDuration'] == null
          ? null
          : _toDouble(json['totalDuration']),
      totalDistanceKm: json['totalDistance'] == null
          ? null
          : _toDouble(json['totalDistance']),
      overviewGeometry: json['overviewGeometry'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'routes': routes.map((r) => r.toJson()).toList(),
        'unassigned': unassigned.map((id) => {'id': id}).toList(),
        if (computingTimes != null) 'computing_times': computingTimes,
        if (routeType != null) 'routeType': routeType,
        if (order.isNotEmpty) 'order': order,
        if (dailyItineraries.isNotEmpty)
          'dailyItineraries': dailyItineraries.map((d) => d.toJson()).toList(),
        if (totalDurationHours != null) 'totalDuration': totalDurationHours,
        if (totalDistanceKm != null) 'totalDistance': totalDistanceKm,
        if (overviewGeometry != null) 'overviewGeometry': overviewGeometry,
      };
}

class RoutePlanningResult {
  const RoutePlanningResult({
    this.vroomResponse,
    this.errorMessage,
    this.rawCode,
  });

  final VroomResponse? vroomResponse;
  final String? errorMessage;
  final int? rawCode;

  bool get isSuccess => vroomResponse != null;
}

// ─────────────────────────────────────────────────────────────
// Route geometry helpers
// ─────────────────────────────────────────────────────────────

/// Extracts line coordinates in `[lon, lat]` for a VROOM route.
///
/// Priority:
/// 1) Decode `route.geometry` (if present)
/// 2) Fall back to coordinates from `route.steps`
List<List<double>> extractVroomRouteCoordinates(VroomRoute route) {
  final legCoordinates = <List<double>>[];
  for (final leg in route.legs) {
    final decoded = decodeVroomPolylineGeometry(leg.geometry);
    if (decoded.length < 2) continue;
    if (legCoordinates.isEmpty) {
      legCoordinates.addAll(decoded);
      continue;
    }
    final shouldDropFirst =
        _distance2(legCoordinates.last, decoded.first) < 1e-12;
    legCoordinates.addAll(shouldDropFirst ? decoded.skip(1) : decoded);
  }
  if (legCoordinates.length >= 2) return legCoordinates;

  final stepCoordinates = route.steps
      .where((s) {
        return s.type == VroomStepType.job ||
            s.type == VroomStepType.start ||
            s.type == VroomStepType.end;
      })
      .map((s) => [s.location[0], s.location[1]])
      .toList(growable: false);

  final decoded = decodeVroomPolylineGeometry(
    route.geometry,
    fallbackStart: stepCoordinates.isNotEmpty ? stepCoordinates.first : null,
    fallbackEnd: stepCoordinates.length > 1 ? stepCoordinates.last : null,
  );

  if (decoded.length >= 2) return decoded;
  return stepCoordinates;
}

/// Decodes encoded polyline geometry (supports precision 5 and 6).
///
/// Returns coordinates in `[lon, lat]`.
List<List<double>> decodeVroomPolylineGeometry(
  String? encoded, {
  List<double>? fallbackStart,
  List<double>? fallbackEnd,
}) {
  final text = encoded?.trim();
  if (text == null || text.isEmpty) return const [];

  final p5 = _decodePolyline(text, precision: 5);
  final p6 = _decodePolyline(text, precision: 6);

  final candidates = [p5, p6].where(_isValidCoordinateList).toList();
  if (candidates.isEmpty) return const [];
  if (candidates.length == 1) return candidates.first;

  final refStart = fallbackStart;
  final refEnd = fallbackEnd;

  if (refStart != null) {
    final scoreA = _endpointScore(candidates[0], refStart, refEnd);
    final scoreB = _endpointScore(candidates[1], refStart, refEnd);
    return scoreA <= scoreB ? candidates[0] : candidates[1];
  }

  final spanA = _coordinateSpan(candidates[0]);
  final spanB = _coordinateSpan(candidates[1]);
  return spanA >= spanB ? candidates[0] : candidates[1];
}

List<List<double>> _decodePolyline(String encoded, {required int precision}) {
  try {
    final factor = math.pow(10, precision).toDouble();
    final points = <List<double>>[];

    int index = 0;
    int lat = 0;
    int lon = 0;

    while (index < encoded.length) {
      int result = 0;
      int shift = 0;
      int byte;
      do {
        if (index >= encoded.length) return const [];
        byte = encoded.codeUnitAt(index++) - 63;
        result |= (byte & 0x1f) << shift;
        shift += 5;
      } while (byte >= 0x20);

      final deltaLat = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
      lat += deltaLat;

      result = 0;
      shift = 0;
      do {
        if (index >= encoded.length) return const [];
        byte = encoded.codeUnitAt(index++) - 63;
        result |= (byte & 0x1f) << shift;
        shift += 5;
      } while (byte >= 0x20);

      final deltaLon = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
      lon += deltaLon;

      points.add([lon / factor, lat / factor]);
    }

    return points;
  } catch (_) {
    return const [];
  }
}

bool _isValidCoordinateList(List<List<double>> coords) {
  if (coords.length < 2) return false;
  for (final c in coords) {
    if (c.length != 2) return false;
    if (c[0].isNaN || c[1].isNaN) return false;
    if (c[0].abs() > 180 || c[1].abs() > 90) return false;
  }
  return true;
}

double _endpointScore(
  List<List<double>> points,
  List<double> start,
  List<double>? end,
) {
  final first = points.first;
  final last = points.last;
  var score = _distance2(first, start);
  if (end != null) {
    score += _distance2(last, end);
  }
  return score;
}

double _distance2(List<double> a, List<double> b) {
  final dx = a[0] - b[0];
  final dy = a[1] - b[1];
  return dx * dx + dy * dy;
}

double _coordinateSpan(List<List<double>> points) {
  var minLon = points.first[0];
  var maxLon = points.first[0];
  var minLat = points.first[1];
  var maxLat = points.first[1];
  for (final p in points.skip(1)) {
    if (p[0] < minLon) minLon = p[0];
    if (p[0] > maxLon) maxLon = p[0];
    if (p[1] < minLat) minLat = p[1];
    if (p[1] > maxLat) maxLat = p[1];
  }
  return (maxLon - minLon).abs() + (maxLat - minLat).abs();
}

double _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}

int _toInt(dynamic value, {required int fallback}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

List<Map<String, dynamic>> _asMapList(dynamic value) {
  if (value is! List) return const [];
  return value
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();
}

List<VroomLeg> _extractLegs(Map<String, dynamic> json) {
  final nestedRoutes = _asMapList(json['routes']);
  if (nestedRoutes.isNotEmpty) {
    return nestedRoutes.map(VroomLeg.fromJson).toList();
  }

  if (json['from'] != null || json['to'] != null) {
    return [VroomLeg.fromJson(json)];
  }
  return const [];
}

// ─────────────────────────────────────────────────────────────
// Route Planning Service
// ─────────────────────────────────────────────────────────────

/// 路线规划服务（VROOM API）
///
/// 占位符 base URL 需替换为真实部署地址：
///   _baseUrl → YOUR_ROUTE_API_HOST
class RoutePlanningService {
  RoutePlanningService._();
  static final RoutePlanningService instance = RoutePlanningService._();

  static const String _baseUrl = AppEnv.apiBaseUrl;

  late final Dio _dio = Dio(
    BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      headers: {'Content-Type': 'application/json'},
    ),
  );

  /// 直接调用后台 /api/plan/generate。
  ///
  /// 默认仅传 `text`；当 [places] 非空时会额外携带完整地点参数，
  /// 由后端优先使用坐标重建路线。
  Future<RoutePlanningResult> planFromTextResult(
    String text, {
    List<Map<String, dynamic>> places = const [],
    int? days,
  }) async {
    final body = <String, dynamic>{
      'text': text,
      if (places.isNotEmpty) 'places': places,
      if (days != null) 'days': days,
    };
    debugPrint('[RoutePlanningService] planFromText body: $body');
    try {
      final response = await _dio.post(
        '/api/plan/generate',
        data: jsonEncode(body),
      );
      if (response.statusCode != 200) {
        return RoutePlanningResult(
          errorMessage: '服务繁忙，请稍后再试',
          rawCode: response.statusCode,
        );
      }
      return _parsePlanGenerateResponse(response.data);
    } on DioException catch (e) {
      final message = _mapDioError(e);
      debugPrint('[RoutePlanningService] 请求失败: $message, raw=$e');
      return RoutePlanningResult(
        errorMessage: message,
        rawCode: e.response?.statusCode,
      );
    } catch (e) {
      debugPrint('[RoutePlanningService] 解析失败: $e');
      return const RoutePlanningResult(
        errorMessage: '服务繁忙，请稍后再试',
      );
    }
  }

  /// 使用完整地点参数调用 /api/plan/generate。
  Future<RoutePlanningResult> planFromPlacesResult({
    required List<Map<String, dynamic>> places,
    required int days,
  }) async {
    if (places.isEmpty) {
      return const RoutePlanningResult(errorMessage: '请先添加地点');
    }
    final text = places
        .map((e) => (e['name'] as String? ?? '').trim())
        .where((name) => name.isNotEmpty)
        .join(' ');
    return planFromTextResult(
      text,
      places: places,
      days: days,
    );
  }

  /// 向后兼容：仅返回解析出的响应，失败返回 null。
  Future<VroomResponse?> planFromText(String text) async {
    final result = await planFromTextResult(text);
    return result.vroomResponse;
  }

  /// 根据前端可编辑草稿重新计算路线。
  ///
  /// 约定后端接口：POST /api/plan/recompute
  Future<RoutePlanningResult> recomputePlan({
    String? planId,
    int? baseRevision,
    String? travelMode,
    required List<Map<String, dynamic>> places,
    required List<String> order,
    required List<Map<String, dynamic>> dailyAssignments,
    Map<String, dynamic>? notes,
  }) async {
    if (places.isEmpty || order.isEmpty) {
      return const RoutePlanningResult(errorMessage: '请先添加地点');
    }

    final body = <String, dynamic>{
      if (planId != null && planId.trim().isNotEmpty) 'planId': planId.trim(),
      if (baseRevision != null) 'baseRevision': baseRevision,
      if (travelMode != null && travelMode.trim().isNotEmpty)
        'travelMode': travelMode.trim(),
      'places': places,
      'order': order,
      'dailyAssignments': dailyAssignments,
      if (notes != null) 'notes': notes,
      'options': {
        'returnGeometry': true,
        'geometryPrecision': 5,
      },
    };

    try {
      final response = await _dio.post(
        '/api/plan/recompute',
        data: jsonEncode(body),
      );
      if (response.statusCode != 200) {
        return RoutePlanningResult(
          errorMessage: '服务繁忙，请稍后再试',
          rawCode: response.statusCode,
        );
      }
      return _parsePlanGenerateResponse(response.data);
    } on DioException catch (e) {
      final message = _mapDioError(e);
      debugPrint('[RoutePlanningService] recompute 请求失败: $message, raw=$e');
      return RoutePlanningResult(
        errorMessage: message,
        rawCode: e.response?.statusCode,
      );
    } catch (e) {
      debugPrint('[RoutePlanningService] recompute 解析失败: $e');
      return const RoutePlanningResult(
        errorMessage: '服务繁忙，请稍后再试',
      );
    }
  }

  /// 调用 VROOM API 规划多天路线。
  ///
  /// - [places]    : 所有兴趣点坐标 [{name, lat, lon}]
  /// - [days]      : 天数，自动按天拆分车辆
  /// - [startLoc]  : 每天出发地（默认第一个地点）
  /// - [serviceSeconds] : 每个地点默认停留时长
  Future<VroomResponse?> planRoute({
    required List<Map<String, dynamic>> places,
    required int days,
    List<double>? startLoc,
    int serviceSeconds = 3600,
  }) async {
    if (places.isEmpty) return null;

    final start = startLoc ??
        [places.first['lon'] as double, places.first['lat'] as double];

    // 构建 jobs（每个地点一个 job）
    final jobs = places.asMap().entries.map((e) {
      return VroomJob(
        id: e.key + 1,
        location: [e.value['lon'] as double, e.value['lat'] as double],
        service: serviceSeconds,
        description: e.value['name'] as String?,
      ).toJson();
    }).toList();

    // 构建 vehicles（每天一辆，均从同一起点出发返回）
    final vehicles = List.generate(
      days,
      (i) => VroomVehicle(
        id: i + 1,
        start: start,
        end: start,
        maxTasks: (places.length / days).ceil() + 1,
      ).toJson(),
    );

    final body = {
      'jobs': jobs,
      'vehicles': vehicles,
    };

    try {
      final response =
          await _dio.post('/api/plan/generate', data: jsonEncode(body));
      if (response.statusCode != 200) {
        debugPrint('[RoutePlanningService] 非 200 响应: ${response.statusCode}');
        return null;
      }
      return _parsePlanGenerateResponse(response.data).vroomResponse;
    } on DioException catch (e) {
      debugPrint('[RoutePlanningService] 请求失败: $e');
      return null;
    }
  }

  /// 快速估算两地点之间的直线距离（公里），无需网络
  static double haversineKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const r = 6371.0;
    final dLat = _rad(lat2 - lat1);
    final dLon = _rad(lon2 - lon1);
    final a =
        _sin2(dLat / 2) + _cos(_rad(lat1)) * _cos(_rad(lat2)) * _sin2(dLon / 2);
    return r * 2 * _asin(a);
  }

  static double _rad(double d) => d * 3.141592653589793 / 180;
  static double _sin2(double r) {
    final s = _sin(r);
    return s * s;
  }

  static double _sin(double r) => _approxSin(r);
  static double _cos(double r) => _approxSin(r + 1.5707963267948966);
  static double _asin(double x) => x > 1
      ? 1.5707963267948966
      : (x < -1 ? -1.5707963267948966 : _approxAsin(x));

  static double _approxSin(double r) {
    // Fast Taylor series sin approximation (enough precision for distance)
    r = r % (2 * 3.141592653589793);
    if (r > 3.141592653589793) r -= 2 * 3.141592653589793;
    if (r < -3.141592653589793) r += 2 * 3.141592653589793;
    final r2 = r * r;
    return r * (1 - r2 / 6 * (1 - r2 / 20 * (1 - r2 / 42)));
  }

  static double _approxAsin(double x) {
    // sqrt(1-x*x) via identity, then atan
    final abs = x < 0 ? -x : x;
    final result =
        3.141592653589793 / 2 - _approxAtan2(_approxSqrt(1 - abs * abs), abs);
    return x < 0 ? -result : result;
  }

  static double _approxSqrt(double x) {
    if (x <= 0) return 0;
    double r = x;
    for (int i = 0; i < 10; i++) {
      r = 0.5 * (r + x / r);
    }
    return r;
  }

  static double _approxAtan2(double y, double x) {
    if (x == 0) return y >= 0 ? 1.5707963267948966 : -1.5707963267948966;
    final ratio = y / x;
    final abs = ratio < 0 ? -ratio : ratio;
    final atan = abs * (0.9817 - 0.1963 * abs * abs) / (1 + 0.2845 * abs * abs);
    if (x < 0) {
      return ratio >= 0 ? atan + 3.141592653589793 : atan - 3.141592653589793;
    }
    return ratio >= 0 ? atan : -atan;
  }

  RoutePlanningResult _parsePlanGenerateResponse(dynamic payload) {
    if (payload is! Map) {
      return const RoutePlanningResult(errorMessage: '服务繁忙，请稍后再试');
    }
    final map = Map<String, dynamic>.from(payload);

    if (map.containsKey('success')) {
      final success = map['success'] == true;
      final code = _toInt(map['code'], fallback: -1);
      if (!success || code != 0) {
        final message = (map['message'] as String?)?.trim();
        return RoutePlanningResult(
          errorMessage: (message == null || message.isEmpty)
              ? _friendlyMessageByCode(code)
              : message,
          rawCode: code,
        );
      }
      final data = map['data'];
      if (data is! Map) {
        return const RoutePlanningResult(errorMessage: '服务繁忙，请稍后再试');
      }
      try {
        return RoutePlanningResult(
          vroomResponse:
              VroomResponse.fromJson(Map<String, dynamic>.from(data)),
          rawCode: code,
        );
      } catch (_) {
        return const RoutePlanningResult(errorMessage: '服务繁忙，请稍后再试');
      }
    }

    final code =
        map.containsKey('code') ? _toInt(map['code'], fallback: -1) : 0;
    if (code != 0) {
      final message = (map['message'] as String?)?.trim();
      return RoutePlanningResult(
        errorMessage: (message == null || message.isEmpty)
            ? _friendlyMessageByCode(code)
            : message,
        rawCode: code,
      );
    }

    final data = map['data'];
    final parsedData = data is Map<String, dynamic>
        ? data
        : (data is Map ? Map<String, dynamic>.from(data) : map);
    try {
      return RoutePlanningResult(
        vroomResponse: VroomResponse.fromJson(parsedData),
        rawCode: code,
      );
    } catch (_) {
      return const RoutePlanningResult(errorMessage: '服务繁忙，请稍后再试');
    }
  }

  String _friendlyMessageByCode(int code) {
    if (code >= 500) return '服务繁忙，请稍后再试';
    if (code == 408) return '网络连接失败，请稍后重试';
    if (code == 429) return '服务繁忙，请稍后再试';
    if (code >= 400) return '请求失败，请稍后重试';
    return '服务繁忙，请稍后再试';
  }

  String _mapDioError(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return '网络连接失败，请稍后重试';
    }
    if (e.type == DioExceptionType.badResponse) {
      final status = e.response?.statusCode ?? 0;
      if (status >= 500 || status == 429) return '服务繁忙，请稍后再试';
      return '请求失败，请稍后重试';
    }
    return '网络连接失败，请稍后重试';
  }
}
