package cn.wym.wander.plan.dto;

import lombok.Data;

@Data
public class RouteSegment {
    /** Stable place id of segment start, e.g. loc_1. */
    private String fromId;
    /** Stable place id of segment end, e.g. loc_2. */
    private String toId;
    /** Stable leg id used for incremental updates, e.g. loc_1->loc_2. */
    private String legId;
    private String from;
    private String to;
    private double distance;
    private double duration;
    private String geometry;
    /** Hash of geometry polyline for change detection. */
    private String geometryHash;
}
