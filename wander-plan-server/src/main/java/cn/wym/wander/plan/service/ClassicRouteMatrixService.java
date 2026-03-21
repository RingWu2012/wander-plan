package cn.wym.wander.plan.service;

import cn.wym.wander.plan.config.PlanProperties;
import cn.wym.wander.plan.dto.Coordinate;
import cn.wym.wander.plan.dto.classic.ClassicRouteMatrixItem;
import cn.wym.wander.plan.dto.classic.ClassicRouteMatrixRequest;
import cn.wym.wander.plan.dto.classic.ClassicRouteMatrixResponse;
import cn.wym.wander.plan.exception.BusinessException;
import cn.wym.wander.plan.util.PolylineUtil;
import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;
import org.springframework.web.client.RestTemplate;

import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@Slf4j
@Service
public class ClassicRouteMatrixService {

    private static final String PAIR_CACHE_PREFIX = "route_pair:v1:";
    private static final String LEGACY_GEOMETRY_CACHE_PREFIX = "route_geometry:v1:";

    private final RedisTemplate<String, Object> redisTemplate;
    private final ObjectMapper objectMapper;
    private final PlanProperties properties;
    private final RestTemplate valhallaTemplate;

    @Autowired
    public ClassicRouteMatrixService(RedisTemplate<String, Object> redisTemplate,
                                     ObjectMapper objectMapper,
                                     PlanProperties properties,
                                     @Qualifier("valhallaTemplate") RestTemplate valhallaTemplate) {
        this.redisTemplate = redisTemplate;
        this.objectMapper = objectMapper;
        this.properties = properties;
        this.valhallaTemplate = valhallaTemplate;
    }

    public ClassicRouteMatrixResponse buildRouteMatrix(ClassicRouteMatrixRequest request) {
        List<PointRef> points = normalizePoints(request);
        if (points.size() < 2) {
            throw new BusinessException(400, "At least two valid places are required");
        }

        Map<String, PairRoute> runCache = new LinkedHashMap<String, PairRoute>();
        List<ClassicRouteMatrixItem> routes = new ArrayList<ClassicRouteMatrixItem>();

        for (PointRef from : points) {
            for (PointRef to : points) {
                if (from.id.equals(to.id)) {
                    continue;
                }
                PairRoute pair = resolvePairRoute(from, to, runCache);

                ClassicRouteMatrixItem item = new ClassicRouteMatrixItem();
                item.setFromId(from.id);
                item.setFrom(from.name);
                item.setToId(to.id);
                item.setTo(to.name);
                item.setDistance(round2(pair.distanceKm));
                item.setDuration(round2(pair.durationHours));
                item.setGeometry(pair.geometry);
                routes.add(item);
            }
        }

        ClassicRouteMatrixResponse response = new ClassicRouteMatrixResponse();
        response.setPointCount(points.size());
        response.setRouteCount(routes.size());
        response.setRoutes(routes);
        return response;
    }

    private List<PointRef> normalizePoints(ClassicRouteMatrixRequest request) {
        if (request == null || request.getPlaces() == null) {
            return new ArrayList<PointRef>();
        }

        Map<String, PointRef> dedup = new LinkedHashMap<String, PointRef>();
        for (ClassicRouteMatrixRequest.Point place : request.getPlaces()) {
            if (place == null || !StringUtils.hasText(place.getId())) {
                continue;
            }
            if (place.getLatitude() == null || place.getLongitude() == null) {
                continue;
            }
            if (Math.abs(place.getLatitude()) > 90 || Math.abs(place.getLongitude()) > 180) {
                continue;
            }
            if (dedup.containsKey(place.getId())) {
                continue;
            }

            PointRef ref = new PointRef();
            ref.id = place.getId().trim();
            ref.name = StringUtils.hasText(place.getName()) ? place.getName().trim() : ref.id;
            ref.coordinate = new Coordinate(place.getLongitude(), place.getLatitude());
            dedup.put(ref.id, ref);
        }
        return new ArrayList<PointRef>(dedup.values());
    }

    private PairRoute resolvePairRoute(PointRef from, PointRef to, Map<String, PairRoute> runCache) {
        String segmentKey = buildSegmentKey(from.coordinate, to.coordinate);
        if (runCache.containsKey(segmentKey)) {
            return runCache.get(segmentKey);
        }

        Duration ttl = resolveGeometryTtl();
        String detailKey = PAIR_CACHE_PREFIX + segmentKey;
        String legacyGeometryKey = LEGACY_GEOMETRY_CACHE_PREFIX + segmentKey;

        PairRoute cached = parsePairRoute(redisTemplate.opsForValue().get(detailKey));
        if (cached != null && StringUtils.hasText(cached.geometry)) {
            runCache.put(segmentKey, cached);
            redisTemplate.expire(detailKey, ttl);
            redisTemplate.opsForValue().set(legacyGeometryKey, cached.geometry, ttl);
            return cached;
        }

        PairRoute fetched = fetchPairRouteByValhalla(from.coordinate, to.coordinate);
        if (!StringUtils.hasText(fetched.geometry)) {
            fetched.geometry = encodeStraightLine(from.coordinate, to.coordinate);
        }
        if (fetched.distanceKm <= 0D) {
            fetched.distanceKm = haversineKm(from.coordinate, to.coordinate);
        }
        if (fetched.durationHours <= 0D) {
            fetched.durationHours = fetched.distanceKm / 60D;
        }

        Map<String, Object> cacheValue = new LinkedHashMap<String, Object>();
        cacheValue.put("distance", fetched.distanceKm);
        cacheValue.put("duration", fetched.durationHours);
        cacheValue.put("geometry", fetched.geometry);
        cacheValue.put("updatedAt", Instant.now().toString());

        redisTemplate.opsForValue().set(detailKey, cacheValue, ttl);
        redisTemplate.opsForValue().set(legacyGeometryKey, fetched.geometry, ttl);
        runCache.put(segmentKey, fetched);
        return fetched;
    }

    @SuppressWarnings("unchecked")
    private PairRoute fetchPairRouteByValhalla(Coordinate from, Coordinate to) {
        Map<String, Object> body = new LinkedHashMap<String, Object>();
        List<Map<String, Double>> locations = new ArrayList<Map<String, Double>>();
        Map<String, Double> start = new LinkedHashMap<String, Double>();
        start.put("lon", from.getLon());
        start.put("lat", from.getLat());
        locations.add(start);

        Map<String, Double> end = new LinkedHashMap<String, Double>();
        end.put("lon", to.getLon());
        end.put("lat", to.getLat());
        locations.add(end);

        body.put("locations", locations);
        body.put("costing", properties.getValhalla().getCosting());
        body.put("shape_format", "polyline5");

        HttpHeaders headers = new HttpHeaders();
        headers.setContentType(MediaType.APPLICATION_JSON);
        HttpEntity<Map<String, Object>> request = new HttpEntity<Map<String, Object>>(body, headers);

        PairRoute pair = new PairRoute();
        try {
            Map<String, Object> response = valhallaTemplate.postForObject("/route", request, Map.class);
            if (response == null) {
                return pair;
            }

            Object tripRaw = response.get("trip");
            if (tripRaw instanceof Map) {
                Map<String, Object> trip = (Map<String, Object>) tripRaw;
                Object legsRaw = trip.get("legs");
                if (legsRaw instanceof List && !((List<?>) legsRaw).isEmpty() && ((List<?>) legsRaw).get(0) instanceof Map) {
                    Map<String, Object> leg0 = (Map<String, Object>) ((List<?>) legsRaw).get(0);
                    String legShape = toText(leg0.get("shape"));
                    if (StringUtils.hasText(legShape)) {
                        pair.geometry = legShape;
                    }

                    Object summaryRaw = leg0.get("summary");
                    if (summaryRaw instanceof Map) {
                        Map<String, Object> summary = (Map<String, Object>) summaryRaw;
                        pair.distanceKm = toDouble(summary.get("length"));
                        pair.durationHours = toDouble(summary.get("time")) / 3600D;
                    }
                }

                if (!StringUtils.hasText(pair.geometry)) {
                    String tripShape = toText(trip.get("shape"));
                    if (StringUtils.hasText(tripShape)) {
                        pair.geometry = tripShape;
                    }
                }

                Object tripSummaryRaw = trip.get("summary");
                if ((pair.distanceKm <= 0 || pair.durationHours <= 0) && tripSummaryRaw instanceof Map) {
                    Map<String, Object> summary = (Map<String, Object>) tripSummaryRaw;
                    if (pair.distanceKm <= 0) {
                        pair.distanceKm = toDouble(summary.get("length"));
                    }
                    if (pair.durationHours <= 0) {
                        pair.durationHours = toDouble(summary.get("time")) / 3600D;
                    }
                }
            }

            if (!StringUtils.hasText(pair.geometry) || pair.distanceKm <= 0 || pair.durationHours <= 0) {
                Object routesRaw = response.get("routes");
                if (routesRaw instanceof List && !((List<?>) routesRaw).isEmpty() && ((List<?>) routesRaw).get(0) instanceof Map) {
                    Map<String, Object> route0 = (Map<String, Object>) ((List<?>) routesRaw).get(0);
                    if (!StringUtils.hasText(pair.geometry)) {
                        String geometry = toText(route0.get("geometry"));
                        if (StringUtils.hasText(geometry)) {
                            pair.geometry = geometry;
                        }
                    }

                    if (pair.distanceKm <= 0) {
                        double d = toDouble(route0.get("distance"));
                        pair.distanceKm = d > 1000D ? d / 1000D : d;
                    }
                    if (pair.durationHours <= 0) {
                        double t = toDouble(route0.get("duration"));
                        pair.durationHours = t > 24D ? t / 3600D : t;
                    }
                }
            }
        } catch (Exception e) {
            log.warn("Valhalla /route failed for pair {} -> {}: {}",
                    from, to, e.getMessage());
        }
        return pair;
    }

    private PairRoute parsePairRoute(Object value) {
        if (value == null) {
            return null;
        }

        Map<String, Object> map = null;
        if (value instanceof Map) {
            map = (Map<String, Object>) value;
        } else if (value instanceof String) {
            try {
                map = objectMapper.readValue((String) value, Map.class);
            } catch (Exception ignored) {
                return null;
            }
        }

        if (map == null) {
            return null;
        }

        PairRoute pair = new PairRoute();
        pair.distanceKm = toDouble(map.get("distance"));
        pair.durationHours = toDouble(map.get("duration"));
        pair.geometry = toText(map.get("geometry"));
        if (!StringUtils.hasText(pair.geometry)) {
            return null;
        }
        return pair;
    }

    private String encodeStraightLine(Coordinate from, Coordinate to) {
        List<Coordinate> line = new ArrayList<Coordinate>();
        line.add(from);
        line.add(to);
        return PolylineUtil.encode(line);
    }

    private String buildSegmentKey(Coordinate from, Coordinate to) {
        return properties.getValhalla().getCosting()
                + ":"
                + round6(from.getLon()) + "," + round6(from.getLat())
                + "->"
                + round6(to.getLon()) + "," + round6(to.getLat());
    }

    private Duration resolveGeometryTtl() {
        int ttl = properties.getCache().getGeometryTtlSeconds();
        if (ttl > 0) {
            return Duration.ofSeconds(ttl);
        }
        return Duration.ofSeconds(Math.max(300, properties.getCache().getTtlSeconds()));
    }

    private double round6(double value) {
        return Math.round(value * 1_000_000D) / 1_000_000D;
    }

    private double round2(double value) {
        return Math.round(value * 100D) / 100D;
    }

    private double toDouble(Object value) {
        if (value == null) {
            return 0D;
        }
        if (value instanceof Number) {
            return ((Number) value).doubleValue();
        }
        try {
            return Double.parseDouble(String.valueOf(value));
        } catch (NumberFormatException ignored) {
            return 0D;
        }
    }

    private String toText(Object value) {
        return value == null ? null : String.valueOf(value);
    }

    private double haversineKm(Coordinate a, Coordinate b) {
        double lat1 = Math.toRadians(a.getLat());
        double lon1 = Math.toRadians(a.getLon());
        double lat2 = Math.toRadians(b.getLat());
        double lon2 = Math.toRadians(b.getLon());

        double dLat = lat2 - lat1;
        double dLon = lon2 - lon1;
        double x = Math.pow(Math.sin(dLat / 2), 2)
                + Math.cos(lat1) * Math.cos(lat2) * Math.pow(Math.sin(dLon / 2), 2);
        double c = 2 * Math.atan2(Math.sqrt(x), Math.sqrt(1 - x));
        return 6371D * c;
    }

    private static class PointRef {
        private String id;
        private String name;
        private Coordinate coordinate;
    }

    private static class PairRoute {
        private double distanceKm;
        private double durationHours;
        private String geometry;
    }
}
