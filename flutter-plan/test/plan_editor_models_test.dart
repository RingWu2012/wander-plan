import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_plan/features/plan/domain/models/travel_plan.dart';
import 'package:flutter_plan/features/plan_editor/domain/models/plan_editor_models.dart';
import 'package:flutter_plan/core/services/route_planning_service.dart';

void main() {
  group('PlanEditor models', () {
    test('travel plan keeps overview geometry from json', () {
      final plan = TravelPlan.fromJson({
        'id': 'p0',
        'title': '经典路线',
        'userId': 'system',
        'locations': const [],
        'routes': const [],
        'dailyItineraries': const [],
        'overviewGeometry': 'encoded_polyline',
      });

      expect(plan.overviewGeometry, 'encoded_polyline');
      expect(plan.toJson()['overviewGeometry'], 'encoded_polyline');
    });

    test('travel plan keeps gallery images from json', () {
      final plan = TravelPlan.fromJson({
        'id': 'p_gallery',
        'title': '经典路线',
        'userId': 'system',
        'locations': [
          {
            'id': 'loc_1',
            'name': '外滩',
            'latitude': 31.2397,
            'longitude': 121.49,
            'images': [
              {
                'id': 'img_loc_1',
                'url': 'http://example.com/location.jpg',
                'title': '外滩',
              },
            ],
          },
        ],
        'routes': const [],
        'dailyItineraries': const [],
        'galleryImages': [
          {
            'id': 'img_1',
            'url': 'http://example.com/cover.jpg',
            'title': '经典封面',
          },
        ],
        'locationImages': {
          'loc_1': [
            {
              'id': 'img_loc_1',
              'url': 'http://example.com/location.jpg',
              'title': '外滩',
            },
          ],
        },
      });

      expect(plan.galleryImages, hasLength(1));
      expect(plan.locationImages['loc_1'], hasLength(1));
      expect(plan.locations.first.images, hasLength(1));
    });

    test('build snapshot and draft from plan + vroom', () {
      const plan = TravelPlan(
        id: 'p1',
        title: '测试行程',
        userId: 'u1',
        locations: [
          TravelLocation(
            id: 'a',
            name: '北京',
            latitude: 39.9,
            longitude: 116.4,
          ),
          TravelLocation(
            id: 'b',
            name: '天津',
            latitude: 39.1,
            longitude: 117.2,
          ),
          TravelLocation(
            id: 'c',
            name: '济南',
            latitude: 36.6,
            longitude: 117.0,
          ),
        ],
        routes: [],
        dailyItineraries: [
          DailyItinerary(
            day: 1,
            locationIds: ['a', 'b'],
            routeIds: [],
            totalDuration: 120,
          ),
          DailyItinerary(
            day: 2,
            locationIds: ['c'],
            routeIds: [],
            totalDuration: 60,
          ),
        ],
      );

      const vroom = VroomResponse(
        routes: [
          VroomRoute(
            vehicleId: 1,
            steps: [],
            duration: 3600,
            distance: 100000,
            legs: [
              VroomLeg(
                from: '北京',
                to: '天津',
                distanceKm: 120,
                durationHours: 1.8,
                geometry: 'abcd',
              ),
            ],
          ),
        ],
        order: ['北京', '天津', '济南'],
        dailyItineraries: [
          VroomDailyItinerary(
            day: 1,
            places: ['北京', '天津'],
            totalDurationHours: 4,
            driveDurationHours: 2,
            stayDurationHours: 2,
            totalDistanceKm: 120,
            routes: [
              VroomLeg(
                from: '北京',
                to: '天津',
                distanceKm: 120,
                durationHours: 1.8,
                geometry: 'abcd',
              ),
            ],
          ),
          VroomDailyItinerary(
            day: 2,
            places: ['济南'],
            totalDurationHours: 1,
            driveDurationHours: 0.5,
            stayDurationHours: 0.5,
            totalDistanceKm: 0,
            routes: [],
          ),
        ],
        totalDurationHours: 5,
        totalDistanceKm: 120,
      );

      final snapshot =
          ServerSnapshot.fromPlan(plan: plan, vroomResponse: vroom);
      final draft = EditableDraft.fromSnapshot(snapshot);

      expect(snapshot.orderPlaceIds, ['a', 'b', 'c']);
      expect(draft.dayAssignments[1], ['a', 'b']);
      expect(draft.dayAssignments[2], ['c']);
      expect(snapshot.routeLegs, isNotEmpty);
    });

    test('compute local stats fallback when no leg', () {
      const snapshot = ServerSnapshot(
        planId: 'p2',
        revision: 0,
        title: 't',
        travelMode: 'moderate',
        routeRevision: null,
        overviewGeometry: null,
        places: [
          ServerPlace(id: 'a', name: 'A', latitude: 39.9, longitude: 116.4),
          ServerPlace(id: 'b', name: 'B', latitude: 39.1, longitude: 117.2),
        ],
        orderPlaceIds: ['a', 'b'],
        dailyPlans: [
          ServerDayPlan(
            day: 1,
            placeIds: ['a', 'b'],
            totalDurationHours: 0,
            driveDurationHours: 0,
            stayDurationHours: 0,
            totalDistanceKm: 0,
          ),
        ],
        routeLegs: [],
        totalDurationHours: 0,
        totalDistanceKm: 0,
      );

      final stats = PlanEditorCalculator.computeStats(
        snapshot: snapshot,
        draft: EditableDraft.fromSnapshot(snapshot),
      );

      expect(stats.totalDistanceKm, greaterThan(0));
      expect(stats.hasPlaceholder, true);
    });
  });
}
