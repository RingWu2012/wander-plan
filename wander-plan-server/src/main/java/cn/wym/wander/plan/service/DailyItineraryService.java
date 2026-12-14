package cn.wym.wander.plan.service;

import cn.wym.wander.plan.dto.DailyItinerary;
import cn.wym.wander.plan.dto.RouteSegment;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.List;

@Service
public class DailyItineraryService {

    public List<DailyItinerary> split(List<StopSnapshot> stops,
                                      List<RouteSegment> segments,
                                      double maxDayHours,
                                      double maxDayDriveKm) {
        List<DailyItinerary> result = new ArrayList<DailyItinerary>();
        if (stops == null || stops.isEmpty()) {
            return result;
        }

        double dayBudgetSeconds = Math.max(3600D, maxDayHours * 3600D);
        double dayBudgetMeters = Math.max(1000D, maxDayDriveKm * 1000D);

        DayAccumulator day = new DayAccumulator(1);
        day.addStart(stops.get(0).getPlace(), stops.get(0).getServiceSeconds());

        for (int i = 0; i < segments.size(); i++) {
            StopSnapshot from = stops.get(i);
            StopSnapshot to = stops.get(i + 1);
            RouteSegment segment = segments.get(i);

            double driveSeconds = Math.max(0, to.getArrivalSeconds() - from.getDurationSeconds());
            double driveMeters = Math.max(0, to.getDistanceMeters() - from.getDistanceMeters());
            double nextStaySeconds = Math.max(0, to.getServiceSeconds());

            boolean exceedTime = day.totalSeconds + driveSeconds + nextStaySeconds > dayBudgetSeconds;
            boolean exceedDistance = day.totalDistanceMeters + driveMeters > dayBudgetMeters;
            if ((exceedTime || exceedDistance) && !day.routes.isEmpty()) {
                result.add(day.toDto());
                day = new DayAccumulator(result.size() + 1);
                day.addCarryPlace(from.getPlace());
            }

            day.addSegment(segment, to.getPlace(), driveSeconds, driveMeters, nextStaySeconds);
        }

        result.add(day.toDto());
        return result;
    }

    public static class StopSnapshot {
        private final String place;
        private final double arrivalSeconds;
        private final double durationSeconds;
        private final double distanceMeters;
        private final double serviceSeconds;

        public StopSnapshot(String place,
                            double arrivalSeconds,
                            double durationSeconds,
                            double distanceMeters,
                            double serviceSeconds) {
            this.place = place;
            this.arrivalSeconds = arrivalSeconds;
            this.durationSeconds = durationSeconds;
            this.distanceMeters = distanceMeters;
            this.serviceSeconds = serviceSeconds;
        }

        public String getPlace() {
            return place;
        }

        public double getArrivalSeconds() {
            return arrivalSeconds;
        }

        public double getDurationSeconds() {
            return durationSeconds;
        }

        public double getDistanceMeters() {
            return distanceMeters;
        }

        public double getServiceSeconds() {
            return serviceSeconds;
        }
    }

    private static class DayAccumulator {
        private final int day;
        private final List<String> places = new ArrayList<String>();
        private final List<RouteSegment> routes = new ArrayList<RouteSegment>();
        private double totalSeconds;
        private double driveSeconds;
        private double staySeconds;
        private double totalDistanceMeters;

        private DayAccumulator(int day) {
            this.day = day;
        }

        private void addStart(String place, double startStaySeconds) {
            places.add(place);
            staySeconds += startStaySeconds;
            totalSeconds += startStaySeconds;
        }

        private void addCarryPlace(String place) {
            if (places.isEmpty() || !places.get(places.size() - 1).equals(place)) {
                places.add(place);
            }
        }

        private void addSegment(RouteSegment segment, String toPlace,
                                double segmentDriveSeconds, double segmentDistanceMeters, double placeStaySeconds) {
            routes.add(segment);
            driveSeconds += segmentDriveSeconds;
            staySeconds += placeStaySeconds;
            totalSeconds += segmentDriveSeconds + placeStaySeconds;
            totalDistanceMeters += segmentDistanceMeters;
            if (places.isEmpty() || !places.get(places.size() - 1).equals(toPlace)) {
                places.add(toPlace);
            }
        }

        private DailyItinerary toDto() {
            DailyItinerary itinerary = new DailyItinerary();
            itinerary.setDay(day);
            itinerary.setPlaces(new ArrayList<String>(places));
            itinerary.setRoutes(new ArrayList<RouteSegment>(routes));
            itinerary.setTotalDuration(Math.round((totalSeconds / 3600D) * 100D) / 100D);
            itinerary.setDriveDuration(Math.round((driveSeconds / 3600D) * 100D) / 100D);
            itinerary.setStayDuration(Math.round((staySeconds / 3600D) * 100D) / 100D);
            itinerary.setTotalDistance(Math.round((totalDistanceMeters / 1000D) * 100D) / 100D);
            return itinerary;
        }
    }
}
