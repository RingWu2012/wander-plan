package cn.wym.wander.plan.dto;

import lombok.Data;

import java.util.List;

@Data
public class PlanResponse {
    private String routeType;
    /** Route revision fingerprint for client-side incremental rendering. */
    private String routeRevision;
    /** Encoded polyline for the full ordered route overview. */
    private String overviewGeometry;
    private List<String> order;
    /** Stable ids aligned with {@link #order}. */
    private List<String> orderedPlaceIds;
    private double totalDuration;
    private double totalDistance;
    /** Legacy field kept for backward compatibility. */
    private List<RouteSegment> routes;
    /** Preferred field for incremental route rendering. */
    private List<RouteSegment> legs;
    private List<DailyItinerary> dailyItineraries;
}
