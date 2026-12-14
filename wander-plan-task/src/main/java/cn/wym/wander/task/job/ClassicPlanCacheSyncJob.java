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

import java.sql.Timestamp;
import java.time.Duration;
import java.time.Instant;
import java.time.OffsetDateTime;
import java.time.ZonedDateTime;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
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
            "cp.plan_data::text AS plan_data, cp.created_at " +
            "FROM t_classic_plan cp " +
            "ORDER BY cp.created_at DESC";

    private static final String DETAIL_KEY_PREFIX = "classic_plan:detail:";
    private static final String DETAIL_KEY_PATTERN = DETAIL_KEY_PREFIX + "*";

    private static final String PAGE_KEY_PREFIX = "classic_plan:page:";
    private static final String PAGE_KEY_PATTERN = PAGE_KEY_PREFIX + "*";

    private static final String LAST_SYNC_KEY = "classic_plan:last_sync_at";

    private static final TypeReference<Map<String, Object>> MAP_TYPE =
            new TypeReference<Map<String, Object>>() {};

    private final JdbcTemplate jdbcTemplate;
    private final RedisTemplate<String, Object> redisTemplate;
    private final ObjectMapper objectMapper;
    private final ClassicPlanSyncProperties properties;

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

        try {
            List<Map<String, Object>> rows = jdbcTemplate.queryForList(SQL_ALL_CLASSIC_PLANS);
            List<Map<String, Object>> detailItems = new ArrayList<Map<String, Object>>();
            List<Map<String, Object>> pageItems = new ArrayList<Map<String, Object>>();

            for (Map<String, Object> row : rows) {
                Map<String, Object> plan = parsePlanData(asString(row.get("plan_data")));
                detailItems.add(toClassicPlanVoMap(row, sanitizePlanForDetailCache(plan)));
                pageItems.add(toClassicPlanVoMap(row, sanitizePlanForPageCache(plan)));
            }

            syncDetailCache(detailItems, ttl);
            syncPageCache(pageItems, ttl);
            redisTemplate.opsForValue().set(LAST_SYNC_KEY, Instant.now().toString(), ttl);

            long costMs = System.currentTimeMillis() - start;
            log.info("Classic plan cache sync finished. total={}, pageSizes={}, ttl={}s, cost={}ms, routeGeneration=disabled",
                    detailItems.size(), normalizePageSizes(), ttl.getSeconds(), costMs);
        } catch (DataAccessException e) {
            log.error("Classic plan cache sync failed when querying t_classic_plan", e);
        } catch (Exception e) {
            log.error("Classic plan cache sync failed", e);
        }
    }

    private Map<String, Object> sanitizePlanForDetailCache(Map<String, Object> plan) {
        if (plan == null) {
            return null;
        }
        return new LinkedHashMap<String, Object>(plan);
    }

    private Map<String, Object> sanitizePlanForPageCache(Map<String, Object> plan) {
        if (plan == null) {
            return null;
        }

        Map<String, Object> sanitized = new LinkedHashMap<String, Object>(plan);
        sanitized.remove("routeRevision");
        sanitized.remove("overviewGeometry");
        sanitized.remove("orderedPlaceIds");
        sanitized.remove("routeDescription");
        sanitized.put("routes", new ArrayList<Object>());
        return sanitized;
    }

    private void syncDetailCache(List<Map<String, Object>> items, Duration ttl) {
        Set<String> validKeys = items.stream()
                .map(item -> safeTrim(asString(item.get("id"))))
                .filter(this::hasText)
                .map(id -> DETAIL_KEY_PREFIX + id)
                .collect(Collectors.toSet());

        for (Map<String, Object> item : items) {
            String id = safeTrim(asString(item.get("id")));
            if (!hasText(id)) {
                continue;
            }
            redisTemplate.opsForValue().set(DETAIL_KEY_PREFIX + id, item, ttl);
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

                redisTemplate.opsForValue().set(
                        PAGE_KEY_PREFIX + page + ":" + pageSize,
                        pageResult,
                        ttl
                );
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

    private Map<String, Object> toClassicPlanVoMap(Map<String, Object> row, Map<String, Object> plan) {
        Map<String, Object> vo = new LinkedHashMap<String, Object>();
        vo.put("id", asString(row.get("id")));
        vo.put("title", asString(row.get("title")));
        vo.put("description", asString(row.get("description")));
        vo.put("coverImage", asString(row.get("cover_image")));
        vo.put("viewCount", asInt(row.get("view_count")));
        vo.put("likeCount", asInt(row.get("like_count")));
        vo.put("createdAt", toIsoDateTime(row.get("created_at")));
        vo.put("plan", plan);
        return vo;
    }

    private Map<String, Object> parsePlanData(String planDataJson) {
        if (!hasText(planDataJson)) {
            return null;
        }
        try {
            return objectMapper.readValue(planDataJson, MAP_TYPE);
        } catch (Exception e) {
            log.warn("Failed to parse plan_data JSON, keeping as null. error={}", e.getMessage());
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

    private String asString(Object value) {
        return value == null ? null : String.valueOf(value);
    }

    private boolean hasText(String value) {
        return value != null && !value.trim().isEmpty();
    }

    private String safeTrim(String value) {
        return value == null ? null : value.trim();
    }
}
