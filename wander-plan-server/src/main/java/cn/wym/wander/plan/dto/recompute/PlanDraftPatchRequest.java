package cn.wym.wander.plan.dto.recompute;

import lombok.Data;

import javax.validation.Valid;
import javax.validation.constraints.NotEmpty;
import java.util.List;

@Data
public class PlanDraftPatchRequest {
    private Integer baseRevision;

    @NotEmpty(message = "order cannot be empty")
    private List<String> order;

    @Valid
    private List<RecomputeDailyAssignment> dailyAssignments;
    private RecomputeNotes notes;
}
