package cn.wym.wander.plan.dto.classic;

import lombok.Data;

import java.util.List;

@Data
public class RouteVO {
    private String id;
    private String fromLocationId;
    private String toLocationId;
    /** Distance in kilometres. */
    private double distance;
    /** Duration in minutes. */
    private int duration;
    /** Encoded polyline geometry from route planning service. */
    private String geometry;
    private List<PointVO> points;
}
