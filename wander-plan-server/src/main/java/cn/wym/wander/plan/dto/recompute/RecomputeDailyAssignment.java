package cn.wym.wander.plan.dto.recompute;

import lombok.Data;

import javax.validation.constraints.NotNull;
import java.util.List;

@Data
public class RecomputeDailyAssignment {
    @NotNull(message = "dailyAssignments.day is required")
    private Integer day;
    private List<String> placeIds;
}
