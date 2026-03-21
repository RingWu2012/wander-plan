package cn.wym.wander.plan.entity;

import lombok.Data;

import java.time.LocalDateTime;
import java.util.List;

@Data
public class TravelPlan {
    private Long id;
    private String planName;
    private String originalText;
    private String placesOrder;
    private Double totalDistance;
    private Double totalDuration;
    private String routeData;
    private LocalDateTime createTime;
    private LocalDateTime updateTime;
}
