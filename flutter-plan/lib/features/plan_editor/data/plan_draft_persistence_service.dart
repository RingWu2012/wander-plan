import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/models/plan_editor_models.dart';

class PlanDraftPersistenceService {
  PlanDraftPersistenceService._();
  static final PlanDraftPersistenceService instance =
      PlanDraftPersistenceService._();

  static const _kPrefix = 'plan_editor_draft_v1_';

  String _key(String planId) => '$_kPrefix$planId';

  Future<void> saveDraft(String planId, EditableDraft draft) async {
    if (planId.trim().isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(planId), jsonEncode(draft.toJson()));
  }

  Future<EditableDraft?> loadDraft(String planId) async {
    if (planId.trim().isEmpty) return null;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(planId));
    if (raw == null || raw.isEmpty) return null;
    try {
      final parsed = jsonDecode(raw);
      if (parsed is! Map<String, dynamic>) return null;
      return EditableDraft.fromJson(parsed);
    } catch (_) {
      return null;
    }
  }

  Future<void> clearDraft(String planId) async {
    if (planId.trim().isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(planId));
  }
}
