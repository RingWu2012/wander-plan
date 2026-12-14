package cn.wym.wander.plan.util;

import cn.wym.wander.plan.dto.Coordinate;

import java.util.ArrayList;
import java.util.List;

public final class PolylineUtil {
    private static final double PRECISION = 1e5;

    private PolylineUtil() {
    }

    public static String encode(List<Coordinate> points) {
        StringBuilder result = new StringBuilder();
        long lastLat = 0;
        long lastLon = 0;
        for (Coordinate point : points) {
            long lat = Math.round(point.getLat() * PRECISION);
            long lon = Math.round(point.getLon() * PRECISION);

            long dLat = lat - lastLat;
            long dLon = lon - lastLon;

            encodeValue(dLat, result);
            encodeValue(dLon, result);

            lastLat = lat;
            lastLon = lon;
        }
        return result.toString();
    }

    public static List<Coordinate> decode(String polyline) {
        List<Coordinate> points = new ArrayList<>();
        int index = 0;
        long lat = 0;
        long lon = 0;

        while (index < polyline.length()) {
            long[] resultLat = decodeValue(polyline, index);
            long dLat = resultLat[0];
            index = (int) resultLat[1];

            long[] resultLon = decodeValue(polyline, index);
            long dLon = resultLon[0];
            index = (int) resultLon[1];

            lat += dLat;
            lon += dLon;

            points.add(new Coordinate(lon / PRECISION, lat / PRECISION));
        }
        return points;
    }

    private static void encodeValue(long value, StringBuilder result) {
        value = value < 0 ? ~(value << 1) : (value << 1);
        while (value >= 0x20) {
            result.append((char) ((0x20 | (value & 0x1f)) + 63));
            value >>= 5;
        }
        result.append((char) (value + 63));
    }

    private static long[] decodeValue(String polyline, int index) {
        long result = 0;
        int shift = 0;
        int b;
        while (index < polyline.length()) {
            b = polyline.charAt(index++) - 63;
            result |= (long) (b & 0x1f) << shift;
            shift += 5;
            if (b < 0x20) {
                break;
            }
        }
        long delta = ((result & 1) != 0) ? ~(result >> 1) : (result >> 1);
        return new long[]{delta, index};
    }
}
