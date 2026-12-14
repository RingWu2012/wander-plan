package cn.wym.wander.plan.dto.classic;

import lombok.Data;

@Data
public class ClassicRouteMatrixItem {
    private String fromId;
    private String from;
    private String toId;
    private String to;
    /** Distance in kilometres. */
    private double distance;
    /** Duration in hours. */
    private double duration;
    /** Encoded polyline geometry. */
    private String geometry;
}
