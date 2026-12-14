package cn.wym.wander.plan.service;

import cn.wym.wander.plan.config.PlanProperties;
import cn.wym.wander.plan.dto.classic.ClassicPlanVO;
import cn.wym.wander.plan.dto.classic.DailyItineraryVO;
import cn.wym.wander.plan.dto.classic.GenerateClassicPlanRequest;
import cn.wym.wander.plan.dto.classic.LocationVO;
import cn.wym.wander.plan.dto.classic.RouteVO;
import cn.wym.wander.plan.dto.classic.TravelPlanDetail;
import cn.wym.wander.plan.entity.ClassicPlan;
import cn.wym.wander.plan.exception.BusinessException;
import cn.wym.wander.plan.mapper.ClassicPlanMapper;
import cn.wym.wander.plan.support.RouteTypeSupport;
import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.Data;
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

import java.text.Normalizer;
import java.time.Duration;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.UUID;
import java.util.regex.Pattern;

@Slf4j
@Service
public class ClassicPlanGenerateService {

    private static final String CACHE_DETAIL_PREFIX = "classic_plan:detail:";
    private static final String CACHE_PAGE_PATTERN  = "classic_plan:page:*";
    private static final String CACHE_SEARCH_PATTERN = "classic_plan:search:*";
    private static final int SHORT_ID_LENGTH = 8;
    private static final int MAX_REGION_CODE_LENGTH = 40;
    private static final Pattern REGION_SEPARATOR_PATTERN = Pattern.compile("[\\s\\-./,，、；;:：·()（）\\[\\]【】{}]+");
    private static final Pattern INVALID_REGION_CHAR_PATTERN =
            Pattern.compile("[^\\p{IsAlphabetic}\\p{IsDigit}\\p{IsIdeographic}_]+");
    private static final Pattern MULTI_UNDERSCORE_PATTERN = Pattern.compile("_+");

    private final ClassicPlanMapper classicPlanMapper;
    private final RedisTemplate<String, Object> redisTemplate;
    private final ObjectMapper objectMapper;
    private final PlanProperties planProperties;
    private final RestTemplate llmTemplate;

    @Autowired
    public ClassicPlanGenerateService(ClassicPlanMapper classicPlanMapper,
                                      RedisTemplate<String, Object> redisTemplate,
                                      ObjectMapper objectMapper,
                                      PlanProperties planProperties,
                                      @Qualifier("llmTemplate") RestTemplate llmTemplate) {
        this.classicPlanMapper = classicPlanMapper;
        this.redisTemplate = redisTemplate;
        this.objectMapper = objectMapper;
        this.planProperties = planProperties;
        this.llmTemplate = llmTemplate;
    }

    // -----------------------------------------------------------------------
    // Public API
    // -----------------------------------------------------------------------

    /**
     * 调用大模型生成指定地点、天数的路线计划，保存到数据库并缓存到 Redis。
     *
     * @param request  包含 place（地名）、days（天数）、travelMode（出行风格）
     * @return 完整的 ClassicPlanVO
     */
    public ClassicPlanVO generate(GenerateClassicPlanRequest request) {
        PlanProperties.Llm llmCfg = planProperties.getLlm();

        // 1. 构建 prompt
        String prompt = buildPrompt(request.getPlace(), request.getDays(), request.getTravelMode());
        log.info("Calling LLM for place={} days={}", request.getPlace(), request.getDays());

        // 2. 调用 LLM
        String rawJson = callLlm(llmCfg, prompt);
        log.debug("LLM raw response: {}", rawJson);

        // 3. 解析 JSON → LlmPlanResponse
        LlmPlanResponse llmPlan = parseLlmResponse(rawJson);

        // 4. 构建 ClassicPlanVO
        String now = OffsetDateTime.now(ZoneOffset.UTC)
                .format(DateTimeFormatter.ofPattern("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"));
        GeneratedIds generatedIds = buildGeneratedIds(request.getPlace(), request.getDays());
        String planId = generatedIds.planId;
        String cpId = generatedIds.classicPlanId;

        TravelPlanDetail planDetail = new TravelPlanDetail();
        planDetail.setId(planId);
        planDetail.setTitle(llmPlan.getTitle());
        planDetail.setUserId("system");
        planDetail.setLocations(llmPlan.getLocations() != null ? llmPlan.getLocations() : new ArrayList<>());
        planDetail.setRoutes(llmPlan.getRoutes() != null ? llmPlan.getRoutes() : new ArrayList<>());
        planDetail.setDailyItineraries(llmPlan.getDailyItineraries() != null
                ? llmPlan.getDailyItineraries() : new ArrayList<>());
        planDetail.setRouteType(RouteTypeSupport.inferClassic(planDetail));
        planDetail.setTravelMode(request.getTravelMode());
        planDetail.setCoverImage("");
        planDetail.setCreatedAt(now);
        planDetail.setUpdatedAt(now);

        ClassicPlanVO vo = new ClassicPlanVO();
        vo.setId(cpId);
        vo.setTitle(llmPlan.getTitle());
        vo.setDescription(llmPlan.getDescription() != null ? llmPlan.getDescription() : "");
        vo.setCoverImage("");
        vo.setViewCount(0);
        vo.setLikeCount(0);
        vo.setCreatedAt(now);
        vo.setPlan(planDetail);

        // 5. 序列化 planDetail → JSON → 保存到数据库
        String planDataJson;
        try {
            planDataJson = objectMapper.writeValueAsString(planDetail);
        } catch (JsonProcessingException e) {
            throw new BusinessException(500, "Failed to serialize plan data: " + e.getMessage());
        }

        ClassicPlan entity = new ClassicPlan();
        entity.setId(cpId);
        entity.setTitle(vo.getTitle());
        entity.setDescription(vo.getDescription());
        entity.setCoverImage(vo.getCoverImage());
        entity.setViewCount(0);
        entity.setLikeCount(0);
        entity.setPlanData(planDataJson);
        entity.setCreatedAt(OffsetDateTime.now(ZoneOffset.UTC));
        classicPlanMapper.insert(entity);
        log.info("Saved classic plan id={} title={}", cpId, vo.getTitle());

        // 6. 缓存详情；同时清除列表页和搜索缓存（避免旧缓存）
        Duration ttl = Duration.ofSeconds(planProperties.getCache().getTtlSeconds());
        redisTemplate.opsForValue().set(CACHE_DETAIL_PREFIX + cpId, vo, ttl);
        evictPageCache();
        evictSearchCache();

        return vo;
    }

    // -----------------------------------------------------------------------
    // LLM call
    // -----------------------------------------------------------------------

    private String callLlm(PlanProperties.Llm cfg, String userPrompt) {
        HttpHeaders headers = new HttpHeaders();
        headers.setContentType(MediaType.APPLICATION_JSON);
        headers.setBearerAuth(cfg.getApiKey());

        Map<String, Object> message = new LinkedHashMap<>();
        message.put("role", "user");
        message.put("content", userPrompt);

        Map<String, Object> body = new LinkedHashMap<>();
        body.put("model", cfg.getModel());
        body.put("messages", Collections.singletonList(message));
        body.put("max_tokens", cfg.getMaxTokens());
        body.put("temperature", 0.7);

        HttpEntity<Map<String, Object>> entity = new HttpEntity<>(body, headers);

        try {
            @SuppressWarnings("unchecked")
            Map<String, Object> response = llmTemplate.postForObject(
                    "/v1/chat/completions", entity, Map.class);
            if (response == null) {
                throw new BusinessException(502, "LLM returned empty response");
            }
            @SuppressWarnings("unchecked")
            List<Map<String, Object>> choices = (List<Map<String, Object>>) response.get("choices");
            if (choices == null || choices.isEmpty()) {
                throw new BusinessException(502, "LLM returned no choices");
            }
            @SuppressWarnings("unchecked")
            Map<String, Object> msg = (Map<String, Object>) choices.get(0).get("message");
            return (String) msg.get("content");
        } catch (BusinessException e) {
            throw e;
        } catch (Exception e) {
            log.error("LLM API call failed", e);
            throw new BusinessException(502, "LLM API call failed: " + e.getMessage());
        }
    }

    // -----------------------------------------------------------------------
    // Prompt builder
    // -----------------------------------------------------------------------

    private String buildPrompt(String place, int days, String travelMode) {
        return "你是一个专业旅游规划师。请为「" + place + "」生成一份 " + days
                + " 天的旅游路线，出行风格为「" + travelMode + "」。\n\n"
                + "要求：\n"
                + "1. 严格按照下列 JSON 格式返回，不要输出任何额外文字。\n"
                + "2. locations 包含所有景点，每个景点的 latitude/longitude 必须是真实准确的 WGS-84 经纬度。\n"
                + "3. routes 必须包含所有相邻景点之间的路线。distance 单位为公里，duration 单位为分钟；\n"
                + "   points 数组必须包含起点和终点坐标（可按直线简化）。\n"
                + "4. dailyItineraries 按天分配景点：\n"
                + "   - locationIds 列出当天所有景点 id（与 locations 中的 id 对应）。\n"
                + "   - routeIds 列出当天相邻景点之间对应的路线 id（与 routes 中的 id 对应），\n"
                + "     同一天有 N 个景点则应有 N-1 条路线，不能为空数组。\n"
                + "   - totalDuration 单位为分钟，包含游览时间和交通时间之和。\n"
                + "5. id 命名规范：景点使用 loc_1、loc_2…；路线使用 route_<from>_<to>，例如 route_1_2。\n\n"
                + "以下是一个包含 2 个景点的单天示例（请仿照此格式，用真实数据填写）：\n"
                + "{\n"
                + "  \"title\": \"" + place + days + "日游\",\n"
                + "  \"description\": \"一句话介绍\",\n"
                + "  \"locations\": [\n"
                + "    {\"id\":\"loc_1\",\"name\":\"景点A\",\"latitude\":31.23,\"longitude\":121.47,"
                + "\"isDeleted\":false,\"order\":1},\n"
                + "    {\"id\":\"loc_2\",\"name\":\"景点B\",\"latitude\":31.24,\"longitude\":121.48,"
                + "\"isDeleted\":false,\"order\":2}\n"
                + "  ],\n"
                + "  \"routes\": [\n"
                + "    {\"id\":\"route_1_2\",\"fromLocationId\":\"loc_1\",\"toLocationId\":\"loc_2\","
                + "\"distance\":1.5,\"duration\":10,\"points\":["
                + "{\"latitude\":31.23,\"longitude\":121.47},{\"latitude\":31.24,\"longitude\":121.48}]}\n"
                + "  ],\n"
                + "  \"dailyItineraries\": [\n"
                + "    {\"day\":1,\"locationIds\":[\"loc_1\",\"loc_2\"],\"routeIds\":[\"route_1_2\"],"
                + "\"totalDuration\":180}\n"
                + "  ]\n"
                + "}\n\n"
                + "注意：routes 和 dailyItineraries[].routeIds 必须完整填写，不允许为空数组（除非当天只有 1 个景点）。";
    }

    // -----------------------------------------------------------------------
    // JSON parsing (handles markdown code fences)
    // -----------------------------------------------------------------------

    private LlmPlanResponse parseLlmResponse(String raw) {
        String json = extractJson(raw);
        try {
            return objectMapper.readValue(json, LlmPlanResponse.class);
        } catch (JsonProcessingException e) {
            log.error("Failed to parse LLM response as JSON:\n{}", json);
            throw new BusinessException(502, "LLM returned invalid JSON: " + e.getMessage());
        }
    }

    /** Strip leading/trailing markdown code fences (```json ... ```) if present. */
    private String extractJson(String raw) {
        if (raw == null) return "{}";
        String trimmed = raw.trim();
        if (trimmed.startsWith("```")) {
            int firstNewLine = trimmed.indexOf('\n');
            int lastFence    = trimmed.lastIndexOf("```");
            if (firstNewLine > 0 && lastFence > firstNewLine) {
                return trimmed.substring(firstNewLine + 1, lastFence).trim();
            }
        }
        return trimmed;
    }

    // -----------------------------------------------------------------------
    // Cache helpers
    // -----------------------------------------------------------------------

    private void evictPageCache() {
        try {
            java.util.Set<String> keys = redisTemplate.keys(CACHE_PAGE_PATTERN);
            if (keys != null && !keys.isEmpty()) {
                redisTemplate.delete(keys);
                log.debug("Evicted {} classic plan page cache entries", keys.size());
            }
        } catch (Exception e) {
            log.warn("Failed to evict page cache: {}", e.getMessage());
        }
    }

    private void evictSearchCache() {
        try {
            java.util.Set<String> keys = redisTemplate.keys(CACHE_SEARCH_PATTERN);
            if (keys != null && !keys.isEmpty()) {
                redisTemplate.delete(keys);
                log.debug("Evicted {} classic plan search cache entries", keys.size());
            }
        } catch (Exception e) {
            log.warn("Failed to evict search cache: {}", e.getMessage());
        }
    }

    // -----------------------------------------------------------------------
    // Helpers
    // -----------------------------------------------------------------------

    private GeneratedIds buildGeneratedIds(String place, int days) {
        String regionCode = buildRegionCode(place);
        for (int i = 0; i < 5; i++) {
            String shortId = shortUuid(SHORT_ID_LENGTH);
            String classicPlanId = buildPlanId("cp", regionCode, days, shortId);
            if (classicPlanMapper.selectById(classicPlanId) != null) {
                continue;
            }
            return new GeneratedIds(classicPlanId, buildPlanId("tp", regionCode, days, shortId));
        }
        throw new BusinessException(500, "Failed to allocate a unique classic plan id");
    }

    private String buildPlanId(String prefix, String regionCode, int days, String shortId) {
        return prefix + "_" + regionCode + "_" + days + "d_" + shortId;
    }

    private String buildRegionCode(String place) {
        String normalized = Normalizer.normalize(place == null ? "" : place, Normalizer.Form.NFKC)
                .trim()
                .toLowerCase(Locale.ROOT);
        normalized = REGION_SEPARATOR_PATTERN.matcher(normalized).replaceAll("_");
        normalized = INVALID_REGION_CHAR_PATTERN.matcher(normalized).replaceAll("");
        normalized = MULTI_UNDERSCORE_PATTERN.matcher(normalized).replaceAll("_");
        normalized = trimUnderscores(normalized);
        if (!StringUtils.hasText(normalized)) {
            return "region";
        }
        return normalized.length() <= MAX_REGION_CODE_LENGTH
                ? normalized
                : trimUnderscores(normalized.substring(0, MAX_REGION_CODE_LENGTH));
    }

    private String trimUnderscores(String value) {
        int start = 0;
        int end = value.length();
        while (start < end && value.charAt(start) == '_') {
            start++;
        }
        while (end > start && value.charAt(end - 1) == '_') {
            end--;
        }
        return value.substring(start, end);
    }

    private static String shortUuid(int length) {
        String value = UUID.randomUUID().toString().replace("-", "");
        return value.substring(0, Math.min(length, value.length()));
    }

    private static final class GeneratedIds {
        private final String classicPlanId;
        private final String planId;

        private GeneratedIds(String classicPlanId, String planId) {
            this.classicPlanId = classicPlanId;
            this.planId = planId;
        }
    }

    // -----------------------------------------------------------------------
    // Internal DTO for LLM response deserialization
    // -----------------------------------------------------------------------

    @Data
    @JsonIgnoreProperties(ignoreUnknown = true)
    public static class LlmPlanResponse {
        private String title;
        private String description;
        private String travelMode;
        private List<LocationVO> locations;
        private List<RouteVO> routes;
        private List<DailyItineraryVO> dailyItineraries;
    }
}
