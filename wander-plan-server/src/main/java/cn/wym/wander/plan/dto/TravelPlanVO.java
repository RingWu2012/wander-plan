package cn.wym.wander.plan.dto;

import com.fasterxml.jackson.annotation.JsonFormat;
import lombok.Data;

import java.time.LocalDateTime;
import java.util.List;

@Data
public class TravelPlanVO {
    private Long id;
    private String planName;
    private String originalText;
    private List<String> placesOrder;
    private Double totalDistance;
    private Double totalDuration;
    private List<RouteSegment> routes;
    
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private LocalDateTime createTime;
    
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private LocalDateTime updateTime;
}
