package cn.wym.wander.plan.controller;

import cn.wym.wander.plan.dto.Result;
import cn.wym.wander.plan.dto.ShortestRouteRequest;
import cn.wym.wander.plan.service.RouteService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import javax.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/route")
@RequiredArgsConstructor
@Tag(name = "Route", description = "路径规划接口")
public class RouteController {

    private final RouteService routeService;

    @PostMapping("/shortest")
    @Operation(
            summary = "最短路径查询",
            description = "根据一组地名计算最优访问顺序及路线。" +
                    "查询顺序：Redis 缓存（按地名排序后的 MD5 Key）→ vroom 优化 + OSRM 路由"
    )
    public Result<Object> shortestRoute(@Valid @RequestBody ShortestRouteRequest request) {
        return Result.success(routeService.shortestRoute(request.getPlaces()));
    }
}
