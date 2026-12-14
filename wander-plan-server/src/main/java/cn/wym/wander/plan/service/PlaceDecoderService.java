package cn.wym.wander.plan.service;

import cn.wym.wander.plan.config.PlanProperties;
import cn.wym.wander.plan.entity.PlaceDecoder;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;
import org.springframework.web.client.RestTemplate;

import java.time.Duration;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * 地名编解码 Service。
 * 查询顺序：Redis 缓存 → Photon 地理编码服务。
 * 过滤规则：只保留 Photon 返回的 properties.name（最细粒度地名），不带 city/state/country 等上级行政区划。
 */
@Slf4j
@Service
public class PlaceDecoderService {

    private static final String CACHE_PREFIX = "place_decoder:";
    private static final int MAX_NAME_LENGTH = 20;

    private final RestTemplate photonTemplate;
    private final RedisTemplate<String, Object> redisTemplate;
    private final ObjectMapper objectMapper;
    private final PlanProperties properties;

    @Autowired
    public PlaceDecoderService(@Qualifier("photonTemplate") RestTemplate photonTemplate,
                               RedisTemplate<String, Object> redisTemplate,
                               ObjectMapper objectMapper,
                               PlanProperties properties) {
        this.photonTemplate = photonTemplate;
        this.redisTemplate = redisTemplate;
        this.objectMapper = objectMapper;
        this.properties = properties;
    }

    /**
     * 批量编解码地名，并打印汇总日志。
     *
     * @return 以输入地名为 key、PlaceDecoder 为 value 的有序 Map；编解码失败的地名不包含在结果中。
     */
    public Map<String, PlaceDecoder> decodeBatch(List<String> names) {
        log.info("[PlaceDecoder] 开始批量编解码，共收到 {} 个地名: {}", names.size(), names);
        Map<String, PlaceDecoder> result = new LinkedHashMap<>();
        for (String name : names) {
            PlaceDecoder pd = decode(name);
            if (pd != null) {
                result.put(name, pd);
            }
        }
        log.info("[PlaceDecoder] 批量编解码完成：输入 {} 个地名，成功从 Photon 获取坐标 {} 个，失败/跳过 {} 个",
                names.size(), result.size(), names.size() - result.size());
        return result;
    }

    /**
     * 根据地名查询编解码数据。
     * 返回 null 表示编解码失败（调用方应跳过该地名）。
     */
    public PlaceDecoder decode(String name) {
        if (!StringUtils.hasText(name)) {
            return null;
        }
        String trimmed = name.trim();
        if (trimmed.length() > MAX_NAME_LENGTH) {
            log.debug("Place name too long ({}), skipping: '{}'", trimmed.length(), trimmed);
            return null;
        }

        // Redis 缓存
        String cacheKey = CACHE_PREFIX + trimmed;
        Duration ttl = Duration.ofSeconds(properties.getCache().getTtlSeconds());
        Object cached = redisTemplate.opsForValue().get(cacheKey);
        if (cached != null) {
            log.debug("PlaceDecoder cache hit for '{}'", trimmed);
            redisTemplate.expire(cacheKey, ttl);
            return objectMapper.convertValue(cached, PlaceDecoder.class);
        }

        // Photon 地理编码
        List<PlaceDecoder> hits = queryFromPhoton(trimmed, 1);
        PlaceDecoder result = hits.isEmpty() ? null : hits.get(0);
        if (result == null) {
            log.debug("Photon returned no result for '{}'", trimmed);
            return null;
        }

        // 写入缓存
        redisTemplate.opsForValue().set(cacheKey, result, ttl);
        log.debug("Cached PlaceDecoder for '{}': lon={}, lat={}", trimmed, result.getLon(), result.getLat());
        return result;
    }

    /**
     * 多候选地名搜索（用于前端添加地点时展示多个候选项）。
     */
    public List<PlaceDecoder> search(String name, int limit) {
        if (!StringUtils.hasText(name)) {
            return Collections.emptyList();
        }
        String trimmed = name.trim();
        if (trimmed.length() > MAX_NAME_LENGTH) {
            log.debug("Place name too long ({}), skipping search: '{}'", trimmed.length(), trimmed);
            return Collections.emptyList();
        }
        int safeLimit = Math.max(1, Math.min(limit, 20));
        return queryFromPhoton(trimmed, safeLimit);
    }

    /**
     * 调用 Photon，返回最细粒度地名及其坐标。
     * 过滤规则：取 features[0].properties.name，忽略 city/state/district/country 等行政区划字段。
     */
    @SuppressWarnings("unchecked")
    private List<PlaceDecoder> queryFromPhoton(String name, int limit) {
        try {
            int safeLimit = Math.max(1, Math.min(limit, 20));
            String responseStr = photonTemplate.getForObject("/api?q={q}&limit={limit}", String.class, name, safeLimit);

            Map<String, Object> geoJson = objectMapper.readValue(
                    responseStr, new TypeReference<Map<String, Object>>() {});
            List<Map<String, Object>> features = (List<Map<String, Object>>) geoJson.get("features");
            if (features == null || features.isEmpty()) {
                return Collections.emptyList();
            }

            List<PlaceDecoder> result = new ArrayList<>();
            Set<Long> seenOsm = new LinkedHashSet<>();
            for (Map<String, Object> feature : features) {
                Map<String, Object> geometry = (Map<String, Object>) feature.get("geometry");
                Map<String, Object> props = (Map<String, Object>) feature.get("properties");
                if (geometry == null || props == null) continue;
                List<Double> coordinates = (List<Double>) geometry.get("coordinates");
                if (coordinates == null || coordinates.size() < 2) continue;

                // 只保留最细粒度地名，就是 properties.name
                String stdName = (String) props.get("name");
                if (!StringUtils.hasText(stdName)) continue;

                PlaceDecoder pd = new PlaceDecoder();
                pd.setName(stdName);
                pd.setLon(coordinates.get(0));
                pd.setLat(coordinates.get(1));

                Object osmId = props.get("osm_id");
                Long normOsmId = null;
                if (osmId != null) {
                    try {
                        normOsmId = Long.valueOf(String.valueOf(osmId));
                    } catch (Exception ignored) {
                        normOsmId = null;
                    }
                }
                if (normOsmId != null) {
                    if (!seenOsm.add(normOsmId)) continue;
                    pd.setOsmId(normOsmId);
                }

                pd.setAmenity(asText(props.get("amenity")));
                pd.setTourism(asText(props.get("tourism")));
                pd.setShop(asText(props.get("shop")));
                pd.setHighway(asText(props.get("highway")));
                pd.setPlace(composeDetailAddress(props));
                result.add(pd);
                if (result.size() >= safeLimit) break;
            }
            if (!result.isEmpty()) {
                PlaceDecoder first = result.get(0);
                log.info("Photon geocode: '{}' -> name='{}', lon={}, lat={}, hits={}",
                        name, first.getName(), first.getLon(), first.getLat(), result.size());
            }
            return result;
        } catch (Exception e) {
            log.error("Photon request failed", e);
            return Collections.emptyList();
        }
    }

    private String asText(Object value) {
        if (value == null) return null;
        String text = String.valueOf(value).trim();
        return text.isEmpty() ? null : text;
    }

    @SuppressWarnings("unchecked")
    private String composeDetailAddress(Map<String, Object> props) {
        List<String> parts = new ArrayList<>();
        String[] keys = {
                "housenumber", "street", "district", "city", "state", "country"
        };
        for (String key : keys) {
            String text = asText(props.get(key));
            if (StringUtils.hasText(text)) {
                parts.add(text);
            }
        }
        if (parts.isEmpty()) {
            String osmValue = asText(props.get("osm_value"));
            if (StringUtils.hasText(osmValue)) {
                parts.add(osmValue);
            }
        }
        return parts.isEmpty() ? null : String.join(" · ", parts);
    }
}
