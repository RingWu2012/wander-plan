package cn.wym.wander.plan.controller;

import cn.wym.wander.plan.dto.Result;
import cn.wym.wander.plan.dto.recompute.PlanDraftDetailResponse;
import cn.wym.wander.plan.dto.recompute.PlanDraftPatchRequest;
import cn.wym.wander.plan.dto.recompute.PlanDraftPatchResponse;
import cn.wym.wander.plan.dto.recompute.RecomputePlanData;
import cn.wym.wander.plan.dto.recompute.RecomputePlanRequest;
import cn.wym.wander.plan.service.PlanEditService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import javax.validation.Valid;

@RestController
@RequiredArgsConstructor
@Tag(name = "Plan Edit", description = "Plan recompute and draft APIs")
public class PlanEditController {

    private final PlanEditService planEditService;

    @PostMapping("/api/plan/recompute")
    @Operation(summary = "Recompute route", description = "Recompute route and daily itinerary after manual edits")
    public Result<RecomputePlanData> recompute(@Valid @RequestBody RecomputePlanRequest request) {
        return Result.success(planEditService.recompute(request));
    }

    @PatchMapping("/api/plans/{planId}/draft")
    @Operation(summary = "Save draft", description = "Save draft order/daily assignments/notes without recomputing")
    public Result<PlanDraftPatchResponse> patchDraft(@PathVariable("planId") String planId,
                                                     @Valid @RequestBody PlanDraftPatchRequest request) {
        return Result.success(planEditService.patchDraft(planId, request));
    }

    @GetMapping("/api/plans/{planId}/draft")
    @Operation(summary = "Get draft", description = "Get latest draft by planId")
    public Result<PlanDraftDetailResponse> getDraft(@PathVariable("planId") String planId) {
        return Result.success(planEditService.getDraft(planId));
    }
}
