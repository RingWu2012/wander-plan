package cn.wym.wander.plan.util;

import cn.wym.wander.plan.dto.Coordinate;
import org.locationtech.jts.geom.Geometry;
import org.locationtech.jts.geom.GeometryFactory;
import org.locationtech.jts.geom.LineString;
import org.locationtech.jts.simplify.DouglasPeuckerSimplifier;

import java.util.ArrayList;
import java.util.List;

public final class PathSimplifyUtil {
    private static final GeometryFactory GEOMETRY_FACTORY = new GeometryFactory();

    private PathSimplifyUtil() {
    }

    public static List<Coordinate> simplify(List<Coordinate> points, double tolerance) {
        if (points == null || points.size() < 2) {
            return points;
        }
        org.locationtech.jts.geom.Coordinate[] coords = new org.locationtech.jts.geom.Coordinate[points.size()];
        for (int i = 0; i < points.size(); i++) {
            Coordinate p = points.get(i);
            coords[i] = new org.locationtech.jts.geom.Coordinate(p.getLon(), p.getLat());
        }
        LineString lineString = GEOMETRY_FACTORY.createLineString(coords);
        Geometry simplified = DouglasPeuckerSimplifier.simplify(lineString, tolerance);
        org.locationtech.jts.geom.Coordinate[] simplifiedCoords = simplified.getCoordinates();
        List<Coordinate> result = new ArrayList<>(simplifiedCoords.length);
        for (org.locationtech.jts.geom.Coordinate c : simplifiedCoords) {
            result.add(new Coordinate(c.x, c.y));
        }
        return result;
    }
}
