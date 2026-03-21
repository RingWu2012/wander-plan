package cn.wym.wander.plan.dto.recompute;

import lombok.Data;

@Data
public class RecomputeOptions {
    private Boolean returnGeometry = true;
    private Integer geometryPrecision = 5;
}
