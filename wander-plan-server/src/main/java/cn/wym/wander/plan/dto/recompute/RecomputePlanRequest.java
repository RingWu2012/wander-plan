package cn.wym.wander.plan.dto.recompute;

import lombok.Data;

import javax.validation.Valid;
import javax.validation.constraints.NotEmpty;
import java.util.List;

@Data
public class RecomputePlanRequest {
    private String planId;
    private Integer baseRevision;
    private String travelMode;

    @NotEmpty(message = "places cannot be empty")
    @Valid
    private List<RecomputePlace> places;

    @NotEmpty(message = "order cannot be empty")
    private List<String> order;

    @Valid
    private List<RecomputeDailyAssignment> dailyAssignments;
    private RecomputeNotes notes;
    private RecomputeOptions options;
}
