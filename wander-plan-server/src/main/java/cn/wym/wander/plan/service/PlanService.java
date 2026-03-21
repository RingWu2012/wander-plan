package cn.wym.wander.plan.service;

import cn.wym.wander.plan.config.PlanProperties;
import cn.wym.wander.plan.dto.Coordinate;
import cn.wym.wander.plan.dto.DailyItinerary;
import cn.wym.wander.plan.dto.PlanRequest;
import cn.wym.wander.plan.dto.PlanResponse;
import cn.wym.wander.plan.dto.RouteSegment;
import cn.wym.wander.plan.exception.BusinessException;
import cn.wym.wander.plan.handler.PlanContext;
import cn.wym.wander.plan.handler.PlanHandler;
import cn.wym.wander.plan.util.PolylineUtil;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestTemplate;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.time.Duration;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@Slf4j
@Service
public class PlanService {
    private static final String GEOMETRY_CACHE_PREFIX = "route_geometry:v1:";

    private final PlanProperties properties;
    private final ObjectMapper objectMapper;
    private final RestTemplate vroomTemplate;
    private final RestTemplate valhallaTemplate;
    private final RedisTemplate<String, Object> redisTemplate;
    private final PlanHandler planChain;

    @Autowired
    public PlanService(PlanProperties properties,
                       ObjectMapper objectMapper,
                       @Qualifier("vroomTemplate") RestTemplate vroomTemplate,
                       @Qualifier("valhallaTemplate") RestTemplate valhallaTemplate,
                       RedisTemplate<String, Object> redisTemplate,
                       @Qualifier("planChain") PlanHandler planChain) {
        this.properties = properties;
        this.objectMapper = objectMapper;
        this.vroomTemplate = vroomTemplate;
        this.valhallaTemplate = valhallaTemplate;
        this.redisTemplate = redisTemplate;
        this.planChain = planChain;
    }

    /**
     * 以责任链方式处理文本路线规划请求：
     * 1. 文本长度校验（≤5000字）
     * 2. HanLP 地名提取（无地名则返回错误）
     * 3. 单地名：查 Redis 缓存，命中则返回
     * 4. 多地名：调用 vroom + OSRM 规划并返回
     */
    public Object plan(PlanRequest request) {
        PlanContext context = new PlanContext(request);
        planChain.handle(context);
        if (context.getResponse() == null) {
            throw new BusinessException(500, "Route planning failed: no response generated");
        }
        return context.getResponse();
    }

    /**
     * 根据已解析的地名和坐标列表，通过单次 vroom 请求计算最优访问顺序及路线。
     * names[0] / coordinates[0] 作为车辆出发/返回点（depot），其余地点作为 jobs。
     * 返回结构化响应，并按“地点停留时长 + 行驶时长/距离”拆分为每日行程。
     */
    public PlanResponse routePoints(List<String> names, List<Coordinate> coordinates) {
        if (names.size() != coordinates.size() || names.size() < 2) {
            throw new BusinessException(400, "At least two valid places are required");
        }

        // ---- 构建 vroom 请求体 ----
        // jobs: 除出发点外的所有地点，id 从 1 开始，与 names 下标对应
        int defaultStaySeconds = Math.max(0, properties.getRouting().getDefaultStayMinutes() * 60);
        List<Map<String, Object>> jobs = new ArrayList<>();
        for (int i = 1; i < names.size(); i++) {
            Map<String, Object> job = new LinkedHashMap<>();
            job.put("id", i);
            job.put("location", Arrays.asList(coordinates.get(i).getLon(), coordinates.get(i).getLat()));
            job.put("duration", defaultStaySeconds);
            job.put("description", names.get(i));
            jobs.add(job);
        }

        // vehicle: 以 names[0] 为起止点
        Map<String, Object> vehicle = new LinkedHashMap<>();
        vehicle.put("id", 1);
        vehicle.put("profile", "auto");
        vehicle.put("start", Arrays.asList(coordinates.get(0).getLon(), coordinates.get(0).getLat()));
        if (properties.getRouting().isClosedLoop()) {
            vehicle.put("end", Arrays.asList(coordinates.get(0).getLon(), coordinates.get(0).getLat()));
        }
        vehicle.put("capacity", Arrays.asList(100));

        Map<String, Object> options = new LinkedHashMap<>();
        options.put("g", true);   // 返回路径几何数据

        Map<String, Object> requestBody = new LinkedHashMap<>();
        requestBody.put("vehicles", Arrays.asList(vehicle));
        requestBody.put("jobs", jobs);
        requestBody.put("options", options);

        if (log.isDebugEnabled()) {
            try {
                log.debug("VROOM request body: {}", objectMapper.writeValueAsString(requestBody));
            } catch (Exception ignored) {}
        }

        // ---- 调用 vroom ----
        String vroomResponse;
        try {
            HttpHeaders headers = new HttpHeaders();
            headers.setContentType(MediaType.APPLICATION_JSON);
            HttpEntity<Map<String, Object>> entity = new HttpEntity<>(requestBody, headers);
            vroomResponse = vroomTemplate.postForObject("/", entity, String.class);
            log.debug("VROOM raw response: {}", vroomResponse);
        } catch (Exception e) {
            log.error("VROOM request failed", e);
            throw new BusinessException(502, "VROOM request failed: " + e.getMessage());
        }

        // ---- 解析 VROOM 响应并转换为前端使用的结构 ----
        try {
            Map<String, Object> raw = objectMapper.readValue(vroomResponse, new TypeReference<Map<String, Object>>() {});
            PlanResponse result = buildPlanResponse(raw, names, coordinates);
            log.debug("routePoints complete, generated {} routes and {} days",
                    result.getRoutes().size(), result.getDailyItineraries().size());
            return result;
        } catch (Exception e) {
            throw new BusinessException(502, "Failed to parse VROOM response: " + e.getMessage());
        }
    }

    private PlanResponse buildPlanResponse(Map<String, Object> raw, List<String> names, List<Coordinate> coordinates) {
        List<Map<String, Object>> routes = asMapList(raw.get("routes"));
        if (routes.isEmpty()) {
            throw new BusinessException(502, "VROOM response missing routes");
        }

        Map<String, Object> route = routes.get(0);
        List<StopNode> stops = extractStops(route, names, coordinates);
        if (stops.size() < 2) {
            throw new BusinessException(502, "VROOM response does not contain enough steps");
        }

        List<String> order = buildOrder(stops);
        List<String> orderedPlaceIds = buildOrderedPlaceIds(stops);
        List<RouteSegment> segments = buildRouteSegments(stops);
        List<DailyItinerary> dailyItineraries = splitDailyItineraries(stops, segments);

        PlanResponse response = new PlanResponse();
        response.setRouteRevision(buildRouteRevision(orderedPlaceIds, segments));
        response.setOrder(order);
        response.setOrderedPlaceIds(orderedPlaceIds);
        response.setTotalDuration(round2(toHours(toDouble(route.get("duration")))));
        response.setTotalDistance(round2(toKilometers(toDouble(route.get("distance")))));
        response.setRoutes(segments);
        response.setLegs(new ArrayList<>(segments));
        response.setDailyItineraries(dailyItineraries);
        return response;
    }

    private List<String> buildOrder(List<StopNode> stops) {
        List<String> order = new ArrayList<>();
        for (StopNode stop : stops) {
            if ("end".equals(stop.type) && properties.getRouting().isClosedLoop()) {
                continue;
            }
            if (order.isEmpty() || !order.get(order.size() - 1).equals(stop.place)) {
                order.add(stop.place);
            }
        }
        return order;
    }

    private List<String> buildOrderedPlaceIds(List<StopNode> stops) {
        List<String> orderedPlaceIds = new ArrayList<>();
        for (StopNode stop : stops) {
            if ("end".equals(stop.type) && properties.getRouting().isClosedLoop()) {
                continue;
            }
            if (orderedPlaceIds.isEmpty()
                    || !orderedPlaceIds.get(orderedPlaceIds.size() - 1).equals(stop.placeId)) {
                orderedPlaceIds.add(stop.placeId);
            }
        }
        return orderedPlaceIds;
    }

    private List<RouteSegment> buildRouteSegments(List<StopNode> stops) {
        List<RouteSegment> segments = new ArrayList<>();
        Map<String, String> geometryCache = new HashMap<>();
        for (int i = 0; i < stops.size() - 1; i++) {
            StopNode from = stops.get(i);
            StopNode to = stops.get(i + 1);

            double driveSeconds = Math.max(0, to.arrivalSeconds - from.durationSeconds);
            double driveMeters = Math.max(0, to.distanceMeters - from.distanceMeters);

            RouteSegment segment = new RouteSegment();
            segment.setFromId(from.placeId);
            segment.setToId(to.placeId);
            segment.setLegId(from.placeId + "->" + to.placeId);
            segment.setFrom(from.place);
            segment.setTo(to.place);
            segment.setDuration(round2(toHours(driveSeconds)));
            segment.setDistance(round2(toKilometers(driveMeters)));
            segment.setGeometry(resolveSegmentGeometry(from, to, geometryCache));
            segment.setGeometryHash(hashGeometry(segment.getGeometry()));
            segments.add(segment);
        }
        return segments;
    }

    private List<DailyItinerary> splitDailyItineraries(List<StopNode> stops, List<RouteSegment> segments) {
        List<DailyItinerary> result = new ArrayList<>();
        if (stops.isEmpty()) {
            return result;
        }

        double dayBudgetSeconds = Math.max(3600D, properties.getRouting().getMaxDayHours() * 3600D);
        double dayBudgetMeters = Math.max(1000D, properties.getRouting().getMaxDayDriveKm() * 1000D);

        DayAccumulator day = new DayAccumulator(1);
        day.addStart(stops.get(0).place, stops.get(0).serviceSeconds);

        for (int i = 0; i < segments.size(); i++) {
            StopNode from = stops.get(i);
            StopNode to = stops.get(i + 1);
            RouteSegment segment = segments.get(i);

            double driveSeconds = Math.max(0, to.arrivalSeconds - from.durationSeconds);
            double driveMeters = Math.max(0, to.distanceMeters - from.distanceMeters);
            double nextStaySeconds = Math.max(0, to.serviceSeconds);

            boolean exceedTime = day.totalSeconds + driveSeconds + nextStaySeconds > dayBudgetSeconds;
            boolean exceedDistance = day.totalDistanceMeters + driveMeters > dayBudgetMeters;
            if ((exceedTime || exceedDistance) && !day.routes.isEmpty()) {
                result.add(day.toDto());
                day = new DayAccumulator(result.size() + 1);
                day.addCarryPlace(from.place);
            }

            day.addSegment(segment, to.place, driveSeconds, driveMeters, nextStaySeconds);
        }

        result.add(day.toDto());
        return result;
    }

    private List<StopNode> extractStops(Map<String, Object> route, List<String> names, List<Coordinate> coordinates) {
        List<Map<String, Object>> steps = asMapList(route.get("steps"));
        if (steps.isEmpty()) {
            return new ArrayList<>();
        }

        List<StopNode> stops = new ArrayList<>();
        int defaultStaySeconds = Math.max(0, properties.getRouting().getDefaultStayMinutes() * 60);

        for (Map<String, Object> step : steps) {
            String type = toStringValue(step.get("type"));
            if (!"start".equals(type) && !"job".equals(type) && !"end".equals(type)) {
                continue;
            }

            int placeIndex = resolvePlaceIndex(type, step);
            String place = resolvePlaceName(type, step, names, placeIndex);
            if (!hasText(place)) {
                continue;
            }

            Coordinate coordinate = resolveCoordinate(step, placeIndex, coordinates);
            String placeId = resolvePlaceId(type, placeIndex, place, coordinate);

            double serviceSeconds = toDouble(step.get("service"));
            if ("start".equals(type)) {
                serviceSeconds = Math.max(serviceSeconds, defaultStaySeconds);
            } else if ("job".equals(type) && serviceSeconds <= 0) {
                serviceSeconds = defaultStaySeconds;
            } else if ("end".equals(type)) {
                serviceSeconds = 0;
            }

            stops.add(new StopNode(
                    placeId,
                    place,
                    type,
                    toDouble(step.get("arrival")),
                    toDouble(step.get("duration")),
                    toDouble(step.get("distance")),
                    serviceSeconds,
                    coordinate
            ));
        }
        return stops;
    }

    private String resolvePlaceId(String type, int placeIndex, String place, Coordinate coordinate) {
        if ("start".equals(type)) {
            return "loc_1";
        }
        if ("job".equals(type) && placeIndex >= 0) {
            return "loc_" + (placeIndex + 1);
        }
        if ("end".equals(type) && properties.getRouting().isClosedLoop()) {
            return "loc_1";
        }
        return "loc_" + md5Hex(buildFallbackPlaceFingerprint(place, coordinate)).substring(0, 12);
    }

    private String buildFallbackPlaceFingerprint(String place, Coordinate coordinate) {
        String name = place == null ? "" : place.trim().toLowerCase();
        if (coordinate == null) {
            return name;
        }
        return name + "@"
                + round6(coordinate.getLon()) + ","
                + round6(coordinate.getLat());
    }

    private String resolvePlaceName(String type, Map<String, Object> step, List<String> names, int placeIndex) {
        if ("start".equals(type)) {
            return names.get(0);
        }

        String description = toStringValue(step.get("description"));
        if ("job".equals(type)) {
            if (placeIndex > 0 && placeIndex < names.size()) {
                return names.get(placeIndex);
            }
            return hasText(description) ? description : null;
        }

        if ("end".equals(type)) {
            if (hasText(description)) {
                return description;
            }
            if (properties.getRouting().isClosedLoop() && !names.isEmpty()) {
                return names.get(0);
            }
            return null;
        }

        return null;
    }

    private int resolvePlaceIndex(String type, Map<String, Object> step) {
        if ("start".equals(type)) {
            return 0;
        }
        if ("job".equals(type)) {
            int idx = (int) Math.round(toDouble(step.get("job")));
            if (idx <= 0) {
                idx = (int) Math.round(toDouble(step.get("id")));
            }
            return idx;
        }
        return -1;
    }

    @SuppressWarnings("unchecked")
    private Coordinate resolveCoordinate(Map<String, Object> step, int placeIndex, List<Coordinate> coordinates) {
        Object rawLocation = step.get("location");
        if (rawLocation instanceof List) {
            List<?> location = (List<?>) rawLocation;
            if (location.size() >= 2) {
                double lon = toDouble(location.get(0));
                double lat = toDouble(location.get(1));
                return new Coordinate(lon, lat);
            }
        }
        if (placeIndex >= 0 && placeIndex < coordinates.size()) {
            Coordinate c = coordinates.get(placeIndex);
            return new Coordinate(c.getLon(), c.getLat());
        }
        return null;
    }

    private String resolveSegmentGeometry(StopNode from, StopNode to, Map<String, String> geometryCache) {
        if (from.coordinate == null || to.coordinate == null) {
            return null;
        }

        String segmentKey = buildGeometrySegmentKey(from.coordinate, to.coordinate);
        if (geometryCache.containsKey(segmentKey)) {
            return geometryCache.get(segmentKey);
        }

        String redisKey = GEOMETRY_CACHE_PREFIX + segmentKey;
        Object redisCached = redisTemplate.opsForValue().get(redisKey);
        if (redisCached != null) {
            String cachedGeometry = String.valueOf(redisCached);
            geometryCache.put(segmentKey, cachedGeometry);
            log.debug("Geometry cache hit, key={}", redisKey);
            redisTemplate.expire(redisKey, resolveGeometryTtl());
            return cachedGeometry;
        }

        String geometry = fetchRouteGeometryByValhalla(from.coordinate, to.coordinate);
        if (hasText(geometry)) {
            redisTemplate.opsForValue().set(redisKey, geometry, resolveGeometryTtl());
        } else {
            geometry = encodeStraightLine(from.coordinate, to.coordinate);
        }
        geometryCache.put(segmentKey, geometry);
        return geometry;
    }

    @SuppressWarnings("unchecked")
    private String fetchRouteGeometryByValhalla(Coordinate from, Coordinate to) {
        Map<String, Object> body = new LinkedHashMap<>();
        List<Map<String, Double>> locations = new ArrayList<>();
        Map<String, Double> start = new LinkedHashMap<>();
        start.put("lon", from.getLon());
        start.put("lat", from.getLat());
        locations.add(start);
        Map<String, Double> end = new LinkedHashMap<>();
        end.put("lon", to.getLon());
        end.put("lat", to.getLat());
        locations.add(end);

        body.put("locations", locations);
        body.put("costing", properties.getValhalla().getCosting());
        body.put("shape_format", "polyline5");

        HttpHeaders headers = new HttpHeaders();
        headers.setContentType(MediaType.APPLICATION_JSON);
        HttpEntity<Map<String, Object>> request = new HttpEntity<>(body, headers);

        try {
            Map<String, Object> response = valhallaTemplate.postForObject("/route", request, Map.class);
            if (response == null) {
                return null;
            }
            Object tripRaw = response.get("trip");
            if (tripRaw instanceof Map) {
                Map<String, Object> trip = (Map<String, Object>) tripRaw;
                List<Map<String, Object>> legs = asMapList(trip.get("legs"));
                if (!legs.isEmpty()) {
                    String shape = toStringValue(legs.get(0).get("shape"));
                    if (hasText(shape)) {
                        return shape;
                    }
                }
                String tripShape = toStringValue(trip.get("shape"));
                if (hasText(tripShape)) {
                    return tripShape;
                }
            }

            List<Map<String, Object>> routes = asMapList(response.get("routes"));
            if (!routes.isEmpty()) {
                String geometry = toStringValue(routes.get(0).get("geometry"));
                if (hasText(geometry)) {
                    return geometry;
                }
            }
        } catch (Exception e) {
            log.warn("Valhalla route call failed for segment {}->{}, fallback to straight line: {}",
                    from, to, e.getMessage());
        }
        return null;
    }

    private String encodeStraightLine(Coordinate from, Coordinate to) {
        List<Coordinate> points = new ArrayList<>();
        points.add(from);
        points.add(to);
        return PolylineUtil.encode(points);
    }

    private double round6(double value) {
        return Math.round(value * 1_000_000D) / 1_000_000D;
    }

    private String buildGeometrySegmentKey(Coordinate from, Coordinate to) {
        return properties.getValhalla().getCosting()
                + ":"
                + round6(from.getLon()) + "," + round6(from.getLat())
                + "->"
                + round6(to.getLon()) + "," + round6(to.getLat());
    }

    private Duration resolveGeometryTtl() {
        int configured = properties.getCache().getGeometryTtlSeconds();
        if (configured > 0) {
            return Duration.ofSeconds(configured);
        }
        int fallback = properties.getCache().getTtlSeconds();
        return Duration.ofSeconds(fallback > 0 ? fallback : 300);
    }

    @SuppressWarnings("unchecked")
    private List<Map<String, Object>> asMapList(Object raw) {
        if (!(raw instanceof List)) {
            return new ArrayList<>();
        }
        List<Map<String, Object>> result = new ArrayList<>();
        for (Object item : (List<?>) raw) {
            if (item instanceof Map) {
                result.add((Map<String, Object>) item);
            }
        }
        return result;
    }

    private boolean hasText(String value) {
        return value != null && !value.trim().isEmpty();
    }

    private String toStringValue(Object value) {
        return value == null ? null : String.valueOf(value);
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

    private double toHours(double seconds) {
        return seconds / 3600D;
    }

    private double toKilometers(double meters) {
        return meters / 1000D;
    }

    private double round2(double value) {
        return Math.round(value * 100D) / 100D;
    }

    private String hashGeometry(String geometry) {
        if (!hasText(geometry)) {
            return "";
        }
        return md5Hex(geometry);
    }

    private String buildRouteRevision(List<String> orderedPlaceIds, List<RouteSegment> segments) {
        StringBuilder sb = new StringBuilder();
        sb.append("order:");
        for (String id : orderedPlaceIds) {
            sb.append(id).append('|');
        }
        sb.append(";legs:");
        for (RouteSegment segment : segments) {
            sb.append(segment.getLegId()).append('#')
                    .append(segment.getGeometryHash()).append('#')
                    .append(round6(segment.getDistance())).append('#')
                    .append(round6(segment.getDuration()))
                    .append('|');
        }
        return md5Hex(sb.toString());
    }

    private String md5Hex(String input) {
        try {
            MessageDigest md = MessageDigest.getInstance("MD5");
            byte[] bytes = md.digest((input == null ? "" : input).getBytes(StandardCharsets.UTF_8));
            StringBuilder out = new StringBuilder(bytes.length * 2);
            for (byte b : bytes) {
                out.append(String.format("%02x", b));
            }
            return out.toString();
        } catch (Exception e) {
            throw new BusinessException(500, "Failed to build route hash: " + e.getMessage());
        }
    }

    private static class StopNode {
        private final String placeId;
        private final String place;
        private final String type;
        private final double arrivalSeconds;
        private final double durationSeconds;
        private final double distanceMeters;
        private final double serviceSeconds;
        private final Coordinate coordinate;

        private StopNode(String placeId, String place, String type, double arrivalSeconds, double durationSeconds,
                         double distanceMeters, double serviceSeconds, Coordinate coordinate) {
            this.placeId = placeId;
            this.place = place;
            this.type = type;
            this.arrivalSeconds = arrivalSeconds;
            this.durationSeconds = durationSeconds;
            this.distanceMeters = distanceMeters;
            this.serviceSeconds = serviceSeconds;
            this.coordinate = coordinate;
        }
    }

    private static class DayAccumulator {
        private final int day;
        private final List<String> places = new ArrayList<>();
        private final List<RouteSegment> routes = new ArrayList<>();
        private double totalSeconds;
        private double driveSeconds;
        private double staySeconds;
        private double totalDistanceMeters;

        private DayAccumulator(int day) {
            this.day = day;
        }

        private void addStart(String place, double startStaySeconds) {
            places.add(place);
            staySeconds += startStaySeconds;
            totalSeconds += startStaySeconds;
        }

        private void addCarryPlace(String place) {
            if (places.isEmpty() || !places.get(places.size() - 1).equals(place)) {
                places.add(place);
            }
        }

        private void addSegment(RouteSegment segment, String toPlace,
                                double segmentDriveSeconds, double segmentDistanceMeters, double placeStaySeconds) {
            routes.add(segment);
            driveSeconds += segmentDriveSeconds;
            staySeconds += placeStaySeconds;
            totalSeconds += segmentDriveSeconds + placeStaySeconds;
            totalDistanceMeters += segmentDistanceMeters;
            if (places.isEmpty() || !places.get(places.size() - 1).equals(toPlace)) {
                places.add(toPlace);
            }
        }

        private DailyItinerary toDto() {
            DailyItinerary itinerary = new DailyItinerary();
            itinerary.setDay(day);
            itinerary.setPlaces(new ArrayList<>(places));
            itinerary.setRoutes(new ArrayList<>(routes));
            itinerary.setTotalDuration(Math.round((totalSeconds / 3600D) * 100D) / 100D);
            itinerary.setDriveDuration(Math.round((driveSeconds / 3600D) * 100D) / 100D);
            itinerary.setStayDuration(Math.round((staySeconds / 3600D) * 100D) / 100D);
            itinerary.setTotalDistance(Math.round((totalDistanceMeters / 1000D) * 100D) / 100D);
            return itinerary;
        }
    }
}
