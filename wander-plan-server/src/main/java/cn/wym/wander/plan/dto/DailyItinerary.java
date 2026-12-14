package cn.wym.wander.plan.dto;

import lombok.Data;

import java.util.List;

@Data
public class DailyItinerary {
    private int day;
    private List<String> places;
    private double totalDuration;
    private double driveDuration;
    private double stayDuration;
    private double totalDistance;
    private List<RouteSegment> routes;
}
