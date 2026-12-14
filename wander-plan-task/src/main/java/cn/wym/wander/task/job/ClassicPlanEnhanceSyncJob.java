package cn.wym.wander.task.job;

import cn.wym.wander.task.config.ClassicPlanEnhanceProperties;
import cn.wym.wander.task.util.PolylineUtil;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.dao.DataAccessException;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.sql.Timestamp;
import java.time.Instant;
import java.time.OffsetDateTime;
import java.time.ZonedDateTime;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;

@Slf4j
@Component
@RequiredArgsConstructor
public class ClassicPlanEnhanceSyncJob {

    private static final String DETAIL_KEY_PREFIX = "classic_plan:detail:";
    private static final String PAGE_KEY_PATTERN = "classic_plan:page:*";

    private static final String SQL_ALL_CLASSIC_PLANS =
            "SELECT cp.id, cp.title, cp.description, cp.cover_image, cp.plan_data::text AS plan_data, cp.created_at, " +
            "s.request_hash AS enhance_request_hash, s.next_retry_at AS enhance_next_retry_at " +
            "FROM t_classic_plan cp " +
            "LEFT JOIN t_classic_plan_enhance_sync_state s ON s.plan_id = cp.id " +
            "ORDER BY cp.created_at DESC";

    private static final String SQL_CREATE_SYNC_STATE_TABLE =
            "CREATE TABLE IF NOT EXISTS t_classic_plan_enhance_sync_state (" +
            "plan_id VARCHAR(64) PRIMARY KEY REFERENCES t_classic_plan(id) ON DELETE CASCADE, " +
            "request_hash VARCHAR(64), " +
            "fail_count INT NOT NULL DEFAULT 0, " +
            "last_error TEXT, " +
            "next_retry_at TIMESTAMPTZ, " +
            "last_synced_at TIMESTAMPTZ, " +
            "updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()" +
            ")";

    private static final String SQL_CREATE_SYNC_STATE_RETRY_INDEX =
            "CREATE INDEX IF NOT EXISTS idx_t_classic_plan_enhance_sync_state_retry_at " +
            "ON t_classic_plan_enhance_sync_state(next_retry_at)";

    private static final String SQL_UPSERT_SYNC_SUCCESS =
            "INSERT INTO t_classic_plan_enhance_sync_state " +
            "(plan_id, request_hash, fail_count, last_error, next_retry_at, last_synced_at, updated_at) " +
            "VALUES (?, ?, 0, NULL, NULL, ?, NOW()) " +
            "ON CONFLICT (plan_id) DO UPDATE SET " +
            "request_hash = EXCLUDED.request_hash, fail_count = 0, last_error = NULL, next_retry_at = NULL, " +
            "last_synced_at = EXCLUDED.last_synced_at, updated_at = NOW()";

    private static final String SQL_UPSERT_SYNC_FAILURE =
            "INSERT INTO t_classic_plan_enhance_sync_state " +
            "(plan_id, request_hash, fail_count, last_error, next_retry_at, updated_at) " +
            "VALUES (?, ?, 1, ?, ?, NOW()) " +
            "ON CONFLICT (plan_id) DO UPDATE SET " +
            "request_hash = EXCLUDED.request_hash, fail_count = t_classic_plan_enhance_sync_state.fail_count + 1, " +
            "last_error = EXCLUDED.last_error, next_retry_at = EXCLUDED.next_retry_at, updated_at = NOW()";

    private static final String SQL_UPDATE_CLASSIC_PLAN =
            "UPDATE t_classic_plan SET description = ?, plan_data = ?::jsonb WHERE id = ?";

    private static final TypeReference<Map<String, Object>> MAP_TYPE =
            new TypeReference<Map<String, Object>>() {};

    private final JdbcTemplate jdbcTemplate;
    private final RedisTemplate<String, Object> redisTemplate;
    private final ObjectMapper objectMapper;
    private final ClassicPlanEnhanceProperties properties;

    @EventListener(ApplicationReadyEvent.class)
    public void onApplicationReady() {
        if (!properties.isEnabled()) {
            log.info("Classic plan enhancement sync is disabled on startup.");
            return;
        }
        syncClassicPlans();
    }

    @Scheduled(cron = "${wander.task.classic-plan-enhance.cron:0 */20 * * * ?}")
    public void scheduledSyncClassicPlans() {
        if (!properties.isEnabled()) {
            return;
        }
        syncClassicPlans();
    }

    private void syncClassicPlans() {
        long start = System.currentTimeMillis();
        int scanned = 0;
        int attempted = 0;
        int succeeded = 0;
        int failed = 0;
        int skippedUpToDate = 0;
        int skippedByQuota = 0;
        int skippedByBackoff = 0;

        try {
            ensureTables();
            List<Map<String, Object>> rows = jdbcTemplate.queryForList(SQL_ALL_CLASSIC_PLANS);
            int maxPlansPerRun = Math.max(0, properties.getMaxPlansPerRun());
            Instant now = Instant.now();

            for (Map<String, Object> row : rows) {
                scanned++;
                String planId = asString(row.get("id"));
                Map<String, Object> plan = parseJsonMap(asString(row.get("plan_data")), "plan_data");
                if (plan == null) {
                    failed++;
                    markFailure(planId, null, "Invalid classic plan JSON", now);
                    continue;
                }

                List<LocationNode> locations = extractLocations(plan);
                if (locations.size() < 2) {
                    skippedUpToDate++;
                    continue;
                }

                String routeType = normalizeRouteType(asString(plan.get("routeType")), plan, locations);
                RouteMetadata route = buildRouteMetadata(plan, locations, routeType);
                String desiredDescription = buildDisplayDescription(route.routeDescription, asString(row.get("description")));
                String requestHash = buildRequestHash(locations, routeType, route);
                boolean hashMatched = hasText(requestHash) && requestHash.equals(asString(row.get("enhance_request_hash")));

                if (hashMatched && isPlanEnhanced(plan, route, desiredDescription, asString(row.get("description")))) {
                    skippedUpToDate++;
                    continue;
                }

                if (maxPlansPerRun <= 0 || attempted >= maxPlansPerRun) {
                    skippedByQuota++;
                    continue;
                }
                if (!isRetryAllowed(row.get("enhance_next_retry_at"), now, hashMatched)) {
                    skippedByBackoff++;
                    continue;
                }

                attempted++;
                try {
                    plan.put("routeType", routeType);
                    plan.put("orderedPlaceIds", route.orderedPlaceIds);
                    plan.put("routeRevision", route.routeRevision);
                    plan.put("overviewGeometry", route.overviewGeometry);
                    plan.put("routeDescription", route.routeDescription);
                    plan.put("routes", route.routes);
                    updateClassicPlan(planId, desiredDescription, plan);
                    markSuccess(planId, requestHash, now);
                    succeeded++;
                } catch (Exception e) {
                    failed++;
                    markFailure(planId, requestHash, e.getMessage(), now);
                    log.warn("Classic plan enhancement sync failed for planId={}: {}", planId, e.getMessage());
                }
            }

            log.info("Classic plan enhancement sync finished. scanned={}, attempted={}, succeeded={}, failed={}, " +
                            "skippedUpToDate={}, skippedByQuota={}, skippedByBackoff={}, cost={}ms",
                    scanned, attempted, succeeded, failed, skippedUpToDate, skippedByQuota, skippedByBackoff,
                    System.currentTimeMillis() - start);
        } catch (DataAccessException e) {
            log.error("Classic plan enhancement sync failed when querying t_classic_plan", e);
        } catch (Exception e) {
            log.error("Classic plan enhancement sync failed", e);
        }
    }

    private void ensureTables() {
        jdbcTemplate.execute(SQL_CREATE_SYNC_STATE_TABLE);
        jdbcTemplate.execute(SQL_CREATE_SYNC_STATE_RETRY_INDEX);
    }

    private boolean isPlanEnhanced(Map<String, Object> plan,
                                   RouteMetadata route,
                                   String desiredDescription,
                                   String currentDescription) {
        return route.routeDescription.equals(asString(plan.get("routeDescription")))
                && route.routeRevision.equals(asString(plan.get("routeRevision")))
                && route.overviewGeometry.equals(asString(plan.get("overviewGeometry")))
                && route.orderedPlaceIds.equals(asStringList(plan.get("orderedPlaceIds")))
                && desiredDescription.equals(stripNull(currentDescription, desiredDescription));
    }

    private RouteMetadata buildRouteMetadata(Map<String, Object> plan,
                                             List<LocationNode> locations,
                                             String routeType) {
        RouteMetadata metadata = new RouteMetadata();
        metadata.orderedPlaceIds = extractOrderedPlaceIds(plan, locations);
        metadata.routes = normalizeRoutes(plan, locations);
        metadata.overviewGeometry = buildOverviewGeometry(metadata.routes, locations, metadata.orderedPlaceIds, routeType);
        metadata.routeRevision = buildRouteRevision(metadata.orderedPlaceIds, metadata.routes, routeType);
        metadata.routeDescription = buildRouteDescription(locations, metadata.orderedPlaceIds, routeType);
        return metadata;
    }

    private List<LocationNode> extractLocations(Map<String, Object> plan) {
        List<Map<String, Object>> items = asMapList(plan.get("locations"));
        List<LocationNode> locations = new ArrayList<LocationNode>();
        for (Map<String, Object> item : items) {
            if (Boolean.TRUE.equals(item.get("isDeleted"))) {
                continue;
            }
            String id = asString(item.get("id"));
            String name = asString(item.get("name"));
            Double latitude = asDouble(item.get("latitude"));
            Double longitude = asDouble(item.get("longitude"));
            if (!hasText(id) || !hasText(name) || latitude == null || longitude == null) {
                continue;
            }
            LocationNode node = new LocationNode();
            node.id = id;
            node.name = name;
            node.latitude = latitude;
            node.longitude = longitude;
            node.order = asInt(item.get("order"));
            locations.add(node);
        }
        Collections.sort(locations, (left, right) -> Integer.compare(left.order, right.order));
        return locations;
    }

    private String normalizeRouteType(String routeType, Map<String, Object> plan, List<LocationNode> locations) {
        String normalized = routeType == null ? "" : routeType.trim().toLowerCase(Locale.ROOT);
        if ("loop".equals(normalized) || "point_to_point".equals(normalized)) {
            return normalized;
        }
        List<String> orderedIds = asStringList(plan.get("orderedPlaceIds"));
        if (!orderedIds.isEmpty() && orderedIds.size() > 1 && orderedIds.get(0).equals(orderedIds.get(orderedIds.size() - 1))) {
            return "loop";
        }
        List<Map<String, Object>> routes = asMapList(plan.get("routes"));
        if (!routes.isEmpty()) {
            String firstId = locations.get(0).id;
            String lastToId = asString(routes.get(routes.size() - 1).get("toLocationId"));
            if (hasText(firstId) && firstId.equals(lastToId)) {
                return "loop";
            }
        }
        return "point_to_point";
    }

    private List<String> extractOrderedPlaceIds(Map<String, Object> plan, List<LocationNode> locations) {
        List<String> orderedIds = asStringList(plan.get("orderedPlaceIds"));
        if (!orderedIds.isEmpty()) {
            List<String> valid = new ArrayList<String>();
            for (String orderedId : orderedIds) {
                if (findLocationById(locations, orderedId) != null && !valid.contains(orderedId)) {
                    valid.add(orderedId);
                }
            }
            if (valid.size() >= 2) {
                return valid;
            }
        }

        List<String> fallback = new ArrayList<String>();
        for (LocationNode location : locations) {
            fallback.add(location.id);
        }
        return fallback;
    }

    private List<Map<String, Object>> normalizeRoutes(Map<String, Object> plan, List<LocationNode> locations) {
        List<Map<String, Object>> source = asMapList(plan.get("routes"));
        List<Map<String, Object>> routes = new ArrayList<Map<String, Object>>();
        for (Map<String, Object> item : source) {
            Map<String, Object> route = new LinkedHashMap<String, Object>(item);
            if (!hasText(asString(route.get("geometry")))) {
                String geometry = encodeRouteGeometry(route, locations);
                if (hasText(geometry)) {
                    route.put("geometry", geometry);
                }
            }
            routes.add(route);
        }
        return routes;
    }

    private String encodeRouteGeometry(Map<String, Object> route, List<LocationNode> locations) {
        List<PolylineUtil.Point> points = extractRoutePoints(route, locations);
        if (points.size() < 2) {
            return null;
        }
        return PolylineUtil.encode(points);
    }

    private List<PolylineUtil.Point> extractRoutePoints(Map<String, Object> route, List<LocationNode> locations) {
        List<PolylineUtil.Point> points = new ArrayList<PolylineUtil.Point>();
        List<Map<String, Object>> routePoints = asMapList(route.get("points"));
        for (Map<String, Object> routePoint : routePoints) {
            Double latitude = asDouble(routePoint.get("latitude"));
            Double longitude = asDouble(routePoint.get("longitude"));
            if (latitude == null || longitude == null) {
                continue;
            }
            addPoint(points, latitude, longitude);
        }
        if (points.size() >= 2) {
            return points;
        }

        LocationNode from = findLocationById(locations, asString(route.get("fromLocationId")));
        LocationNode to = findLocationById(locations, asString(route.get("toLocationId")));
        if (from != null && to != null) {
            addPoint(points, from.latitude, from.longitude);
            addPoint(points, to.latitude, to.longitude);
        }
        return points;
    }

    private String buildOverviewGeometry(List<Map<String, Object>> routes,
                                         List<LocationNode> locations,
                                         List<String> orderedPlaceIds,
                                         String routeType) {
        List<PolylineUtil.Point> points = new ArrayList<PolylineUtil.Point>();
        if (!routes.isEmpty()) {
            for (Map<String, Object> route : routes) {
                List<PolylineUtil.Point> routePoints = extractRoutePoints(route, locations);
                appendPoints(points, routePoints);
            }
        }

        if (points.size() < 2) {
            for (String orderedPlaceId : orderedPlaceIds) {
                LocationNode location = findLocationById(locations, orderedPlaceId);
                if (location != null) {
                    addPoint(points, location.latitude, location.longitude);
                }
            }
        }

        if ("loop".equals(routeType) && !orderedPlaceIds.isEmpty()) {
            LocationNode start = findLocationById(locations, orderedPlaceIds.get(0));
            if (start != null) {
                addPoint(points, start.latitude, start.longitude);
            }
        }

        return points.size() < 2 ? "" : PolylineUtil.encode(points);
    }

    private void appendPoints(List<PolylineUtil.Point> target, List<PolylineUtil.Point> additions) {
        for (PolylineUtil.Point point : additions) {
            addPoint(target, point.getLatitude(), point.getLongitude());
        }
    }

    private void addPoint(List<PolylineUtil.Point> points, double latitude, double longitude) {
        if (!points.isEmpty()) {
            PolylineUtil.Point last = points.get(points.size() - 1);
            if (Double.compare(last.getLatitude(), latitude) == 0
                    && Double.compare(last.getLongitude(), longitude) == 0) {
                return;
            }
        }
        points.add(new PolylineUtil.Point(latitude, longitude));
    }

    private String buildRouteRevision(List<String> orderedPlaceIds,
                                      List<Map<String, Object>> routes,
                                      String routeType) {
        List<String> tokens = new ArrayList<String>();
        tokens.add("v1");
        tokens.add(routeType);
        tokens.add(String.join(">", orderedPlaceIds));
        for (Map<String, Object> route : routes) {
            tokens.add(asString(route.get("id")) + "|" + asString(route.get("geometry")));
        }
        return sha256Hex(String.join(";", tokens).getBytes(StandardCharsets.UTF_8));
    }

    private String buildRouteDescription(List<LocationNode> locations,
                                         List<String> orderedPlaceIds,
                                         String routeType) {
        List<String> names = new ArrayList<String>();
        for (String orderedPlaceId : orderedPlaceIds) {
            LocationNode location = findLocationById(locations, orderedPlaceId);
            if (location != null) {
                names.add(location.name);
            }
        }
        if ("loop".equals(routeType) && !names.isEmpty() && !names.get(0).equals(names.get(names.size() - 1))) {
            names.add(names.get(0));
        }
        String prefix = "loop".equals(routeType) ? "🧭 环线：" : "🧭 路线：";
        return prefix + String.join(" → ", names);
    }

    private String buildDisplayDescription(String routeDescription, String currentDescription) {
        String summary = stripGeneratedRouteLine(currentDescription);
        if (!hasText(summary)) {
            return routeDescription;
        }
        return routeDescription + "\n" + summary;
    }

    private String stripGeneratedRouteLine(String description) {
        if (!hasText(description)) {
            return "";
        }
        String normalized = description.replace("\r\n", "\n");
        if (!normalized.startsWith("🧭 ")) {
            return normalized.trim();
        }
        int lineBreak = normalized.indexOf('\n');
        if (lineBreak < 0) {
            return "";
        }
        return normalized.substring(lineBreak + 1).trim();
    }

    private String buildRequestHash(List<LocationNode> locations,
                                    String routeType,
                                    RouteMetadata route) {
        List<String> tokens = new ArrayList<String>();
        tokens.add("v1");
        tokens.add(routeType);
        for (LocationNode location : locations) {
            tokens.add(location.id + "|" + location.name + "|" + location.latitude + "|" + location.longitude + "|" + location.order);
        }
        for (Map<String, Object> item : route.routes) {
            tokens.add(asString(item.get("id")) + "|" + asString(item.get("fromLocationId")) + "|" +
                    asString(item.get("toLocationId")) + "|" + asString(item.get("geometry")));
        }
        return sha256Hex(String.join(";", tokens).getBytes(StandardCharsets.UTF_8));
    }

    private void updateClassicPlan(String planId, String description, Map<String, Object> plan) {
        plan.put("description", description);
        int updated = jdbcTemplate.update(SQL_UPDATE_CLASSIC_PLAN, description, writeJson(plan), planId);
        if (updated > 0) {
            invalidateClassicPlanCache(planId);
        }
    }

    private void invalidateClassicPlanCache(String planId) {
        try {
            redisTemplate.delete(DETAIL_KEY_PREFIX + planId);
            Set<String> pageKeys = redisTemplate.keys(PAGE_KEY_PATTERN);
            if (pageKeys != null && !pageKeys.isEmpty()) {
                redisTemplate.delete(pageKeys);
            }
        } catch (Exception e) {
            log.warn("Failed to invalidate classic plan cache for planId={}: {}", planId, e.getMessage());
        }
    }

    private void markSuccess(String planId, String requestHash, Instant now) {
        jdbcTemplate.update(SQL_UPSERT_SYNC_SUCCESS, planId, requestHash, Timestamp.from(now));
    }

    private void markFailure(String planId, String requestHash, String errorMessage, Instant now) {
        Timestamp nextRetryAt = Timestamp.from(now.plusSeconds((long) Math.max(10, properties.getRetryBackoffMinutes()) * 60L));
        jdbcTemplate.update(SQL_UPSERT_SYNC_FAILURE,
                planId,
                requestHash,
                truncate(errorMessage, 1000),
                nextRetryAt);
    }

    private boolean isRetryAllowed(Object nextRetryAt, Instant now, boolean hashMatched) {
        if (!hashMatched) {
            return true;
        }
        if (nextRetryAt == null) {
            return true;
        }
        Instant retryAt = toInstant(nextRetryAt);
        return retryAt == null || !retryAt.isAfter(now);
    }

    private Map<String, Object> parseJsonMap(String json, String fieldName) {
        if (!hasText(json)) {
            return null;
        }
        try {
            return objectMapper.readValue(json, MAP_TYPE);
        } catch (Exception e) {
            log.warn("Failed to parse {} JSON: {}", fieldName, e.getMessage());
            return null;
        }
    }

    private String writeJson(Map<String, Object> value) {
        try {
            return objectMapper.writeValueAsString(value);
        } catch (Exception e) {
            throw new IllegalStateException("Failed to serialize classic plan data", e);
        }
    }

    private List<Map<String, Object>> asMapList(Object value) {
        if (!(value instanceof List)) {
            return new ArrayList<Map<String, Object>>();
        }
        List<?> rawList = (List<?>) value;
        List<Map<String, Object>> items = new ArrayList<Map<String, Object>>();
        for (Object item : rawList) {
            if (!(item instanceof Map)) {
                continue;
            }
            Map<?, ?> source = (Map<?, ?>) item;
            Map<String, Object> normalized = new LinkedHashMap<String, Object>();
            for (Map.Entry<?, ?> entry : source.entrySet()) {
                normalized.put(String.valueOf(entry.getKey()), entry.getValue());
            }
            items.add(normalized);
        }
        return items;
    }

    private List<String> asStringList(Object value) {
        if (!(value instanceof List)) {
            return Collections.emptyList();
        }
        List<?> rawList = (List<?>) value;
        List<String> items = new ArrayList<String>();
        for (Object item : rawList) {
            if (item != null) {
                items.add(String.valueOf(item));
            }
        }
        return items;
    }

    private LocationNode findLocationById(List<LocationNode> locations, String locationId) {
        if (!hasText(locationId)) {
            return null;
        }
        for (LocationNode location : locations) {
            if (locationId.equals(location.id)) {
                return location;
            }
        }
        return null;
    }

    private String stripNull(String currentValue, String fallback) {
        return currentValue == null ? fallback : currentValue;
    }

    private String truncate(String value, int maxLength) {
        if (value == null || value.length() <= maxLength) {
            return value;
        }
        return value.substring(0, maxLength);
    }

    private String asString(Object value) {
        return value == null ? null : String.valueOf(value);
    }

    private int asInt(Object value) {
        if (value == null) {
            return 0;
        }
        if (value instanceof Number) {
            return ((Number) value).intValue();
        }
        try {
            return Integer.parseInt(String.valueOf(value));
        } catch (NumberFormatException e) {
            return 0;
        }
    }

    private Double asDouble(Object value) {
        if (value == null) {
            return null;
        }
        if (value instanceof Number) {
            return ((Number) value).doubleValue();
        }
        try {
            return Double.parseDouble(String.valueOf(value));
        } catch (NumberFormatException e) {
            return null;
        }
    }

    private Instant toInstant(Object value) {
        if (value == null) {
            return null;
        }
        if (value instanceof Timestamp) {
            return ((Timestamp) value).toInstant();
        }
        if (value instanceof OffsetDateTime) {
            return ((OffsetDateTime) value).toInstant();
        }
        if (value instanceof ZonedDateTime) {
            return ((ZonedDateTime) value).toInstant();
        }
        if (value instanceof Instant) {
            return (Instant) value;
        }
        try {
            return Instant.parse(String.valueOf(value));
        } catch (Exception e) {
            return null;
        }
    }

    private boolean hasText(String value) {
        return value != null && !value.trim().isEmpty();
    }

    private String sha256Hex(byte[] data) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            byte[] bytes = digest.digest(data);
            StringBuilder sb = new StringBuilder();
            for (byte b : bytes) {
                sb.append(String.format("%02x", b));
            }
            return sb.toString();
        } catch (Exception e) {
            throw new IllegalStateException("Failed to build SHA-256", e);
        }
    }

    private static class LocationNode {
        private String id;
        private String name;
        private double latitude;
        private double longitude;
        private int order;
    }

    private static class RouteMetadata {
        private List<String> orderedPlaceIds;
        private List<Map<String, Object>> routes;
        private String overviewGeometry;
        private String routeRevision;
        private String routeDescription;
    }
}
