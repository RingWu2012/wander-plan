package cn.wym.wander.task.job;

import cn.wym.wander.task.config.ClassicPlanSyncProperties;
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
import org.springframework.util.CollectionUtils;
import org.springframework.web.client.RestTemplate;

import java.security.MessageDigest;
import java.sql.Timestamp;
import java.time.Duration;
import java.time.Instant;
import java.time.OffsetDateTime;
import java.time.ZonedDateTime;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.stream.Collectors;

@Slf4j
@Component
@RequiredArgsConstructor
public class ClassicPlanCacheSyncJob {

    private static final String SQL_ALL_CLASSIC_PLANS =
            "SELECT cp.id, cp.title, cp.description, cp.cover_image, cp.view_count, cp.like_count, " +
            "cp.plan_data::text AS plan_data, cp.created_at, " +
            "g.request_hash AS geometry_request_hash, " +
            "g.geometry_data::text AS geometry_data, " +
            "g.generated_at AS geometry_generated_at, " +
            "g.fail_count AS geometry_fail_count, " +
            "g.next_retry_at AS geometry_next_retry_at " +
            "FROM t_classic_plan cp " +
            "LEFT JOIN t_classic_plan_geometry g ON g.plan_id = cp.id " +
            "ORDER BY cp.created_at DESC";

    private static final String SQL_CREATE_GEOMETRY_TABLE =
            "CREATE TABLE IF NOT EXISTS t_classic_plan_geometry (" +
            "plan_id VARCHAR(64) PRIMARY KEY, " +
            "request_hash VARCHAR(64), " +
            "geometry_data JSONB, " +
            "generated_at TIMESTAMPTZ, " +
            "fail_count INT NOT NULL DEFAULT 0, " +
            "last_error TEXT, " +
            "next_retry_at TIMESTAMPTZ, " +
            "updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()" +
            ")";

    private static final String SQL_CREATE_GEOMETRY_RETRY_INDEX =
            "CREATE INDEX IF NOT EXISTS idx_t_classic_plan_geometry_retry_at ON t_classic_plan_geometry(next_retry_at)";

    private static final String SQL_UPSERT_GEOMETRY_SUCCESS =
            "INSERT INTO t_classic_plan_geometry " +
            "(plan_id, request_hash, geometry_data, generated_at, fail_count, last_error, next_retry_at, updated_at) " +
            "VALUES (?, ?, ?::jsonb, ?, 0, NULL, NULL, NOW()) " +
            "ON CONFLICT (plan_id) DO UPDATE SET " +
            "request_hash = EXCLUDED.request_hash, " +
            "geometry_data = EXCLUDED.geometry_data, " +
            "generated_at = EXCLUDED.generated_at, " +
            "fail_count = 0, " +
            "last_error = NULL, " +
            "next_retry_at = NULL, " +
            "updated_at = NOW()";

    private static final String SQL_UPSERT_GEOMETRY_FAILURE =
            "INSERT INTO t_classic_plan_geometry " +
            "(plan_id, request_hash, fail_count, last_error, next_retry_at, updated_at) " +
            "VALUES (?, ?, 1, ?, ?, NOW()) " +
            "ON CONFLICT (plan_id) DO UPDATE SET " +
            "request_hash = EXCLUDED.request_hash, " +
            "fail_count = t_classic_plan_geometry.fail_count + 1, " +
            "last_error = EXCLUDED.last_error, " +
            "next_retry_at = EXCLUDED.next_retry_at, " +
            "updated_at = NOW()";

    private static final String DETAIL_KEY_PREFIX = "classic_plan:detail:";
    private static final String DETAIL_KEY_PATTERN = DETAIL_KEY_PREFIX + "*";

    private static final String PAGE_KEY_PREFIX = "classic_plan:page:";
    private static final String PAGE_KEY_PATTERN = PAGE_KEY_PREFIX + "*";

    private static final String LAST_SYNC_KEY = "classic_plan:last_sync_at";

    private static final TypeReference<Map<String, Object>> MAP_TYPE = new TypeReference<Map<String, Object>>() {};

    private final JdbcTemplate jdbcTemplate;
    private final RedisTemplate<String, Object> redisTemplate;
    private final ObjectMapper objectMapper;
    private final ClassicPlanSyncProperties properties;
    private final RestTemplate restTemplate;

    @EventListener(ApplicationReadyEvent.class)
    public void onApplicationReady() {
        if (!properties.isEnabled()) {
            log.info("Classic plan sync is disabled on startup.");
            return;
        }
        syncClassicPlansToRedis();
    }

    @Scheduled(cron = "${wander.task.classic-plan-sync.cron:0 */5 * * * ?}")
    public void scheduledSyncClassicPlans() {
        if (!properties.isEnabled()) {
            return;
        }
        syncClassicPlansToRedis();
    }

    private void syncClassicPlansToRedis() {
        long start = System.currentTimeMillis();
        Duration ttl = Duration.ofSeconds(Math.max(60, properties.getTtlSeconds()));

        int generateAttempted = 0;
        int generateSucceeded = 0;
        int generateFailed = 0;
        int skippedByQuota = 0;
        int skippedByBackoff = 0;

        try {
            ensureGeometryTable();

            List<Map<String, Object>> rows = jdbcTemplate.queryForList(SQL_ALL_CLASSIC_PLANS);
            List<Map<String, Object>> items = new ArrayList<Map<String, Object>>();

            int maxGeneratePerRun = Math.max(0, properties.getMaxGeneratePerRun());
            Instant now = Instant.now();

            for (Map<String, Object> row : rows) {
                String planId = asString(row.get("id"));
                Map<String, Object> plan = parsePlanData(asString(row.get("plan_data")));

                String requestHash = buildGeometryRequestHash(plan);
                String storedHash = asString(row.get("geometry_request_hash"));
                Map<String, Object> storedGeometry = parseJsonMap(asString(row.get("geometry_data")), "geometry_data");

                boolean hashMatched = hasText(requestHash) && requestHash.equals(storedHash);
                boolean geometryReady = hasRouteGeometry(storedGeometry);
                boolean shouldGenerate = hasText(requestHash) && (!hashMatched || !geometryReady);

                Map<String, Object> selectedGeometry = (hashMatched && geometryReady) ? storedGeometry : null;

                if (shouldGenerate) {
                    if (maxGeneratePerRun <= 0 || generateAttempted >= maxGeneratePerRun) {
                        skippedByQuota++;
                    } else if (!isRetryAllowed(row.get("geometry_next_retry_at"), now)) {
                        skippedByBackoff++;
                    } else {
                        generateAttempted++;
                        try {
                            Map<String, Object> generatedGeometry = callPlanGenerate(planId, plan);
                            if (!hasRouteGeometry(generatedGeometry)) {
                                throw new IllegalStateException("/api/classic-plans/route-matrix returned no route geometry");
                            }

                            upsertGeometrySuccess(planId, requestHash, generatedGeometry, now);
                            selectedGeometry = generatedGeometry;
                            generateSucceeded++;
                        } catch (Exception e) {
                            generateFailed++;
                            markGeometryFailure(planId, requestHash, e.getMessage(), now);
                            log.warn("Geometry generate failed for classic plan id={}: {}", planId, e.getMessage());
                            // Keep stale geometry as fallback for rendering if available.
                            if (storedGeometry != null && hasRouteGeometry(storedGeometry)) {
                                selectedGeometry = storedGeometry;
                            }
                        }
                    }
                } else if (selectedGeometry == null && storedGeometry != null && hasRouteGeometry(storedGeometry)) {
                    selectedGeometry = storedGeometry;
                }

                Map<String, Object> mergedPlan = mergePlanWithGeometry(plan, selectedGeometry);
                Map<String, Object> vo = toClassicPlanVoMap(row, mergedPlan, selectedGeometry);
                items.add(vo);
            }

            syncDetailCache(items, ttl);
            syncPageCache(items, ttl);
            redisTemplate.opsForValue().set(LAST_SYNC_KEY, Instant.now().toString(), ttl);

            long costMs = System.currentTimeMillis() - start;
            log.info("Classic plan cache sync finished. total={}, pageSizes={}, ttl={}s, cost={}ms, " +
                            "generateAttempted={}, generateSucceeded={}, generateFailed={}, skippedByQuota={}, skippedByBackoff={}",
                    items.size(), normalizePageSizes(), ttl.getSeconds(), costMs,
                    generateAttempted, generateSucceeded, generateFailed, skippedByQuota, skippedByBackoff);
        } catch (DataAccessException e) {
            log.error("Classic plan cache sync failed when querying t_classic_plan", e);
        } catch (Exception e) {
            log.error("Classic plan cache sync failed", e);
        }
    }

    private void ensureGeometryTable() {
        jdbcTemplate.execute(SQL_CREATE_GEOMETRY_TABLE);
        jdbcTemplate.execute(SQL_CREATE_GEOMETRY_RETRY_INDEX);
    }

    private Map<String, Object> callPlanGenerate(String planId, Map<String, Object> plan) {
        if (plan == null) {
            throw new IllegalArgumentException("plan_data is null");
        }

        List<PlaceNode> places = extractOrderedPlaces(plan);
        if (places.size() < 2) {
            throw new IllegalArgumentException("Not enough places for plan generate, id=" + planId);
        }

        Map<String, Object> payload = new LinkedHashMap<String, Object>();
        List<Map<String, Object>> placePayload = new ArrayList<Map<String, Object>>();
        for (PlaceNode place : places) {
            Map<String, Object> item = new LinkedHashMap<String, Object>();
            item.put("id", place.id);
            item.put("name", place.name);
            item.put("latitude", place.lat);
            item.put("longitude", place.lon);
            placePayload.add(item);
        }
        payload.put("places", placePayload);

        String url = buildGenerateUrl();
        String responseJson = restTemplate.postForObject(url, payload, String.class);
        Map<String, Object> wrapper = parseJsonMap(responseJson, "plan_generate_response");
        if (wrapper == null) {
            throw new IllegalStateException("Empty /api/classic-plans/route-matrix response");
        }

        int code = asInt(wrapper.get("code"));
        Object successRaw = wrapper.get("success");
        boolean success = successRaw == null || Boolean.parseBoolean(String.valueOf(successRaw));
        if (!(success && (code == 0 || code == 200))) {
            String message = asString(wrapper.get("message"));
            throw new IllegalStateException("/api/classic-plans/route-matrix failed: code=" + code + ", message=" + message);
        }

        Map<String, Object> data = asMap(wrapper.get("data"));
        if (data == null) {
            throw new IllegalStateException("/api/classic-plans/route-matrix response missing data field");
        }
        if (asMapList(data.get("routes")).isEmpty()) {
            throw new IllegalStateException("/api/classic-plans/route-matrix response has empty routes");
        }
        return data;
    }

    private String buildGenerateUrl() {
        String baseUrl = safeTrim(properties.getPlanServerBaseUrl());
        String path = safeTrim(properties.getPlanGeneratePath());

        if (!hasText(baseUrl)) {
            baseUrl = "http://localhost:8083";
        }
        if (!hasText(path)) {
            path = "/api/classic-plans/route-matrix";
        }

        String normalizedBase = baseUrl.endsWith("/") ? baseUrl.substring(0, baseUrl.length() - 1) : baseUrl;
        String normalizedPath = path.startsWith("/") ? path : "/" + path;
        return normalizedBase + normalizedPath;
    }

    private void upsertGeometrySuccess(String planId, String requestHash, Map<String, Object> geometryData, Instant now) {
        String geometryJson;
        try {
            geometryJson = objectMapper.writeValueAsString(geometryData);
        } catch (Exception e) {
            throw new IllegalStateException("Failed to serialize geometry_data", e);
        }

        jdbcTemplate.update(SQL_UPSERT_GEOMETRY_SUCCESS,
                planId,
                requestHash,
                geometryJson,
                Timestamp.from(now));
    }

    private void markGeometryFailure(String planId, String requestHash, String errorMessage, Instant now) {
        int backoffMinutes = Math.max(1, properties.getRetryBackoffMinutes());
        Timestamp nextRetryAt = Timestamp.from(now.plus(Duration.ofMinutes(backoffMinutes)));
        String briefError = abbreviate(safeTrim(errorMessage), 500);

        jdbcTemplate.update(SQL_UPSERT_GEOMETRY_FAILURE,
                planId,
                requestHash,
                briefError,
                nextRetryAt);
    }

    private boolean isRetryAllowed(Object nextRetryRaw, Instant now) {
        Instant nextRetry = toInstant(nextRetryRaw);
        return nextRetry == null || !nextRetry.isAfter(now);
    }

    private String buildGeometryRequestHash(Map<String, Object> plan) {
        if (plan == null) {
            return null;
        }

        List<PlaceNode> orderedPlaces = extractOrderedPlaces(plan);
        if (orderedPlaces.size() < 2) {
            return null;
        }

        StringBuilder sb = new StringBuilder();
        for (PlaceNode place : orderedPlaces) {
            sb.append(place.id).append('|')
                    .append(place.name).append('|')
                    .append(formatCoordinate(place.lat)).append('|')
                    .append(formatCoordinate(place.lon)).append(';');
        }

        Integer days = inferPlanDays(plan);
        if (days != null) {
            sb.append("days=").append(days).append(';');
        }

        return md5Hex(sb.toString());
    }

    private Integer inferPlanDays(Map<String, Object> plan) {
        List<Map<String, Object>> daily = asMapList(plan == null ? null : plan.get("dailyItineraries"));
        if (daily.isEmpty()) {
            return null;
        }

        int maxDay = 0;
        for (Map<String, Object> item : daily) {
            maxDay = Math.max(maxDay, asInt(item.get("day")));
        }
        if (maxDay > 0) {
            return maxDay;
        }

        return daily.size();
    }

    private List<PlaceNode> extractOrderedPlaces(Map<String, Object> plan) {
        List<Map<String, Object>> locations = asMapList(plan == null ? null : plan.get("locations"));
        if (locations.isEmpty()) {
            return Collections.emptyList();
        }

        List<PlaceNode> places = new ArrayList<PlaceNode>();
        int fallbackOrder = 1;
        for (Map<String, Object> loc : locations) {
            String id = safeTrim(asString(loc.get("id")));
            String name = safeTrim(asString(loc.get("name")));
            Double lat = asNullableDouble(loc.get("latitude"));
            Double lon = asNullableDouble(loc.get("longitude"));

            if (!hasText(name) || lat == null || lon == null) {
                continue;
            }

            int order = asInt(loc.get("order"));
            if (order <= 0) {
                order = fallbackOrder;
            }
            fallbackOrder++;

            PlaceNode place = new PlaceNode();
            place.id = hasText(id) ? id : "loc_" + order;
            place.name = name;
            place.lat = lat;
            place.lon = lon;
            place.order = order;
            places.add(place);
        }

        places.sort((a, b) -> Integer.compare(a.order, b.order));
        return places;
    }

    private Map<String, Object> mergePlanWithGeometry(Map<String, Object> plan,
                                                      Map<String, Object> geometryData) {
        if (plan == null || geometryData == null) {
            return plan;
        }

        List<Map<String, Object>> generatedRoutes = asMapList(geometryData.get("routes"));
        if (generatedRoutes.isEmpty()) {
            return plan;
        }

        List<Map<String, Object>> locations = asMapList(plan.get("locations"));
        Map<String, String> idToName = new LinkedHashMap<String, String>();
        Map<String, String> nameToId = new LinkedHashMap<String, String>();
        Map<String, double[]> idToLonLat = new HashMap<String, double[]>();

        for (Map<String, Object> location : locations) {
            String id = safeTrim(asString(location.get("id")));
            String name = safeTrim(asString(location.get("name")));
            Double lat = asNullableDouble(location.get("latitude"));
            Double lon = asNullableDouble(location.get("longitude"));
            if (!hasText(id) || !hasText(name)) {
                continue;
            }
            idToName.put(id, name);
            if (!nameToId.containsKey(name)) {
                nameToId.put(name, id);
            }
            if (lat != null && lon != null) {
                idToLonLat.put(id, new double[]{lon, lat});
            }
        }

        Map<String, Map<String, Object>> generatedByIdPair = new HashMap<String, Map<String, Object>>();
        Map<String, Map<String, Object>> generatedByNamePair = new HashMap<String, Map<String, Object>>();
        for (Map<String, Object> route : generatedRoutes) {
            String fromId = safeTrim(asString(route.get("fromId")));
            String toId = safeTrim(asString(route.get("toId")));
            if (hasText(fromId) && hasText(toId)) {
                generatedByIdPair.put(buildIdPairKey(fromId, toId), route);
            }

            String fromName = safeTrim(asString(route.get("from")));
            String toName = safeTrim(asString(route.get("to")));
            if (hasText(fromName) && hasText(toName)) {
                generatedByNamePair.put(buildPairKey(fromName, toName), route);
            }
        }

        List<Map<String, Object>> planRoutes = asMapList(plan.get("routes"));

        if (planRoutes.isEmpty()) {
            List<Map<String, Object>> rebuilt = buildRoutesFromGenerated(generatedRoutes, nameToId, idToLonLat);
            if (!rebuilt.isEmpty()) {
                plan.put("routes", rebuilt);
            }
            return plan;
        }

        int matched = 0;
        for (Map<String, Object> route : planRoutes) {
            String fromId = safeTrim(asString(route.get("fromLocationId")));
            String toId = safeTrim(asString(route.get("toLocationId")));
            String fromName = idToName.get(fromId);
            String toName = idToName.get(toId);
            if (!hasText(fromId) || !hasText(toId)) {
                continue;
            }

            Map<String, Object> generated = generatedByIdPair.get(buildIdPairKey(fromId, toId));
            if (generated == null) {
                generated = generatedByIdPair.get(buildIdPairKey(toId, fromId));
            }
            if (generated == null && hasText(fromName) && hasText(toName)) {
                generated = generatedByNamePair.get(buildPairKey(fromName, toName));
            }
            if (generated == null && hasText(fromName) && hasText(toName)) {
                generated = generatedByNamePair.get(buildPairKey(toName, fromName));
            }
            if (generated == null) {
                continue;
            }

            matched++;
            applyGeneratedGeometry(route, generated, idToLonLat.get(fromId), idToLonLat.get(toId));
        }

        if (matched == 0) {
            List<Map<String, Object>> rebuilt = buildRoutesFromGenerated(generatedRoutes, nameToId, idToLonLat);
            if (!rebuilt.isEmpty()) {
                plan.put("routes", rebuilt);
            }
        } else {
            plan.put("routes", planRoutes);
        }

        return plan;
    }

    private List<Map<String, Object>> buildRoutesFromGenerated(List<Map<String, Object>> generatedRoutes,
                                                                Map<String, String> nameToId,
                                                                Map<String, double[]> idToLonLat) {
        List<Map<String, Object>> rebuilt = new ArrayList<Map<String, Object>>();

        int seq = 1;
        for (Map<String, Object> generated : generatedRoutes) {
            String fromId = safeTrim(asString(generated.get("fromId")));
            String toId = safeTrim(asString(generated.get("toId")));
            if (!hasText(fromId) || !hasText(toId)) {
                String fromName = safeTrim(asString(generated.get("from")));
                String toName = safeTrim(asString(generated.get("to")));
                fromId = nameToId.get(fromName);
                toId = nameToId.get(toName);
            }
            if (!hasText(fromId) || !hasText(toId)) {
                continue;
            }

            Map<String, Object> route = new LinkedHashMap<String, Object>();
            route.put("id", "route_auto_" + seq++);
            route.put("fromLocationId", fromId);
            route.put("toLocationId", toId);
            route.put("distance", round2(toDouble(generated.get("distance"))));
            route.put("duration", Math.max(0, (int) Math.round(toDouble(generated.get("duration")) * 60D)));

            applyGeneratedGeometry(route, generated, idToLonLat.get(fromId), idToLonLat.get(toId));
            rebuilt.add(route);
        }

        return rebuilt;
    }

    private void applyGeneratedGeometry(Map<String, Object> targetRoute,
                                        Map<String, Object> generatedRoute,
                                        double[] startLonLat,
                                        double[] endLonLat) {
        String geometry = safeTrim(asString(generatedRoute.get("geometry")));
        if (!hasText(geometry)) {
            return;
        }

        targetRoute.put("geometry", geometry);

        List<Map<String, Object>> decodedPoints = decodeGeometryPoints(geometry, startLonLat, endLonLat);
        if (decodedPoints.size() >= 2) {
            targetRoute.put("points", decodedPoints);
        }

        double generatedDistance = round2(toDouble(generatedRoute.get("distance")));
        if (generatedDistance > 0D) {
            targetRoute.put("distance", generatedDistance);
        }
        double generatedDurationHours = toDouble(generatedRoute.get("duration"));
        if (generatedDurationHours > 0D) {
            targetRoute.put("duration", Math.max(0, (int) Math.round(generatedDurationHours * 60D)));
        }
    }

    private List<Map<String, Object>> decodeGeometryPoints(String geometry,
                                                            double[] startLonLat,
                                                            double[] endLonLat) {
        if (!hasText(geometry)) {
            return Collections.emptyList();
        }

        List<double[]> p5 = decodePolyline(geometry, 5);
        List<double[]> p6 = decodePolyline(geometry, 6);

        List<double[]> selected;
        boolean p5Valid = isValidCoordinates(p5);
        boolean p6Valid = isValidCoordinates(p6);

        if (p5Valid && p6Valid) {
            if (startLonLat != null) {
                double score5 = endpointScore(p5, startLonLat, endLonLat);
                double score6 = endpointScore(p6, startLonLat, endLonLat);
                selected = score5 <= score6 ? p5 : p6;
            } else {
                selected = coordinateSpan(p5) >= coordinateSpan(p6) ? p5 : p6;
            }
        } else if (p5Valid) {
            selected = p5;
        } else if (p6Valid) {
            selected = p6;
        } else {
            return Collections.emptyList();
        }

        List<Map<String, Object>> points = new ArrayList<Map<String, Object>>();
        for (double[] lonLat : selected) {
            Map<String, Object> p = new LinkedHashMap<String, Object>();
            p.put("latitude", lonLat[1]);
            p.put("longitude", lonLat[0]);
            points.add(p);
        }
        return points;
    }

    private List<double[]> decodePolyline(String encoded, int precision) {
        List<double[]> points = new ArrayList<double[]>();
        if (!hasText(encoded)) {
            return points;
        }

        double factor = Math.pow(10D, precision);
        int index = 0;
        long lat = 0;
        long lon = 0;

        while (index < encoded.length()) {
            long[] latRes = decodePolylineValue(encoded, index);
            if (latRes == null) {
                return Collections.emptyList();
            }
            lat += latRes[0];
            index = (int) latRes[1];

            long[] lonRes = decodePolylineValue(encoded, index);
            if (lonRes == null) {
                return Collections.emptyList();
            }
            lon += lonRes[0];
            index = (int) lonRes[1];

            points.add(new double[]{lon / factor, lat / factor});
        }

        return points;
    }

    private long[] decodePolylineValue(String encoded, int startIndex) {
        long result = 0;
        int shift = 0;
        int index = startIndex;

        while (index < encoded.length()) {
            int b = encoded.charAt(index++) - 63;
            result |= (long) (b & 0x1f) << shift;
            shift += 5;
            if (b < 0x20) {
                long delta = ((result & 1) != 0) ? ~(result >> 1) : (result >> 1);
                return new long[]{delta, index};
            }
        }
        return null;
    }

    private boolean isValidCoordinates(List<double[]> points) {
        if (points == null || points.size() < 2) {
            return false;
        }
        for (double[] p : points) {
            if (p == null || p.length < 2) {
                return false;
            }
            if (Double.isNaN(p[0]) || Double.isNaN(p[1])) {
                return false;
            }
            if (Math.abs(p[0]) > 180D || Math.abs(p[1]) > 90D) {
                return false;
            }
        }
        return true;
    }

    private double endpointScore(List<double[]> points, double[] startLonLat, double[] endLonLat) {
        if (points == null || points.isEmpty()) {
            return Double.MAX_VALUE;
        }
        double[] first = points.get(0);
        double[] last = points.get(points.size() - 1);

        double score = distanceSquare(first, startLonLat);
        if (endLonLat != null) {
            score += distanceSquare(last, endLonLat);
        }
        return score;
    }

    private double coordinateSpan(List<double[]> points) {
        if (points == null || points.isEmpty()) {
            return 0D;
        }

        double minLon = points.get(0)[0];
        double maxLon = points.get(0)[0];
        double minLat = points.get(0)[1];
        double maxLat = points.get(0)[1];

        for (int i = 1; i < points.size(); i++) {
            double[] p = points.get(i);
            minLon = Math.min(minLon, p[0]);
            maxLon = Math.max(maxLon, p[0]);
            minLat = Math.min(minLat, p[1]);
            maxLat = Math.max(maxLat, p[1]);
        }

        return Math.abs(maxLon - minLon) + Math.abs(maxLat - minLat);
    }

    private double distanceSquare(double[] a, double[] b) {
        if (a == null || b == null || a.length < 2 || b.length < 2) {
            return Double.MAX_VALUE;
        }
        double dx = a[0] - b[0];
        double dy = a[1] - b[1];
        return dx * dx + dy * dy;
    }

    private boolean hasRouteGeometry(Map<String, Object> geometryData) {
        if (geometryData == null) {
            return false;
        }
        List<Map<String, Object>> routes = asMapList(geometryData.get("routes"));
        if (routes.isEmpty()) {
            return false;
        }

        for (Map<String, Object> route : routes) {
            if (hasText(asString(route.get("geometry")))) {
                return true;
            }
        }
        return false;
    }

    private void syncDetailCache(List<Map<String, Object>> items, Duration ttl) {
        Set<String> validKeys = new HashSet<String>();
        for (Map<String, Object> item : items) {
            String id = asString(item.get("id"));
            if (id == null || id.trim().isEmpty()) {
                continue;
            }
            String key = DETAIL_KEY_PREFIX + id;
            redisTemplate.opsForValue().set(key, item, ttl);
            validKeys.add(key);
        }

        Set<String> existingKeys = redisTemplate.keys(DETAIL_KEY_PATTERN);
        if (CollectionUtils.isEmpty(existingKeys)) {
            return;
        }

        Set<String> staleKeys = existingKeys.stream()
                .filter(key -> !validKeys.contains(key))
                .collect(Collectors.toSet());
        if (!staleKeys.isEmpty()) {
            redisTemplate.delete(staleKeys);
            log.info("Deleted stale classic plan detail cache keys: {}", staleKeys.size());
        }
    }

    private void syncPageCache(List<Map<String, Object>> items, Duration ttl) {
        Set<String> existingPageKeys = redisTemplate.keys(PAGE_KEY_PATTERN);
        if (!CollectionUtils.isEmpty(existingPageKeys)) {
            redisTemplate.delete(existingPageKeys);
        }

        long total = items.size();
        for (Integer pageSize : normalizePageSizes()) {
            int pageCount = total == 0 ? 1 : (int) Math.ceil((double) total / pageSize);
            for (int page = 1; page <= pageCount; page++) {
                int start = (page - 1) * pageSize;
                int end = (int) Math.min((long) start + pageSize, total);

                List<Map<String, Object>> pageItems;
                if (start >= end || start >= items.size()) {
                    pageItems = Collections.emptyList();
                } else {
                    pageItems = new ArrayList<Map<String, Object>>(items.subList(start, end));
                }

                Map<String, Object> pageResult = new LinkedHashMap<String, Object>();
                pageResult.put("items", pageItems);
                pageResult.put("total", total);
                pageResult.put("page", page);
                pageResult.put("pageSize", pageSize);
                pageResult.put("hasMore", ((long) page * pageSize) < total);

                String pageKey = PAGE_KEY_PREFIX + page + ":" + pageSize;
                redisTemplate.opsForValue().set(pageKey, pageResult, ttl);
            }
        }
    }

    private List<Integer> normalizePageSizes() {
        if (CollectionUtils.isEmpty(properties.getPageSizes())) {
            return Collections.singletonList(10);
        }

        List<Integer> pageSizes = properties.getPageSizes().stream()
                .filter(Objects::nonNull)
                .filter(size -> size > 0)
                .distinct()
                .sorted()
                .collect(Collectors.toList());

        return pageSizes.isEmpty() ? Collections.singletonList(10) : pageSizes;
    }

    private Map<String, Object> toClassicPlanVoMap(Map<String, Object> row,
                                                    Map<String, Object> mergedPlan,
                                                    Map<String, Object> selectedGeometry) {
        Map<String, Object> vo = new LinkedHashMap<String, Object>();
        vo.put("id", asString(row.get("id")));
        vo.put("title", asString(row.get("title")));
        vo.put("description", asString(row.get("description")));
        vo.put("coverImage", asString(row.get("cover_image")));
        vo.put("viewCount", asInt(row.get("view_count")));
        vo.put("likeCount", asInt(row.get("like_count")));
        vo.put("createdAt", toIsoDateTime(row.get("created_at")));
        vo.put("plan", mergedPlan);

        // Diagnostic fields for cache consumers/observability.
        vo.put("geometryReady", hasRouteGeometry(selectedGeometry));
        vo.put("geometryGeneratedAt", toIsoDateTime(row.get("geometry_generated_at")));
        vo.put("geometryFailCount", asInt(row.get("geometry_fail_count")));
        return vo;
    }

    private Map<String, Object> parsePlanData(String planDataJson) {
        return parseJsonMap(planDataJson, "plan_data");
    }

    private Map<String, Object> parseJsonMap(String json, String fieldName) {
        if (json == null || json.trim().isEmpty()) {
            return null;
        }
        try {
            return objectMapper.readValue(json, MAP_TYPE);
        } catch (Exception e) {
            log.warn("Failed to parse {} JSON, keeping as null. error={}", fieldName, e.getMessage());
            return null;
        }
    }

    private String toIsoDateTime(Object value) {
        if (value == null) {
            return null;
        }
        if (value instanceof OffsetDateTime) {
            return value.toString();
        }
        if (value instanceof ZonedDateTime) {
            return ((ZonedDateTime) value).toOffsetDateTime().toString();
        }
        if (value instanceof Instant) {
            return value.toString();
        }
        if (value instanceof Timestamp) {
            return ((Timestamp) value).toInstant().toString();
        }
        return String.valueOf(value);
    }

    private Instant toInstant(Object value) {
        if (value == null) {
            return null;
        }
        if (value instanceof Instant) {
            return (Instant) value;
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
        try {
            return Instant.parse(String.valueOf(value));
        } catch (Exception e) {
            return null;
        }
    }

    @SuppressWarnings("unchecked")
    private Map<String, Object> asMap(Object value) {
        if (value instanceof Map) {
            return (Map<String, Object>) value;
        }
        return null;
    }

    @SuppressWarnings("unchecked")
    private List<Map<String, Object>> asMapList(Object value) {
        if (!(value instanceof List)) {
            return new ArrayList<Map<String, Object>>();
        }
        List<Map<String, Object>> list = new ArrayList<Map<String, Object>>();
        for (Object item : (List<?>) value) {
            if (item instanceof Map) {
                list.add((Map<String, Object>) item);
            }
        }
        return list;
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

    private double toDouble(Object value) {
        if (value == null) {
            return 0D;
        }
        if (value instanceof Number) {
            return ((Number) value).doubleValue();
        }
        try {
            return Double.parseDouble(String.valueOf(value));
        } catch (NumberFormatException e) {
            return 0D;
        }
    }

    private Double asNullableDouble(Object value) {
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

    private String asString(Object value) {
        return value == null ? null : String.valueOf(value);
    }

    private boolean hasText(String value) {
        return value != null && !value.trim().isEmpty();
    }

    private String safeTrim(String value) {
        return value == null ? null : value.trim();
    }

    private String buildPairKey(String from, String to) {
        return (safeTrim(from) + "->" + safeTrim(to)).toLowerCase(Locale.ROOT);
    }

    private String buildIdPairKey(String fromId, String toId) {
        return safeTrim(fromId) + "->" + safeTrim(toId);
    }

    private String formatCoordinate(Double value) {
        if (value == null) {
            return "";
        }
        return String.format(Locale.ROOT, "%.6f", value);
    }

    private String md5Hex(String input) {
        if (!hasText(input)) {
            return null;
        }
        try {
            MessageDigest md = MessageDigest.getInstance("MD5");
            byte[] digest = md.digest(input.getBytes("UTF-8"));
            StringBuilder sb = new StringBuilder();
            for (byte b : digest) {
                sb.append(String.format("%02x", b));
            }
            return sb.toString();
        } catch (Exception e) {
            throw new IllegalStateException("Failed to build MD5", e);
        }
    }

    private double round2(double value) {
        return Math.round(value * 100D) / 100D;
    }

    private String abbreviate(String text, int maxLen) {
        if (text == null || text.length() <= maxLen) {
            return text;
        }
        return text.substring(0, maxLen);
    }

    private static class PlaceNode {
        private String id;
        private String name;
        private double lat;
        private double lon;
        private int order;
    }
}
