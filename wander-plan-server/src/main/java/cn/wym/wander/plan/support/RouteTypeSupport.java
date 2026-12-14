package cn.wym.wander.plan.support;

import cn.wym.wander.plan.dto.PlanRequest;
import cn.wym.wander.plan.dto.classic.RouteVO;
import cn.wym.wander.plan.dto.classic.TravelPlanDetail;
import org.springframework.util.StringUtils;

import java.util.List;

public final class RouteTypeSupport {

    public static final String LOOP = "loop";
    public static final String POINT_TO_POINT = "point_to_point";

    private RouteTypeSupport() {}

    public static String normalize(String routeType) {
        String value = routeType == null ? "" : routeType.trim().toLowerCase();
        return LOOP.equals(value) ? LOOP : POINT_TO_POINT;
    }

    public static boolean isLoop(String routeType) {
        return LOOP.equals(normalize(routeType));
    }

    public static String resolveRequestRouteType(PlanRequest request) {
        if (request == null) {
            return POINT_TO_POINT;
        }
        return normalize(request.getRouteType());
    }

    public static String inferClassic(TravelPlanDetail plan) {
        if (plan == null) {
            return POINT_TO_POINT;
        }

        if (StringUtils.hasText(plan.getRouteType())) {
            return normalize(plan.getRouteType());
        }

        List<String> orderedPlaceIds = plan.getOrderedPlaceIds();
        if (orderedPlaceIds != null && orderedPlaceIds.size() >= 2) {
            String first = orderedPlaceIds.get(0);
            String last = orderedPlaceIds.get(orderedPlaceIds.size() - 1);
            if (StringUtils.hasText(first) && first.equals(last)) {
                return LOOP;
            }
        }

        List<RouteVO> routes = plan.getRoutes();
        if (routes != null && !routes.isEmpty()) {
            RouteVO firstRoute = routes.get(0);
            RouteVO lastRoute = routes.get(routes.size() - 1);
            if (firstRoute != null
                    && lastRoute != null
                    && StringUtils.hasText(firstRoute.getFromLocationId())
                    && firstRoute.getFromLocationId().equals(lastRoute.getToLocationId())) {
                return LOOP;
            }
        }

        return POINT_TO_POINT;
    }
}
