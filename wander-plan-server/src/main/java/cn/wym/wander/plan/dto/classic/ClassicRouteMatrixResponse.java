package cn.wym.wander.plan.dto.classic;

import lombok.Data;

import java.util.ArrayList;
import java.util.List;

@Data
public class ClassicRouteMatrixResponse {
    private int pointCount;
    private int routeCount;
    private List<ClassicRouteMatrixItem> routes = new ArrayList<>();
}
