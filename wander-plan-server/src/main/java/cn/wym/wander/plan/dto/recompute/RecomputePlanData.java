package cn.wym.wander.plan.dto.recompute;

import lombok.Data;

import java.util.List;

@Data
public class RecomputePlanData {
    private String planId;
    private int revision;
    private List<String> order;
    private double totalDuration;
    private double totalDistance;
    private List<RecomputeRouteSegment> routes;
    private List<RecomputeDailyItinerary> dailyItineraries;
    private List<String> warnings;
}
