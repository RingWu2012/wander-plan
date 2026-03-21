import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'models/user_plan.dart';
import 'models/isar_travel_plan.dart';
import 'models/isar_classic_plan.dart';
import 'models/geo_info.dart';
import 'models/geo_search_cache.dart';
import 'models/plan_draft_cache.dart';
import 'models/active_plan.dart';

/// Isar 数据库单例服务
class IsarService {
  IsarService._();
  static final IsarService instance = IsarService._();

  Isar? _isar;

  Isar get db {
    assert(_isar != null, 'IsarService not initialized. Call init() first.');
    return _isar!;
  }

  bool get isInitialized => _isar != null;

  Future<void> init() async {
    if (_isar != null) return;
    final dir = await getApplicationDocumentsDirectory();
    _isar = await Isar.open(
      [
        UserPlanSchema,
        IsarTravelPlanSchema,
        IsarClassicPlanSchema,
        GeoInfoSchema,
        GeoSearchCacheSchema,
        PlanDraftCacheSchema,
        ActivePlanSchema,
      ],
      directory: dir.path,
      name: 'wander_plan',
    );
  }

  Future<void> close() async {
    await _isar?.close();
    _isar = null;
  }
}

final isarServiceProvider = Provider<IsarService>((_) => IsarService.instance);
