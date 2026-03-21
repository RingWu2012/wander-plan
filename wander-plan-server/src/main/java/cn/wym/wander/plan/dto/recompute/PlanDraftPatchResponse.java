package cn.wym.wander.plan.dto.recompute;

import lombok.Data;

@Data
public class PlanDraftPatchResponse {
    private String planId;
    private int revision;
    private String updatedAt;
}
