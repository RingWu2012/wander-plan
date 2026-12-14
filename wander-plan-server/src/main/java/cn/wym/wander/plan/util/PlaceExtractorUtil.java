package cn.wym.wander.plan.util;

import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestTemplate;
import cn.wym.wander.plan.config.PlanProperties;

import java.security.MessageDigest;
import java.time.Duration;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * 调用 HanLP REST 接口（POST /parse）提取文本中的地名。
 * 只保留 ner/msra 中类型为 LOCATION 的词条。
 * <p>
 * 后处理逻辑（利用 HanLP 返回的字符级 begin/end 偏移量）：
 * <ol>
 *   <li><b>覆盖过滤</b>：若 span A 被 span B 完全包含（B 更长），丢弃 A，避免 "理塘西城门" 拆出碎片 "西城门"。</li>
 *   <li><b>相邻合并</b>：若两个 LOCATION span 在文本中紧邻（end == next.begin），
 *       合并为一个更长候选；单个碎片不再单独保留，避免 "日照"+"金山" 被分别当作地名。</li>
 * </ol>
 */
@Slf4j
@Component
public class PlaceExtractorUtil {
    private static final String CACHE_PREFIX = "hanlp_extract:v1:";

    private final RestTemplate hanlpTemplate;
    private final RedisTemplate<String, Object> redisTemplate;
    private final ObjectMapper objectMapper;
    private final PlanProperties properties;

    @Autowired
    public PlaceExtractorUtil(@Qualifier("hanlpTemplate") RestTemplate hanlpTemplate,
                              RedisTemplate<String, Object> redisTemplate,
                              ObjectMapper objectMapper,
                              PlanProperties properties) {
        this.hanlpTemplate = hanlpTemplate;
        this.redisTemplate = redisTemplate;
        this.objectMapper = objectMapper;
        this.properties = properties;
    }

    @SuppressWarnings("unchecked")
    public List<String> extractPlaces(String text) {
        if (text == null || text.trim().isEmpty()) {
            return new ArrayList<>();
        }
        String normalized = text.trim();
        String cacheKey = CACHE_PREFIX + md5(normalized);
        Duration ttl = Duration.ofSeconds(resolveHanlpTtlSeconds());
        Object cached = redisTemplate.opsForValue().get(cacheKey);
        if (cached != null) {
            log.debug("HanLP extraction cache hit, key={}", cacheKey);
            redisTemplate.expire(cacheKey, ttl);
            List<String> fromCache = objectMapper.convertValue(cached, new TypeReference<List<String>>() {});
            return fromCache != null ? fromCache : new ArrayList<String>();
        }

        try {
            Map<String, Object> requestBody = new LinkedHashMap<>();
            requestBody.put("text", normalized);
            requestBody.put("tasks", "ner/msra");

            HttpHeaders headers = new HttpHeaders();
            headers.setContentType(MediaType.APPLICATION_JSON);
            HttpEntity<Map<String, Object>> entity = new HttpEntity<>(requestBody, headers);
            String responseStr = hanlpTemplate.postForObject("/parse", entity, String.class);

            Map<String, Object> responseMap = objectMapper.readValue(
                    responseStr, new TypeReference<Map<String, Object>>() {});
            Map<String, Object> hanlpResult = (Map<String, Object>) responseMap.get("result");
            List<List<Object>> nerMsra = (List<List<Object>>) hanlpResult.get("ner/msra");

            // --- 收集带位置的 LOCATION span ---
            List<Span> spans = new ArrayList<>();
            for (List<Object> item : nerMsra) {
                if (item.size() >= 4 && "LOCATION".equals(item.get(1))) {
                    String locText = String.valueOf(item.get(0));
                    int begin = ((Number) item.get(2)).intValue();
                    int end   = ((Number) item.get(3)).intValue();
                    spans.add(new Span(locText, begin, end));
                }
            }

            // 若 HanLP 返回格式不含位置信息（兜底），退化为原始逻辑
            if (spans.isEmpty()) {
                Set<String> fallback = new LinkedHashSet<>();
                for (List<Object> item : nerMsra) {
                    if (item.size() >= 2 && "LOCATION".equals(item.get(1))) {
                        fallback.add(String.valueOf(item.get(0)));
                    }
                }
                log.debug("HanLP extracted {} locations (no span info, fallback mode)", fallback.size());
                List<String> extractedPlaces = new ArrayList<>(fallback);
                redisTemplate.opsForValue().set(cacheKey, extractedPlaces, ttl);
                return extractedPlaces;
            }

            // --- Step 1: 覆盖过滤（贪心，按长度降序选取不重叠 span）---
            spans.sort(Comparator.comparingInt(Span::length).reversed()
                    .thenComparingInt(s -> s.begin));

            List<Span> accepted = new ArrayList<>();
            for (Span candidate : spans) {
                boolean overlaps = false;
                for (Span kept : accepted) {
                    if (candidate.begin < kept.end && candidate.end > kept.begin) {
                        overlaps = true;
                        break;
                    }
                }
                if (!overlaps) {
                    accepted.add(candidate);
                }
            }

            // 按文本出现顺序排序
            accepted.sort(Comparator.comparingInt(s -> s.begin));

            // --- Step 2: 相邻 span 合并 ---
            Set<String> ordered = new LinkedHashSet<>();
            int i = 0;
            while (i < accepted.size()) {
                Span cur = accepted.get(i);
                if (i + 1 < accepted.size()) {
                    Span next = accepted.get(i + 1);
                    if (cur.end == next.begin) {
                        // 两个紧邻 LOCATION 合并为一个候选，不再单独保留碎片
                        String merged = cur.text + next.text;
                        log.debug("Merging adjacent spans: '{}' + '{}' -> '{}'",
                                cur.text, next.text, merged);
                        ordered.add(merged);
                        i += 2;
                        continue;
                    }
                }
                ordered.add(cur.text);
                i++;
            }

            log.debug("HanLP extracted {} locations (raw) -> {} after dedup/merge",
                    nerMsra.size(), ordered.size());
            List<String> extractedPlaces = new ArrayList<>(ordered);
            redisTemplate.opsForValue().set(cacheKey, extractedPlaces, ttl);
            return extractedPlaces;

        } catch (Exception e) {
            log.error("HanLP REST request failed: {}", e.getMessage());
            return new ArrayList<>();
        }
    }

    private int resolveHanlpTtlSeconds() {
        int configured = properties.getCache().getHanlpTtlSeconds();
        if (configured > 0) {
            return configured;
        }
        int fallback = properties.getCache().getTtlSeconds();
        return fallback > 0 ? fallback : 300;
    }

    private String md5(String input) {
        try {
            MessageDigest md = MessageDigest.getInstance("MD5");
            byte[] digest = md.digest(input.getBytes());
            StringBuilder sb = new StringBuilder();
            for (byte b : digest) {
                sb.append(String.format("%02x", b));
            }
            return sb.toString();
        } catch (Exception e) {
            return String.valueOf(input.hashCode());
        }
    }

    /** 带字符偏移量的 NER 实体 span。 */
    private static class Span {
        final String text;
        final int begin;
        final int end;

        Span(String text, int begin, int end) {
            this.text  = text;
            this.begin = begin;
            this.end   = end;
        }

        int length() {
            return end - begin;
        }
    }
}
