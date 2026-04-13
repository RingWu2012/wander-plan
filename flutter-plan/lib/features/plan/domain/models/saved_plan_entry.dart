import 'dart:convert';

import '../../../plan_editor/domain/models/plan_editor_models.dart';

/// 本地保存的旅行计划摘要（平台无关，供 ProfilePage 使用）
class SavedPlanEntry {
  const SavedPlanEntry({
    required this.id,
    required this.title,
    required this.queryKeyword,
    required this.locationNames,
    required this.locationCount,
    this.createdAt,
    this.updatedAt,
    this.locationsJson = '[]',
    this.routesJson = '{}',
    this.dailyItinerariesJson = '[]',
    this.coverImagePath,
    this.pbRecordId,
    this.visibility = 'private',
    this.shareToken,
    this.sharedWithJson = '[]',
  });

  /// Isar autoIncrement ID（Web 上为 0）
  final int id;
  final String title;
  final String queryKeyword;
  final List<String> locationNames;
  final int locationCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// 原始地点 JSON（用于还原 TravelPlan）
  final String locationsJson;
  final String routesJson;
  final String dailyItinerariesJson;
  final String? coverImagePath;

  // ── PocketBase 同步 & 可见性 ──────────────────────────────

  /// PocketBase record ID（同步后填充）
  final String? pbRecordId;

  /// 可见性：private / shared / public
  final String visibility;

  /// 邀请 token（shared 模式时存在）
  final String? shareToken;

  /// 被邀请查看的用户 JSON 数组
  final String sharedWithJson;

  /// 解析 sharedWith 列表
  List<String> get sharedWithIds {
    try {
      return List<String>.from(jsonDecode(sharedWithJson) as List<dynamic>);
    } catch (_) {
      return [];
    }
  }

  /// 解析地点列表 [{name, lat, lon}]
  List<Map<String, dynamic>> get parseLocations {
    try {
      return (jsonDecode(locationsJson) as List<dynamic>)
          .map((e) => e as Map<String, dynamic>)
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// 解析 dailyItineraries 原始 JSON 列表
  List<Map<String, dynamic>> get parseDailyItineraries {
    try {
      return (jsonDecode(dailyItinerariesJson) as List<dynamic>)
          .map((e) => e as Map<String, dynamic>)
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// 解析 routesJson（约定结构：{ "vroom": {...}, "editorMeta": {...} }）
  Map<String, dynamic> get parseRoutesBundle {
    try {
      final decoded = jsonDecode(routesJson);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
      return const {};
    } catch (_) {
      return const {};
    }
  }

  PlanEditorMeta? get parseEditorMeta {
    final bundle = parseRoutesBundle;
    final meta = bundle['editorMeta'];
    if (meta is Map<String, dynamic>) return PlanEditorMeta.fromJson(meta);
    if (meta is Map) {
      return PlanEditorMeta.fromJson(Map<String, dynamic>.from(meta));
    }
    return null;
  }
}
