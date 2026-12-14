package cn.wym.wander.plan.dto;

import java.util.List;
import lombok.Data;

@Data
public class PlanRequest {
    private String text;

    // Optional: override accept-language for Nominatim
    private String language;

    // Optional: full place payload from frontend; when provided backend should
    // prefer it over NLP extraction from text.
    private List<PlaceInput> places;

    // Optional: expected travel days (reserved for downstream planners).
    private Integer days;

    // Optional: route mode from frontend, e.g. "loop" / "point_to_point".
    private String routeType;

    @Data
    public static class PlaceInput {
        private String id;
        private String name;
        private Double latitude;
        private Double longitude;
        // alias fields for compatibility
        private Double lat;
        private Double lon;
    }
}
