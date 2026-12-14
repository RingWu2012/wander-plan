package cn.wym.wander.plan.controller;

import cn.wym.wander.plan.dto.Result;
import cn.wym.wander.plan.dto.classic.ClassicPlanAliasPageResult;
import cn.wym.wander.plan.dto.classic.ClassicPlanAliasRequest;
import cn.wym.wander.plan.dto.classic.ClassicPlanAliasVO;
import cn.wym.wander.plan.service.ClassicPlanAliasService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import javax.validation.Valid;

@RestController
@RequestMapping("/api/classic-plan-aliases")
@RequiredArgsConstructor
@Tag(name = "Classic Plan Aliases", description = "Manage keyword aliases for classic plan fallback retrieval")
public class ClassicPlanAliasController {

    private final ClassicPlanAliasService classicPlanAliasService;

    @GetMapping
    @Operation(summary = "List classic plan aliases", description = "Paginated alias list for运营配置")
    public Result<ClassicPlanAliasPageResult> listAliases(
            @Parameter(description = "Page number", example = "1")
            @RequestParam(defaultValue = "1") int page,
            @Parameter(description = "Page size", example = "20")
            @RequestParam(defaultValue = "20") int pageSize,
            @Parameter(description = "Search keyword")
            @RequestParam(required = false) String keyword) {
        return Result.ok(classicPlanAliasService.listAliases(page, pageSize, keyword));
    }

    @PostMapping
    @Operation(summary = "Create classic plan alias")
    public Result<ClassicPlanAliasVO> createAlias(@Valid @RequestBody ClassicPlanAliasRequest request) {
        return Result.ok(classicPlanAliasService.createAlias(request));
    }

    @PutMapping("/{id}")
    @Operation(summary = "Update classic plan alias")
    public Result<ClassicPlanAliasVO> updateAlias(@PathVariable Long id,
                                                  @Valid @RequestBody ClassicPlanAliasRequest request) {
        return Result.ok(classicPlanAliasService.updateAlias(id, request));
    }

    @DeleteMapping("/{id}")
    @Operation(summary = "Delete classic plan alias")
    public Result<Void> deleteAlias(@PathVariable Long id) {
        classicPlanAliasService.deleteAlias(id);
        return Result.ok(null);
    }
}
