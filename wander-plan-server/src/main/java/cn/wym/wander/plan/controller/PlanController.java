package cn.wym.wander.plan.controller;

import cn.wym.wander.plan.dto.PlanRequest;
import cn.wym.wander.plan.dto.Result;
import cn.wym.wander.plan.service.PlanService;
import cn.wym.wander.plan.service.TravelPlanService;
import com.fasterxml.jackson.databind.ObjectMapper;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import javax.validation.Valid;

@Slf4j
@RestController
@RequestMapping("/api/plan")
@RequiredArgsConstructor
@Tag(name = "Travel Plan", description = "Travel plan generation and management APIs")
public class PlanController {
    private final PlanService planService;
    private final TravelPlanService travelPlanService;
    private final ObjectMapper objectMapper;

    @PostMapping({"/generate", "/genrate"})
    @Operation(summary = "Generate travel plan", description = "Generate optimized travel plan and split into daily itineraries")
    public Result<Object> plan(@Valid @RequestBody PlanRequest request) {
        Object response = planService.plan(request);
        if (log.isInfoEnabled()) {
            try {
                String json = objectMapper.writeValueAsString(response);
                log.info("/api/plan/generate response: {}", abbreviate(json, 5000));
            } catch (Exception e) {
                log.info("/api/plan/generate response (fallback): {}", response);
            }
        }
        return Result.success(response);
    }

    private String abbreviate(String text, int maxLen) {
        if (text == null || text.length() <= maxLen) {
            return text;
        }
        return text.substring(0, maxLen) + "...(truncated)";
    }
}
