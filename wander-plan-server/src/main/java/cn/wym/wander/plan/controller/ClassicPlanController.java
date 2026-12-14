package cn.wym.wander.plan.controller;

import cn.wym.wander.plan.dto.Result;
import cn.wym.wander.plan.dto.classic.ClassicRouteMatrixRequest;
import cn.wym.wander.plan.dto.classic.ClassicRouteMatrixResponse;
import cn.wym.wander.plan.dto.classic.ClassicPlanPageResult;
import cn.wym.wander.plan.dto.classic.ClassicPlanVO;
import cn.wym.wander.plan.dto.classic.GenerateClassicPlanRequest;
import cn.wym.wander.plan.service.ClassicPlanGenerateService;
import cn.wym.wander.plan.service.ClassicRouteMatrixService;
import cn.wym.wander.plan.service.ClassicPlanService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import javax.validation.Valid;

@RestController
@RequestMapping("/api/classic-plans")
@RequiredArgsConstructor
@Tag(name = "Classic Plans", description = "Curated travel plan catalogue APIs")
public class ClassicPlanController {

    private final ClassicPlanService classicPlanService;
    private final ClassicPlanGenerateService classicPlanGenerateService;
    private final ClassicRouteMatrixService classicRouteMatrixService;

    /**
     * GET /api/classic-plans?page=1&pageSize=10
     */
    @GetMapping
    @Operation(summary = "List classic plans", description = "Paginated list of curated classic travel plans")
    public ClassicPlanPageResult listClassicPlans(
            @Parameter(description = "Page number (1-based)", example = "1")
            @RequestParam(defaultValue = "1") int page,
            @Parameter(description = "Number of items per page", example = "10")
            @RequestParam(defaultValue = "10") int pageSize) {

        if (page < 1) page = 1;
        if (pageSize < 1 || pageSize > 100) pageSize = 10;
        return classicPlanService.listClassicPlans(page, pageSize);
    }

    /**
     * GET /api/classic-plans/:id
     */
    @GetMapping("/{id}")
    @Operation(summary = "Get classic plan by id", description = "Returns full detail of a classic travel plan")
    public Result<ClassicPlanVO> getClassicPlan(
            @Parameter(description = "Classic plan id, e.g. cp_001")
            @PathVariable String id) {

        return Result.ok(classicPlanService.getClassicPlanById(id));
    }

    /**
     * POST /api/classic-plans/generate
     * Body: { "place": "东京", "days": 5, "travelMode": "moderate" }
     * 调用大模型生成路线规划，保存到数据库并缓存到 Redis。
     */
    @PostMapping("/generate")
    @Operation(summary = "AI-generate a classic plan",
               description = "Calls LLM to generate a full travel plan for the given place and days, saves and caches it")
    public Result<ClassicPlanVO> generateClassicPlan(
            @Valid @RequestBody GenerateClassicPlanRequest request) {

        return Result.ok(classicPlanGenerateService.generate(request));
    }

    /**
     * POST /api/classic-plans/route-matrix
     * Body: { "places": [{ "id": "loc_1", "name": "A", "latitude": 0, "longitude": 0 }, ...] }
     * 直接基于坐标生成全点对路线矩阵（含 geometry）。
     */
    @PostMapping("/route-matrix")
    @Operation(summary = "Build full pair route matrix for classic plan points",
            description = "Computes routes for every point pair using coordinates directly and returns geometry data")
    public Result<ClassicRouteMatrixResponse> routeMatrix(
            @Valid @RequestBody ClassicRouteMatrixRequest request) {
        return Result.success(classicRouteMatrixService.buildRouteMatrix(request));
    }
}
