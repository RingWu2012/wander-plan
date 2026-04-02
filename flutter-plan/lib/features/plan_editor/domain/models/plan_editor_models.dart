import 'dart:math' as math;

import '../../../plan/domain/models/travel_plan.dart';
import '../../../../core/services/route_planning_service.dart';

class ServerPlace {
  const ServerPlace({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
  });

  final String id;
  final String name;
  final double latitude;
  final double longitude;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'latitude': latitude,
        'longitude': longitude,
      };
}

class ServerRouteLeg {
  const ServerRouteLeg({
    required this.day,
    required this.fromId,
    required this.toId,
    required this.fromName,
    required this.toName,
    required this.distanceKm,
    required this.durationHours,
    this.geometry,
  });

  final int day;
  final String fromId;
  final String toId;
  final String fromName;
  final String toName;
  final double distanceKm;
  final double durationHours;
  final String? geometry;

  String get pairKey => '$fromId->$toId';

  Map<String, dynamic> toJson() => {
        'day': day,
        'fromId': fromId,
        'toId': toId,
        'fromName': fromName,
        'toName': toName,
        'distance': distanceKm,
        'duration': durationHours,
        if (geometry != null) 'geometry': geometry,
      };
}

class ServerDayPlan {
  const ServerDayPlan({
    required this.day,
    required this.placeIds,
    required this.totalDurationHours,
    required this.driveDurationHours,
    required this.stayDurationHours,
    required this.totalDistanceKm,
  });

  final int day;
  final List<String> placeIds;
  final double totalDurationHours;
  final double driveDurationHours;
  final double stayDurationHours;
  final double totalDistanceKm;

  Map<String, dynamic> toJson() => {
        'day': day,
        'placeIds': placeIds,
        'totalDuration': totalDurationHours,
        'driveDuration': driveDurationHours,
        'stayDuration': stayDurationHours,
        'totalDistance': totalDistanceKm,
      };
}

class ServerSnapshot {
  const ServerSnapshot({
    required this.planId,
    required this.revision,
    required this.title,
    required this.travelMode,
    required this.routeRevision,
    required this.overviewGeometry,
    required this.places,
    required this.orderPlaceIds,
    required this.dailyPlans,
    required this.routeLegs,
    required this.totalDurationHours,
    required this.totalDistanceKm,
  });

  final String planId;
  final int revision;
  final String title;
  final String travelMode;
  final String? routeRevision;
  final String? overviewGeometry;
  final List<ServerPlace> places;
  final List<String> orderPlaceIds;
  final List<ServerDayPlan> dailyPlans;
  final List<ServerRouteLeg> routeLegs;
  final double totalDurationHours;
  final double totalDistanceKm;

  Map<String, ServerPlace> get placeById => {for (final p in places) p.id: p};

  Map<String, ServerRouteLeg> get legByPairKey => {
        for (final leg in routeLegs) leg.pairKey: leg,
      };

  factory ServerSnapshot.fromPlan({
    required TravelPlan plan,
    VroomResponse? vroomResponse,
    int revision = 0,
  }) {
    final active = plan.locations.where((e) => !e.isDeleted).toList();
    final places = active
        .map(
          (e) => ServerPlace(
            id: e.id,
            name: e.name,
            latitude: e.latitude,
            longitude: e.longitude,
          ),
        )
        .toList();

    final nameBuckets = <String, List<String>>{};
    for (final place in places) {
      (nameBuckets[place.name] ??= []).add(place.id);
    }

    List<String> mapNamesToIds(List<String> names) {
      final consumed = <String, int>{};
      final ids = <String>[];
      for (final raw in names) {
        final name = raw.trim();
        if (name.isEmpty) continue;
        final bucket = nameBuckets[name];
        if (bucket == null || bucket.isEmpty) continue;
        final idx = consumed[name] ?? 0;
        if (idx < bucket.length) {
          ids.add(bucket[idx]);
          consumed[name] = idx + 1;
        } else {
          ids.add(bucket.last);
        }
      }
      return ids;
    }

    final defaultOrder = places.map((e) => e.id).toList();
    final placeIdSet = {for (final p in places) p.id};
    List<String> mergeWithDefaultOrder(List<String> preferred) {
      if (preferred.isEmpty) return defaultOrder;
      final merged = <String>[];
      final seen = <String>{};
      for (final id in preferred) {
        if (!placeIdSet.contains(id)) continue;
        if (seen.add(id)) merged.add(id);
      }
      for (final id in defaultOrder) {
        if (seen.add(id)) merged.add(id);
      }
      return merged;
    }

    final orderFromApi =
        mergeWithDefaultOrder(mapNamesToIds(vroomResponse?.order ?? const []));
    final orderFromPlan = <String>[
      ...plan.orderedPlaceIds.where(placeIdSet.contains),
      ...defaultOrder.where((id) => !plan.orderedPlaceIds.contains(id)),
    ];

    List<String> deriveOrderFromItineraries() {
      if (plan.dailyItineraries.isEmpty) return defaultOrder;
      final result = <String>[];
      final seen = <String>{};
      final sortedDays = plan.dailyItineraries.toList()
        ..sort((a, b) => a.day.compareTo(b.day));
      for (final day in sortedDays) {
        for (final locId in day.locationIds) {
          if (placeIdSet.contains(locId) && seen.add(locId)) {
            result.add(locId);
          }
        }
      }
      // 追加在日程中未出现的地点
      for (final id in defaultOrder) {
        if (seen.add(id)) result.add(id);
      }
      return result;
    }

    final order = orderFromApi.isNotEmpty
        ? orderFromApi
        : orderFromPlan.isNotEmpty
            ? orderFromPlan
            : deriveOrderFromItineraries();

    final dayPlans = <ServerDayPlan>[];
    if (vroomResponse != null && vroomResponse.dailyItineraries.isNotEmpty) {
      for (final day in vroomResponse.dailyItineraries) {
        final mappedIds = mapNamesToIds(day.places);
        if (mappedIds.isEmpty) continue;
        dayPlans.add(
          ServerDayPlan(
            day: day.day,
            placeIds: mappedIds,
            totalDurationHours: day.totalDurationHours,
            driveDurationHours: day.driveDurationHours,
            stayDurationHours: day.stayDurationHours,
            totalDistanceKm: day.totalDistanceKm,
          ),
        );
      }
    } else if (plan.dailyItineraries.isNotEmpty) {
      for (final day in plan.dailyItineraries) {
        if (day.locationIds.isEmpty) continue;
        dayPlans.add(
          ServerDayPlan(
            day: day.day,
            placeIds: List<String>.from(day.locationIds),
            totalDurationHours: day.totalDuration / 60,
            driveDurationHours: day.totalDuration / 60,
            stayDurationHours: 0,
            totalDistanceKm: 0,
          ),
        );
      }
    } else if (order.isNotEmpty) {
      dayPlans.add(
        ServerDayPlan(
          day: 1,
          placeIds: order,
          totalDurationHours: 0,
          driveDurationHours: 0,
          stayDurationHours: 0,
          totalDistanceKm: 0,
        ),
      );
    }

    final placeByName = <String, ServerPlace>{
      for (final p in places) p.name: p,
    };
    final routeLegs = <ServerRouteLeg>[];

    if (vroomResponse != null && vroomResponse.routes.isNotEmpty) {
      for (final route in vroomResponse.routes) {
        final day = route.vehicleId;
        for (final leg in route.legs) {
          final fromPlace = placeByName[leg.from];
          final toPlace = placeByName[leg.to];
          if (fromPlace == null || toPlace == null) continue;
          routeLegs.add(
            ServerRouteLeg(
              day: day,
              fromId: fromPlace.id,
              toId: toPlace.id,
              fromName: fromPlace.name,
              toName: toPlace.name,
              distanceKm: leg.distanceKm,
              durationHours: leg.durationHours,
              geometry: leg.geometry,
            ),
          );
        }
      }
    }
    if (routeLegs.isEmpty && plan.routes.isNotEmpty) {
      final placeById = {for (final p in places) p.id: p};
      for (final route in plan.routes) {
        final fromPlace = placeById[route.fromLocationId];
        final toPlace = placeById[route.toLocationId];
        if (fromPlace == null || toPlace == null) continue;
        routeLegs.add(
          ServerRouteLeg(
            day: _dayForRoute(
              route.id,
              plan.dailyItineraries,
              route.fromLocationId,
            ),
            fromId: fromPlace.id,
            toId: toPlace.id,
            fromName: fromPlace.name,
            toName: toPlace.name,
            distanceKm: route.distance,
            durationHours: route.duration / 60,
            geometry: route.geometry,
          ),
        );
      }
    }

    final totalDuration = vroomResponse?.totalDurationHours ??
        dayPlans.fold<double>(0, (sum, d) => sum + d.totalDurationHours);
    final totalDistance = vroomResponse?.totalDistanceKm ??
        dayPlans.fold<double>(0, (sum, d) => sum + d.totalDistanceKm);

    return ServerSnapshot(
      planId: plan.id,
      revision: revision,
      title: plan.title,
      travelMode: plan.travelMode,
      routeRevision: plan.routeRevision,
      overviewGeometry:
          (vroomResponse?.overviewGeometry ?? '').trim().isNotEmpty
              ? vroomResponse?.overviewGeometry
              : plan.overviewGeometry,
      places: places,
      orderPlaceIds: order,
      dailyPlans: dayPlans,
      routeLegs: routeLegs,
      totalDurationHours: totalDuration,
      totalDistanceKm: totalDistance,
    );
  }

  static int _dayForRoute(
    String routeId,
    List<DailyItinerary> dailyItineraries,
    String fromLocationId,
  ) {
    for (final day in dailyItineraries) {
      if (day.routeIds.contains(routeId) ||
          day.locationIds.contains(fromLocationId)) {
        return day.day;
      }
    }
    return 1;
  }
}

class EditableDraft {
  const EditableDraft({
    required this.placeOrder,
    required this.dayAssignments,
    this.globalNote = '',
    this.dayNotes = const {},
    this.placeNotes = const {},
    this.isDirty = false,
  });

  final List<String> placeOrder;
  final Map<int, List<String>> dayAssignments;
  final String globalNote;
  final Map<int, String> dayNotes;
  final Map<String, String> placeNotes;
  final bool isDirty;

  List<int> get sortedDays {
    final days = dayAssignments.keys.toList()..sort();
    return days;
  }

  EditableDraft copyWith({
    List<String>? placeOrder,
    Map<int, List<String>>? dayAssignments,
    String? globalNote,
    Map<int, String>? dayNotes,
    Map<String, String>? placeNotes,
    bool? isDirty,
  }) {
    return EditableDraft(
      placeOrder: placeOrder ?? this.placeOrder,
      dayAssignments: dayAssignments ?? this.dayAssignments,
      globalNote: globalNote ?? this.globalNote,
      dayNotes: dayNotes ?? this.dayNotes,
      placeNotes: placeNotes ?? this.placeNotes,
      isDirty: isDirty ?? this.isDirty,
    );
  }

  factory EditableDraft.fromSnapshot(ServerSnapshot snapshot) {
    final assignments = <int, List<String>>{};
    if (snapshot.dailyPlans.isNotEmpty) {
      for (final day in snapshot.dailyPlans) {
        assignments[day.day] = List<String>.from(day.placeIds);
      }
    } else {
      assignments[1] = List<String>.from(snapshot.orderPlaceIds);
    }

    return EditableDraft(
      placeOrder: List<String>.from(snapshot.orderPlaceIds),
      dayAssignments: assignments,
    );
  }

  Map<String, dynamic> toJson() => {
        'placeOrder': placeOrder,
        'dayAssignments': dayAssignments.map(
          (k, v) => MapEntry('$k', v),
        ),
        'globalNote': globalNote,
        'dayNotes': dayNotes.map((k, v) => MapEntry('$k', v)),
        'placeNotes': placeNotes,
        'isDirty': isDirty,
      };

  factory EditableDraft.fromJson(Map<String, dynamic> json) {
    final rawAssignments = json['dayAssignments'];
    final parsedAssignments = <int, List<String>>{};
    if (rawAssignments is Map) {
      for (final entry in rawAssignments.entries) {
        final day = int.tryParse('${entry.key}');
        if (day == null) continue;
        final list = (entry.value as List? ?? const [])
            .map((e) => '$e')
            .toList(growable: false);
        parsedAssignments[day] = list;
      }
    }

    final rawDayNotes = json['dayNotes'];
    final parsedDayNotes = <int, String>{};
    if (rawDayNotes is Map) {
      for (final entry in rawDayNotes.entries) {
        final day = int.tryParse('${entry.key}');
        if (day == null) continue;
        parsedDayNotes[day] = '${entry.value ?? ''}';
      }
    }

    return EditableDraft(
      placeOrder: (json['placeOrder'] as List? ?? const [])
          .map((e) => '$e')
          .toList(growable: false),
      dayAssignments: parsedAssignments,
      globalNote: '${json['globalNote'] ?? ''}',
      dayNotes: parsedDayNotes,
      placeNotes: (json['placeNotes'] as Map? ?? const {})
          .map((k, v) => MapEntry('$k', '${v ?? ''}')),
      isDirty: json['isDirty'] == true,
    );
  }
}

class PlanEditorMeta {
  const PlanEditorMeta({
    this.globalNote = '',
    this.dayNotes = const {},
    this.placeNotes = const {},
    this.isDirty = false,
  });

  final String globalNote;
  final Map<int, String> dayNotes;
  final Map<String, String> placeNotes;
  final bool isDirty;

  PlanEditorMeta copyWith({
    String? globalNote,
    Map<int, String>? dayNotes,
    Map<String, String>? placeNotes,
    bool? isDirty,
  }) {
    return PlanEditorMeta(
      globalNote: globalNote ?? this.globalNote,
      dayNotes: dayNotes ?? this.dayNotes,
      placeNotes: placeNotes ?? this.placeNotes,
      isDirty: isDirty ?? this.isDirty,
    );
  }

  factory PlanEditorMeta.fromDraft(
    EditableDraft draft, {
    bool? isDirty,
  }) {
    return PlanEditorMeta(
      globalNote: draft.globalNote,
      dayNotes: draft.dayNotes,
      placeNotes: draft.placeNotes,
      isDirty: isDirty ?? draft.isDirty,
    );
  }

  factory PlanEditorMeta.fromJson(Map<String, dynamic> json) {
    final rawDayNotes = json['dayNotes'];
    final parsedDayNotes = <int, String>{};
    if (rawDayNotes is Map) {
      for (final entry in rawDayNotes.entries) {
        final day = int.tryParse('${entry.key}');
        if (day == null) continue;
        final note = '${entry.value ?? ''}';
        if (note.trim().isEmpty) continue;
        parsedDayNotes[day] = note;
      }
    }

    final rawPlaceNotes = json['placeNotes'];
    final parsedPlaceNotes = <String, String>{};
    if (rawPlaceNotes is Map) {
      for (final entry in rawPlaceNotes.entries) {
        final placeId = '${entry.key}';
        final note = '${entry.value ?? ''}';
        if (placeId.trim().isEmpty || note.trim().isEmpty) continue;
        parsedPlaceNotes[placeId] = note;
      }
    }

    return PlanEditorMeta(
      globalNote: '${json['globalNote'] ?? ''}',
      dayNotes: parsedDayNotes,
      placeNotes: parsedPlaceNotes,
      isDirty: json['isDirty'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'globalNote': globalNote,
        'dayNotes': dayNotes.map((k, v) => MapEntry('$k', v)),
        'placeNotes': placeNotes,
        'isDirty': isDirty,
      };

  EditableDraft applyToDraft(EditableDraft draft) {
    return draft.copyWith(
      globalNote: globalNote,
      dayNotes: dayNotes,
      placeNotes: placeNotes,
      isDirty: isDirty,
    );
  }
}

class DraftDayStats {
  const DraftDayStats({
    required this.day,
    required this.distanceKm,
    required this.driveDurationHours,
    required this.stayDurationHours,
    required this.totalDurationHours,
    required this.hasPlaceholder,
  });

  final int day;
  final double distanceKm;
  final double driveDurationHours;
  final double stayDurationHours;
  final double totalDurationHours;
  final bool hasPlaceholder;
}

class DraftStats {
  const DraftStats({
    required this.totalDistanceKm,
    required this.totalDriveDurationHours,
    required this.totalStayDurationHours,
    required this.totalDurationHours,
    required this.dayStats,
    required this.hasPlaceholder,
  });

  final double totalDistanceKm;
  final double totalDriveDurationHours;
  final double totalStayDurationHours;
  final double totalDurationHours;
  final List<DraftDayStats> dayStats;
  final bool hasPlaceholder;

  static const empty = DraftStats(
    totalDistanceKm: 0,
    totalDriveDurationHours: 0,
    totalStayDurationHours: 0,
    totalDurationHours: 0,
    dayStats: [],
    hasPlaceholder: false,
  );
}

class PlanEditorCalculator {
  static DraftStats computeStats({
    required ServerSnapshot snapshot,
    required EditableDraft draft,
  }) {
    final placeById = snapshot.placeById;
    final legByPair = snapshot.legByPairKey;

    final dayStats = <DraftDayStats>[];
    var totalDistance = 0.0;
    var totalDrive = 0.0;
    var totalStay = 0.0;
    var hasPlaceholder = false;

    final sortedDays = draft.dayAssignments.keys.toList()..sort();
    for (final day in sortedDays) {
      final ids = draft.dayAssignments[day] ?? const [];
      if (ids.length < 2) {
        final stat = DraftDayStats(
          day: day,
          distanceKm: 0,
          driveDurationHours: 0,
          stayDurationHours: 0,
          totalDurationHours: 0,
          hasPlaceholder: false,
        );
        dayStats.add(stat);
        continue;
      }

      var dayDistance = 0.0;
      var dayDrive = 0.0;
      var dayPlaceholder = false;

      for (int i = 0; i < ids.length - 1; i++) {
        final fromId = ids[i];
        final toId = ids[i + 1];
        final direct = legByPair['$fromId->$toId'];
        final reverse = legByPair['$toId->$fromId'];
        final leg = direct ?? reverse;

        if (leg != null) {
          dayDistance += leg.distanceKm;
          dayDrive += leg.durationHours;
          continue;
        }

        final from = placeById[fromId];
        final to = placeById[toId];
        if (from == null || to == null) continue;

        dayPlaceholder = true;
        final km = _haversineKm(
          from.latitude,
          from.longitude,
          to.latitude,
          to.longitude,
        );
        dayDistance += km;
        dayDrive += km / 60; // fallback: assume avg 60km/h
      }

      // 暂未引入可编辑停留时长，用 0 占位
      const dayStay = 0.0;
      final dayTotal = dayDrive + dayStay;

      totalDistance += dayDistance;
      totalDrive += dayDrive;
      totalStay += dayStay;
      hasPlaceholder = hasPlaceholder || dayPlaceholder;

      dayStats.add(
        DraftDayStats(
          day: day,
          distanceKm: dayDistance,
          driveDurationHours: dayDrive,
          stayDurationHours: dayStay,
          totalDurationHours: dayTotal,
          hasPlaceholder: dayPlaceholder,
        ),
      );
    }

    return DraftStats(
      totalDistanceKm: totalDistance,
      totalDriveDurationHours: totalDrive,
      totalStayDurationHours: totalStay,
      totalDurationHours: totalDrive + totalStay,
      dayStats: dayStats,
      hasPlaceholder: hasPlaceholder,
    );
  }

  static double _haversineKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const r = 6371.0;
    final dLat = _rad(lat2 - lat1);
    final dLon = _rad(lon2 - lon1);
    final a = _sin2(dLat / 2) +
        math.cos(_rad(lat1)) * math.cos(_rad(lat2)) * _sin2(dLon / 2);
    return r * 2 * math.asin(math.sqrt(a));
  }

  static double _rad(double d) => d * math.pi / 180;
  static double _sin2(double r) {
    final s = math.sin(r);
    return s * s;
  }
}

class PlanEditorTransform {
  static TravelPlan toTravelPlan({
    required TravelPlan base,
    required ServerSnapshot snapshot,
    required EditableDraft draft,
  }) {
    final dayEntries = draft.dayAssignments.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final daily = dayEntries
        .map(
          (e) => DailyItinerary(
            day: e.key,
            locationIds: List<String>.from(e.value),
            routeIds: const [],
            totalDuration: 0,
          ),
        )
        .toList(growable: false);

    final baseById = {for (final loc in base.locations) loc.id: loc};
    final snapshotById = snapshot.placeById;
    final orderedLocations = <TravelLocation>[];

    for (int i = 0; i < draft.placeOrder.length; i++) {
      final placeId = draft.placeOrder[i];
      final baseLoc = baseById[placeId];
      final snap = snapshotById[placeId];

      if (baseLoc != null) {
        if (snap != null) {
          orderedLocations.add(
            baseLoc.copyWith(
              name: snap.name,
              latitude: snap.latitude,
              longitude: snap.longitude,
              isDeleted: false,
              order: i + 1,
            ),
          );
        } else {
          orderedLocations
              .add(baseLoc.copyWith(isDeleted: false, order: i + 1));
        }
        continue;
      }

      if (snap == null) continue;
      orderedLocations.add(
        TravelLocation(
          id: snap.id,
          name: snap.name,
          latitude: snap.latitude,
          longitude: snap.longitude,
          isDeleted: false,
          order: i + 1,
        ),
      );
    }

    final orderedIds = draft.placeOrder.toSet();
    final remaining = base.locations
        .where((loc) => !orderedIds.contains(loc.id))
        .map((loc) => loc.copyWith(isDeleted: true))
        .toList(growable: false);

    final locations = <TravelLocation>[
      ...orderedLocations,
      ...remaining,
    ];

    return base.copyWith(
      locations: locations,
      dailyItineraries: daily,
      orderedPlaceIds: List<String>.from(draft.placeOrder),
      routeRevision: snapshot.routeRevision,
      overviewGeometry: snapshot.overviewGeometry,
    );
  }

  static VroomResponse toPreviewVroom({
    required ServerSnapshot snapshot,
    required EditableDraft draft,
    DraftStats? stats,
  }) {
    final legsByPair = snapshot.legByPairKey;
    final routes = <VroomRoute>[];

    final days = draft.dayAssignments.keys.toList()..sort();
    for (final day in days) {
      final ids = draft.dayAssignments[day] ?? const [];
      final dayLegs = <VroomLeg>[];
      for (int i = 0; i < ids.length - 1; i++) {
        final fromId = ids[i];
        final toId = ids[i + 1];
        final leg =
            legsByPair['$fromId->$toId'] ?? legsByPair['$toId->$fromId'];
        if (leg == null) continue;
        dayLegs.add(
          VroomLeg(
            from: leg.fromName,
            to: leg.toName,
            distanceKm: leg.distanceKm,
            durationHours: leg.durationHours,
            geometry: leg.geometry,
          ),
        );
      }

      routes.add(
        VroomRoute(
          vehicleId: day,
          steps: const [],
          duration:
              (dayLegs.fold<double>(0, (s, e) => s + e.durationHours) * 3600)
                  .round(),
          distance: (dayLegs.fold<double>(0, (s, e) => s + e.distanceKm) * 1000)
              .round(),
          legs: dayLegs,
        ),
      );
    }

    return VroomResponse(
      routes: routes,
      order: draft.placeOrder
          .map((id) => snapshot.placeById[id]?.name ?? id)
          .toList(growable: false),
      overviewGeometry: snapshot.overviewGeometry,
      dailyItineraries: days
          .map(
            (day) => VroomDailyItinerary(
              day: day,
              places: (draft.dayAssignments[day] ?? const [])
                  .map((id) => snapshot.placeById[id]?.name ?? id)
                  .toList(growable: false),
              totalDurationHours: stats?.dayStats
                      .where((d) => d.day == day)
                      .firstOrNull
                      ?.totalDurationHours ??
                  0,
              driveDurationHours: stats?.dayStats
                      .where((d) => d.day == day)
                      .firstOrNull
                      ?.driveDurationHours ??
                  0,
              stayDurationHours: 0,
              totalDistanceKm: stats?.dayStats
                      .where((d) => d.day == day)
                      .firstOrNull
                      ?.distanceKm ??
                  0,
              routes: routes
                  .where((r) => r.vehicleId == day)
                  .expand((r) => r.legs)
                  .toList(growable: false),
            ),
          )
          .toList(growable: false),
      totalDurationHours: stats?.totalDurationHours,
      totalDistanceKm: stats?.totalDistanceKm,
    );
  }
}
