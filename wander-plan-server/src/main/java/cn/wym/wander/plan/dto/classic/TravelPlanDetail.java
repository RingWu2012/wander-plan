package cn.wym.wander.plan.dto.classic;

import lombok.Data;

import java.util.List;
import java.util.Map;

@Data
public class TravelPlanDetail {
    private String id;
    private String title;
    private String userId;
    private String routeType;
    /** e.g. "relaxed" / "moderate" / "intensive" */
    private String travelMode;
    /** Route revision fingerprint for client-side incremental rendering. */
    private String routeRevision;
    /** Encoded polyline for the full ordered route overview. */
    private String overviewGeometry;
    /** Stable ids aligned with the location order. */
    private List<String> orderedPlaceIds;
    /** User-facing route line generated from the ordered locations. */
    private String routeDescription;
    private String coverImage;
    /** ISO-8601 string, e.g. "2025-12-01T08:00:00.000Z" */
    private String createdAt;
    private String updatedAt;
    private List<LocationVO> locations;
    private List<RouteVO> routes;
    private List<DailyItineraryVO> dailyItineraries;
    private List<PlanImageVO> galleryImages;
    private Map<String, List<PlanImageVO>> locationImages;
}
