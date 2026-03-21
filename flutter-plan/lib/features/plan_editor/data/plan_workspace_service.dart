import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/services/route_planning_service.dart';
import '../../plan/domain/models/travel_plan.dart';

class PlanWorkspaceEntry {
  const PlanWorkspaceEntry({
    required this.draftId,
    required this.title,
    required this.sourceType,
    required this.locationCount,
    required this.locationNames,
    required this.updatedAt,
    required this.planJson,
    this.sourcePlanId,
    this.vroomJson,
    this.editorMetaJson,
  });

  final String draftId;
  final String title;
  final String sourceType;
  final String? sourcePlanId;
  final int locationCount;
  final List<String> locationNames;
  final DateTime updatedAt;
  final String planJson;
  final String? vroomJson;
  final String? editorMetaJson;

  TravelPlan get plan {
    final decoded = jsonDecode(planJson);
    if (decoded is Map<String, dynamic>) {
      return TravelPlan.fromJson(decoded);
    }
    return TravelPlan.fromJson(Map<String, dynamic>.from(decoded as Map));
  }

  VroomResponse? get vroomResponse {
    final raw = vroomJson?.trim();
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return VroomResponse.fromJson(decoded);
      }
      if (decoded is Map) {
        return VroomResponse.fromJson(Map<String, dynamic>.from(decoded));
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic>? get editorMeta {
    final raw = editorMetaJson?.trim();
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
      return null;
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> toJson() => {
        'draftId': draftId,
        'title': title,
        'sourceType': sourceType,
        if (sourcePlanId != null) 'sourcePlanId': sourcePlanId,
        'locationCount': locationCount,
        'locationNames': locationNames,
        'updatedAt': updatedAt.toIso8601String(),
        'planJson': planJson,
        if (vroomJson != null) 'vroomJson': vroomJson,
        if (editorMetaJson != null) 'editorMetaJson': editorMetaJson,
      };

  factory PlanWorkspaceEntry.fromJson(Map<String, dynamic> json) {
    final rawNames = json['locationNames'] as List? ?? const [];
    return PlanWorkspaceEntry(
      draftId: '${json['draftId'] ?? ''}',
      title: '${json['title'] ?? '未命名计划'}',
      sourceType: '${json['sourceType'] ?? 'input'}',
      sourcePlanId: json['sourcePlanId'] == null
          ? null
          : '${json['sourcePlanId']}'.trim().isEmpty
              ? null
              : '${json['sourcePlanId']}',
      locationCount: (json['locationCount'] as num?)?.toInt() ?? 0,
      locationNames: rawNames.map((e) => '$e').toList(growable: false),
      updatedAt: DateTime.tryParse('${json['updatedAt'] ?? ''}') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      planJson: '${json['planJson'] ?? '{}'}',
      vroomJson: json['vroomJson'] == null ? null : '${json['vroomJson']}',
      editorMetaJson:
          json['editorMetaJson'] == null ? null : '${json['editorMetaJson']}',
    );
  }
}

class PlanWorkspaceService {
  PlanWorkspaceService._();
  static final PlanWorkspaceService instance = PlanWorkspaceService._();

  static const _kStorageKey = 'plan_workspace_entries_v2';
  static const _kMaxEntries = 12;

  String generateDraftId() =>
      'draft_${DateTime.now().microsecondsSinceEpoch.toString()}';

  Future<List<PlanWorkspaceEntry>> listEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kStorageKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final entries = decoded
          .whereType<Map>()
          .map((e) => PlanWorkspaceEntry.fromJson(Map<String, dynamic>.from(e)))
          .where((e) => e.draftId.trim().isNotEmpty)
          .toList(growable: false)
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return entries;
    } catch (_) {
      return const [];
    }
  }

  Future<PlanWorkspaceEntry?> getEntry(String draftId) async {
    final entries = await listEntries();
    for (final entry in entries) {
      if (entry.draftId == draftId) return entry;
    }
    return null;
  }

  Future<PlanWorkspaceEntry> saveBundle({
    required String draftId,
    required String title,
    required String sourceType,
    required TravelPlan plan,
    String? sourcePlanId,
    VroomResponse? vroomResponse,
    Map<String, dynamic>? editorMeta,
  }) async {
    final trimmedId = draftId.trim();
    if (trimmedId.isEmpty) {
      throw ArgumentError.value(draftId, 'draftId', 'must not be empty');
    }

    final activeLocations = plan.locations.where((e) => !e.isDeleted).toList();
    final entry = PlanWorkspaceEntry(
      draftId: trimmedId,
      title: title.trim().isEmpty ? plan.title : title.trim(),
      sourceType: sourceType.trim().isEmpty ? 'input' : sourceType.trim(),
      sourcePlanId: sourcePlanId?.trim().isEmpty == true ? null : sourcePlanId,
      locationCount: activeLocations.length,
      locationNames: activeLocations.map((e) => e.name).toList(growable: false),
      updatedAt: DateTime.now(),
      planJson: _stripPlanRoutePoints(plan),
      vroomJson: _stripVroomGeometries(vroomResponse),
      editorMetaJson: editorMeta == null ? null : jsonEncode(editorMeta),
    );

    final entries =
        (await listEntries()).where((e) => e.draftId != trimmedId).toList();
    entries.insert(0, entry);
    if (entries.length > _kMaxEntries) {
      entries.removeRange(_kMaxEntries, entries.length);
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kStorageKey,
      jsonEncode(entries.map((e) => e.toJson()).toList(growable: false)),
    );
    return entry;
  }

  /// Strips `points` arrays from each route in the TravelPlan before
  /// persisting to SharedPreferences. Route points are only used for map
  /// rendering and can be large; the map layer falls back to straight segments
  /// between waypoints when points are absent.
  static String _stripPlanRoutePoints(TravelPlan plan) {
    final json = plan.toJson();
    final routes = json['routes'];
    if (routes is List) {
      for (final route in routes) {
        if (route is Map) route.remove('points');
      }
    }
    return jsonEncode(json);
  }

  /// Removes encoded polyline geometry strings from a serialised VroomResponse
  /// map before it is written to NSUserDefaults / SharedPreferences.
  ///
  /// Geometry strings are large (often tens of KB each) and are only needed
  /// for rendering route lines – they can be omitted here because the map
  /// layer falls back to straight segments between waypoints when geometry is
  /// absent.
  static String? _stripVroomGeometries(VroomResponse? response) {
    if (response == null) return null;
    final json = response.toJson();
    _stripGeometryRecursive(json);
    return jsonEncode(json);
  }

  static void _stripGeometryRecursive(dynamic node) {
    if (node is Map) {
      node.remove('geometry');
      for (final value in node.values.toList()) {
        _stripGeometryRecursive(value);
      }
    } else if (node is List) {
      for (final item in node) {
        _stripGeometryRecursive(item);
      }
    }
  }
}

final planWorkspaceServiceProvider = Provider<PlanWorkspaceService>((ref) {
  return PlanWorkspaceService.instance;
});

final recentPlanDraftsProvider =
    FutureProvider<List<PlanWorkspaceEntry>>((ref) async {
  return ref.watch(planWorkspaceServiceProvider).listEntries();
});
