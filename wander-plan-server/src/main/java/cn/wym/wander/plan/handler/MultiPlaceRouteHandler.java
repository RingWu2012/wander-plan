package cn.wym.wander.plan.handler;

import cn.wym.wander.plan.service.RouteService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/**
 * 节点 4：多地名时调用 RouteService 规划最短路径并返回结果。
 * RouteService 内部已处理 Redis 缓存（按地名排序后 MD5 Key）。
 */
@Component
@RequiredArgsConstructor
public class MultiPlaceRouteHandler extends AbstractPlanHandler {

    private final RouteService routeService;

    @Override
    public void handle(PlanContext context) {
        Object response = routeService.shortestRoute(context.getPlaces());
        context.setResponse(response);
        context.setTerminated(true);
    }
}
