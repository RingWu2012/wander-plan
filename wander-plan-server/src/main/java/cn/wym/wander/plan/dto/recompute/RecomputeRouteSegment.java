package cn.wym.wander.plan.dto.recompute;

import lombok.Data;

@Data
public class RecomputeRouteSegment {
    private String from;
    private String to;
    private String fromId;
    private String toId;
    /** Kilometers. */
    private double distance;
    /** Hours. */
    private double duration;
    private String geometry;
}
