package cn.wym.wander.plan.dto.recompute;

import lombok.Data;

import java.util.List;

@Data
public class RecomputeDailyItinerary {
    private int day;
    private List<String> places;
    private List<String> placeIds;
    private double totalDuration;
    private double driveDuration;
    private double stayDuration;
    private double totalDistance;
    private List<RecomputeRouteSegment> routes;
}
