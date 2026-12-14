package cn.wym.wander.plan.util;

import cn.wym.wander.plan.dto.Coordinate;

public final class CoordTransformUtil {
    private static final double PI = Math.PI;
    private static final double A = 6378245.0;
    private static final double EE = 0.00669342162296594323;

    private CoordTransformUtil() {
    }

    public static Coordinate gcj02ToWgs84(Coordinate gcj) {
        if (!isInChina(gcj.getLat(), gcj.getLon())) {
            return gcj;
        }
        double dLat = transformLat(gcj.getLon() - 105.0, gcj.getLat() - 35.0);
        double dLon = transformLon(gcj.getLon() - 105.0, gcj.getLat() - 35.0);
        double radLat = gcj.getLat() / 180.0 * PI;
        double magic = Math.sin(radLat);
        magic = 1 - EE * magic * magic;
        double sqrtMagic = Math.sqrt(magic);
        dLat = (dLat * 180.0) / ((A * (1 - EE)) / (magic * sqrtMagic) * PI);
        dLon = (dLon * 180.0) / (A / sqrtMagic * Math.cos(radLat) * PI);
        double mgLat = gcj.getLat() + dLat;
        double mgLon = gcj.getLon() + dLon;
        return new Coordinate(gcj.getLon() * 2 - mgLon, gcj.getLat() * 2 - mgLat);
    }

    public static Coordinate bd09ToWgs84(Coordinate bd) {
        Coordinate gcj = bd09ToGcj02(bd);
        return gcj02ToWgs84(gcj);
    }

    public static Coordinate bd09ToGcj02(Coordinate bd) {
        double x = bd.getLon() - 0.0065;
        double y = bd.getLat() - 0.006;
        double z = Math.sqrt(x * x + y * y) - 0.00002 * Math.sin(y * PI);
        double theta = Math.atan2(y, x) - 0.000003 * Math.cos(x * PI);
        double ggLon = z * Math.cos(theta);
        double ggLat = z * Math.sin(theta);
        return new Coordinate(ggLon, ggLat);
    }

    public static boolean isInChina(double lat, double lon) {
        return lon >= 73.66 && lon <= 135.05 && lat >= 3.86 && lat <= 53.55;
    }

    private static double transformLat(double x, double y) {
        double ret = -100.0 + 2.0 * x + 3.0 * y + 0.2 * y * y + 0.1 * x * y + 0.2 * Math.sqrt(Math.abs(x));
        ret += (20.0 * Math.sin(6.0 * x * PI) + 20.0 * Math.sin(2.0 * x * PI)) * 2.0 / 3.0;
        ret += (20.0 * Math.sin(y * PI) + 40.0 * Math.sin(y / 3.0 * PI)) * 2.0 / 3.0;
        ret += (160.0 * Math.sin(y / 12.0 * PI) + 320 * Math.sin(y * PI / 30.0)) * 2.0 / 3.0;
        return ret;
    }

    private static double transformLon(double x, double y) {
        double ret = 300.0 + x + 2.0 * y + 0.1 * x * x + 0.1 * x * y + 0.1 * Math.sqrt(Math.abs(x));
        ret += (20.0 * Math.sin(6.0 * x * PI) + 20.0 * Math.sin(2.0 * x * PI)) * 2.0 / 3.0;
        ret += (20.0 * Math.sin(x * PI) + 40.0 * Math.sin(x / 3.0 * PI)) * 2.0 / 3.0;
        ret += (150.0 * Math.sin(x / 12.0 * PI) + 300.0 * Math.sin(x / 30.0 * PI)) * 2.0 / 3.0;
        return ret;
    }
}
