import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/route_planning_service.dart';
import '../../../../core/widgets/main_scaffold.dart';
import '../../../home/presentation/providers/plan_query_provider.dart';
import '../../../plan/domain/models/plan_handle.dart';
import '../../../plan/domain/models/saved_plan_entry.dart';
import '../../../plan/domain/models/travel_plan.dart';
import '../../../plan_editor/domain/models/plan_editor_models.dart';

TravelPlan buildSavedPlan(SavedPlanEntry entry) {
  final locations = entry.parseLocations;
  final dailyRaw = entry.parseDailyItineraries;
  final vroom = buildSavedPlanVroom(entry);
  final bundle = entry.parseRoutesBundle;

  return TravelPlan(
    id: entry.id.toString(),
    title: entry.title,
    userId: 'local',
    routeType: vroom?.routeType,
    orderedPlaceIds: _readStringList(vroom?.order),
    overviewGeometry: _readTrimmedString(vroom?.overviewGeometry),
    coverImage: _readTrimmedString(entry.coverImagePath),
    locations: locations.asMap().entries.map((ev) {
      final location = ev.value;
      return TravelLocation(
        id: '${location['id'] ?? 'loc_${ev.key + 1}'}',
        name: location['name'] as String? ?? '',
        latitude: (location['lat'] as num?)?.toDouble() ??
            (location['latitude'] as num?)?.toDouble() ??
            0.0,
        longitude: (location['lon'] as num?)?.toDouble() ??
            (location['longitude'] as num?)?.toDouble() ??
            0.0,
        images: _parsePlanImages(location['images']),
        isDeleted: location['isDeleted'] == true,
        order: (location['order'] as num?)?.toInt(),
      );
    }).toList(growable: false),
    routes: _parseRoutes(bundle['routes']),
    dailyItineraries: dailyRaw
        .map((item) => DailyItinerary.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false),
    galleryImages: _parsePlanImages(bundle['galleryImages']),
    locationImages: _parseLocationImages(bundle['locationImages']),
    createdAt: entry.createdAt,
    updatedAt: entry.updatedAt,
  );
}

VroomResponse? buildSavedPlanVroom(SavedPlanEntry entry) {
  try {
    final bundle = entry.parseRoutesBundle;
    final raw = bundle['vroom'];
    if (raw is Map<String, dynamic>) {
      return VroomResponse.fromJson(raw);
    }
    if (raw is Map) {
      return VroomResponse.fromJson(Map<String, dynamic>.from(raw));
    }
  } catch (_) {}
  return null;
}

TravelPlan resolveSavedPlan(
  SavedPlanEntry entry,
  PlanQueryState queryState,
) {
  final livePlan = queryState.selectedPlan;
  if (livePlan != null && livePlan.id == entry.id.toString()) return livePlan;
  return buildSavedPlan(entry);
}

VroomResponse? resolveSavedPlanVroom(
  SavedPlanEntry entry,
  PlanQueryState queryState,
) {
  final livePlan = queryState.selectedPlan;
  if (livePlan != null && livePlan.id == entry.id.toString()) {
    return queryState.vroomResponse;
  }
  return buildSavedPlanVroom(entry);
}

PlanEditorMeta? savedPlanEditorMeta(SavedPlanEntry entry) {
  final meta = entry.parseEditorMeta;
  if (meta == null) return null;
  return meta.copyWith(isDirty: false);
}

Future<void> openSavedPlanEditor(WidgetRef ref, SavedPlanEntry entry) async {
  final queryState = ref.read(planQueryProvider);
  final plan = resolveSavedPlan(entry, queryState);
  final vroom = resolveSavedPlanVroom(entry, queryState);
  await ref.read(planQueryProvider.notifier).loadPlan(
        plan,
        vroomResponse: vroom,
        editorMeta: savedPlanEditorMeta(entry),
        handle: PlanHandle(
          draftId: 'saved:${entry.id}',
          origin: PlanOrigin.saved,
          sourcePlanId: '${entry.id}',
          savedPlanId: entry.id,
        ),
      );
  ref.read(bottomNavIndexProvider.notifier).state = 0;
}

List<TravelLocation> orderedSavedPlanLocations(TravelPlan plan) {
  final activeLocations = plan.locations
      .where((location) => !location.isDeleted)
      .toList(growable: false);
  if (activeLocations.isEmpty) return const [];

  final byId = {
    for (final location in activeLocations) location.id: location,
  };
  final ordered = <TravelLocation>[];
  final consumedIds = <String>{};

  void appendLocationId(String? locationId) {
    if (locationId == null || !consumedIds.add(locationId)) return;
    final location = byId[locationId];
    if (location != null) ordered.add(location);
  }

  for (final locationId in plan.orderedPlaceIds) {
    appendLocationId(locationId);
  }
  final sortedDaily = plan.dailyItineraries.toList(growable: false)
    ..sort((a, b) => a.day.compareTo(b.day));
  for (final itinerary in sortedDaily) {
    for (final locationId in itinerary.locationIds) {
      appendLocationId(locationId);
    }
  }

  final remaining = activeLocations
      .where((location) => !consumedIds.contains(location.id))
      .toList();
  remaining.sort((a, b) {
    final ao = a.order ?? 1 << 20;
    final bo = b.order ?? 1 << 20;
    if (ao != bo) return ao.compareTo(bo);
    return a.name.compareTo(b.name);
  });
  ordered.addAll(remaining);
  return ordered;
}

List<String> _readStringList(Object? raw) {
  if (raw is! List) return const [];
  return raw
      .map((value) => '$value'.trim())
      .where((value) => value.isNotEmpty)
      .toList(growable: false);
}

String? _readTrimmedString(Object? raw) {
  if (raw is! String) return null;
  final value = raw.trim();
  return value.isEmpty ? null : value;
}

List<PlanImage> _parsePlanImages(Object? raw) {
  if (raw is! List) return const [];
  return raw
      .whereType<Map>()
      .map((item) => PlanImage.fromJson(Map<String, dynamic>.from(item)))
      .toList(growable: false);
}

Map<String, List<PlanImage>> _parseLocationImages(Object? raw) {
  if (raw is! Map) return const {};
  final parsed = <String, List<PlanImage>>{};
  raw.forEach((key, value) {
    final images = _parsePlanImages(value);
    if (images.isEmpty) return;
    parsed['$key'] = images;
  });
  return parsed;
}

List<TravelRoute> _parseRoutes(Object? raw) {
  if (raw is! List) return const [];
  return raw
      .whereType<Map>()
      .map((item) => TravelRoute.fromJson(Map<String, dynamic>.from(item)))
      .toList(growable: false);
}
