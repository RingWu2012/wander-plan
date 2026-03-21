package cn.wym.wander.plan.dto.recompute;

import lombok.Data;

import java.util.List;

@Data
public class PlanDraftState {
    private String planId;
    private int revision;
    private List<String> order;
    private List<RecomputeDailyAssignment> dailyAssignments;
    private RecomputeNotes notes;
    private String updatedAt;
}
