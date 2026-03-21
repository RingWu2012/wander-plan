package cn.wym.wander.plan.dto.recompute;

import lombok.Data;

import javax.validation.constraints.NotBlank;
import javax.validation.constraints.NotNull;

@Data
public class RecomputePlace {
    @NotBlank(message = "place.id is required")
    private String id;

    @NotBlank(message = "place.name is required")
    private String name;

    @NotNull(message = "place.latitude is required")
    private Double latitude;

    @NotNull(message = "place.longitude is required")
    private Double longitude;

    /** Hours. */
    private Double stayDuration = 1.0;
}
