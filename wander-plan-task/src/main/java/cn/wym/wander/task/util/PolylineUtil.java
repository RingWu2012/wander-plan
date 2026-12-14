package cn.wym.wander.task.util;

import java.util.List;

public final class PolylineUtil {

    private static final double PRECISION = 1e5;

    private PolylineUtil() {
    }

    public static String encode(List<Point> points) {
        StringBuilder result = new StringBuilder();
        long lastLat = 0;
        long lastLon = 0;
        for (Point point : points) {
            long lat = Math.round(point.getLatitude() * PRECISION);
            long lon = Math.round(point.getLongitude() * PRECISION);

            long dLat = lat - lastLat;
            long dLon = lon - lastLon;

            encodeValue(dLat, result);
            encodeValue(dLon, result);

            lastLat = lat;
            lastLon = lon;
        }
        return result.toString();
    }

    private static void encodeValue(long value, StringBuilder result) {
        value = value < 0 ? ~(value << 1) : (value << 1);
        while (value >= 0x20) {
            result.append((char) ((0x20 | (value & 0x1f)) + 63));
            value >>= 5;
        }
        result.append((char) (value + 63));
    }

    public static final class Point {
        private final double latitude;
        private final double longitude;

        public Point(double latitude, double longitude) {
            this.latitude = latitude;
            this.longitude = longitude;
        }

        public double getLatitude() {
            return latitude;
        }

        public double getLongitude() {
            return longitude;
        }
    }
}
