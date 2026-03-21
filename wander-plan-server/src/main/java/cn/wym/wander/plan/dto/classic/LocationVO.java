package cn.wym.wander.plan.dto.classic;

import com.fasterxml.jackson.annotation.JsonProperty;
import lombok.Data;

import java.util.List;

@Data
public class LocationVO {
    private String id;
    private String name;
    private double latitude;
    private double longitude;
    @JsonProperty("isDeleted")
    private boolean deleted;
    private Integer order;
    private List<PlanImageVO> images;
}
