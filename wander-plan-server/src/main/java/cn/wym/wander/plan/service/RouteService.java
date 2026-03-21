package cn.wym.wander.plan.service;

import cn.wym.wander.plan.config.PlanProperties;
import cn.wym.wander.plan.dto.Coordinate;
import cn.wym.wander.plan.entity.PlaceDecoder;
import cn.wym.wander.plan.exception.BusinessException;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Lazy;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;
import org.springframework.web.client.RestTemplate;

import java.security.MessageDigest;
import java.time.Duration;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

@Slf4j
@Service
public class RouteService {

    private static final String CACHE_PREFIX = "shortest_path:v3:";

    private final PlaceTermFilterService placeTermFilterService;
    private final PlaceDecoderService placeDecoderService;
    private final PlanService planService;
    private final RedisTemplate<String, Object> redisTemplate;
    private final PlanProperties properties;
    private final RestTemplate valhallaTemplate;

    @Autowired
    public RouteService(PlaceTermFilterService placeTermFilterService,
                        PlaceDecoderService placeDecoderService,
                        @Lazy PlanService planService,
                        RedisTemplate<String, Object> redisTemplate,
                        PlanProperties properties,
                        @Qualifier("valhallaTemplate") RestTemplate valhallaTemplate) {
        this.placeTermFilterService = placeTermFilterService;
        this.placeDecoderService = placeDecoderService;
        this.planService = planService;
        this.redisTemplate = redisTemplate;
        this.properties = properties;
        this.valhallaTemplate = valhallaTemplate;
    }

    /**
     * 最短路径查询。
     * <p>流程：
     * <ol>
     *   <li>批量调用 PlaceDecoderService 解析每个地名；编解码失败（超长/DB 未命中）的地名直接跳过。</li>
     *   <li>对解析成功的标准名排序 → 拼接 → MD5 → 生成缓存 Key，查询 Redis。</li>
     *   <li>缓存命中则直接返回；否则调用 vroom + OSRM 计算最短路径，结果写入 Redis 后返回。</li>
     * </ol>
     */
    public Object shortestRoute(List<String> places) {
        if (places == null || places.size() < 2) {
            throw new BusinessException(400, "At least two places are required");
        }
        List<String> filteredPlaces = placeTermFilterService.filterPlaces(places);
        if (filteredPlaces.size() < 2) {
            throw new BusinessException(400,
                    "At least two specific places are required after filtering generic region terms");
        }

        Duration ttl = Duration.ofSeconds(properties.getCache().getTtlSeconds());

        // Step 1: 批量编解码所有地名，跳过失败的
        Map<String, PlaceDecoder> decoded = placeDecoderService.decodeBatch(filteredPlaces);

        List<String> standardNames = new ArrayList<>();
        List<Coordinate> coordinates = new ArrayList<>();
        for (String place : filteredPlaces) {
            PlaceDecoder pd = decoded.get(place);
            if (pd == null) {
                continue;
            }
            String stdName = StringUtils.hasText(pd.getName()) ? pd.getName() : place;
            standardNames.add(stdName);
            coordinates.add(new Coordinate(pd.getLon(), pd.getLat()));
        }

        if (standardNames.size() < 2) {
            throw new BusinessException(400,
                    "At least two resolvable places are required (" + standardNames.size() + " decoded successfully)");
        }

        // Step 2: 先按原始可解析地名查缓存（命中则直接返回，跳过矩阵和后续请求）
        String preFilterKey = buildCacheKey(standardNames);
        Object cached = redisTemplate.opsForValue().get(preFilterKey);
        if (cached != null) {
            log.debug("Shortest path cache hit (pre-filter), key={}", preFilterKey);
            redisTemplate.expire(preFilterKey, ttl);
            return cached;
        }

        // Step 2.5: 调用 Valhalla Matrix API 过滤不可达地点
        filterReachable(standardNames, coordinates);
        log.info("After Valhalla reachability check: {} reachable places", standardNames.size());
        if (standardNames.size() < 2) {
            throw new BusinessException(400,
                    "At least two reachable places are required after connectivity check");
        }

        // Step 3: 过滤后再次查缓存（兼容历史请求把不可达点过滤后的结果）
        String finalKey = buildCacheKey(standardNames);
        if (!finalKey.equals(preFilterKey)) {
            Object filteredCached = redisTemplate.opsForValue().get(finalKey);
            if (filteredCached != null) {
                log.debug("Shortest path cache hit (post-filter), key={}", finalKey);
                redisTemplate.expire(finalKey, ttl);
                redisTemplate.opsForValue().set(preFilterKey, filteredCached, ttl);
                return filteredCached;
            }
        }

        // Step 4: 请求 vroom 优化
        log.info("Shortest path cache miss, computing route for {} places, key={}", standardNames.size(), finalKey);
        Object response = planService.routePoints(standardNames, coordinates);

        // Step 5: 写入 Redis（同时回写 pre-filter key，后续可直接命中）
        redisTemplate.opsForValue().set(finalKey, response, ttl);
        if (!finalKey.equals(preFilterKey)) {
            redisTemplate.opsForValue().set(preFilterKey, response, ttl);
        }
        return response;
    }

    private String buildCacheKey(List<String> standardNames) {
        List<String> sortedNames = standardNames.stream().sorted().collect(Collectors.toList());
        return CACHE_PREFIX + md5(String.join(";", sortedNames));
    }

    /**
     * 调用 Valhalla Matrix API（/sources_to_targets）检测每个地点的可达性。
     * <p>
     * 策略：对所有地点做 N×N 矩阵查询，若某地点在矩阵的行和列中全部为 null（即与所有其他
     * 地点均不可达），则认为该地点不可达，从 standardNames 和 coordinates 中同步移除。
     *
     * @param names  标准地名列表（in-place 修改）
     * @param coords 对应坐标列表（in-place 修改）
     */
    @SuppressWarnings("unchecked")
    private void filterReachable(List<String> names, List<Coordinate> coords) {
        int n = coords.size();
        if (n < 2) return;

        // 构建请求体
        List<Map<String, Double>> points = new ArrayList<>();
        for (Coordinate c : coords) {
            Map<String, Double> p = new LinkedHashMap<>();
            p.put("lon", c.getLon());
            p.put("lat", c.getLat());
            points.add(p);
        }
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("sources", points);
        body.put("targets", points);
        body.put("costing", properties.getValhalla().getCosting());

        HttpHeaders headers = new HttpHeaders();
        headers.setContentType(MediaType.APPLICATION_JSON);
        HttpEntity<Map<String, Object>> request = new HttpEntity<>(body, headers);

        List<List<Map<String, Object>>> matrix;
        try {
            Map<String, Object> resp = valhallaTemplate.postForObject(
                    "/sources_to_targets", request, Map.class);
            if (resp == null) {
                log.warn("Valhalla matrix returned null response, skipping reachability filter");
                return;
            }
            matrix = (List<List<Map<String, Object>>>) resp.get("sources_to_targets");
        } catch (Exception e) {
            log.warn("Valhalla matrix API call failed, skipping reachability filter: {}", e.getMessage());
            return;
        }

        if (matrix == null || matrix.size() != n) {
            log.warn("Valhalla matrix response has unexpected shape, skipping filter");
            return;
        }

        // 判断每个点是否可达：行或列中存在至少一个非 null 的 time（排除自身 i==j）
        List<Integer> toRemove = new ArrayList<>();
        for (int i = 0; i < n; i++) {
            boolean reachable = false;
            for (int j = 0; j < n; j++) {
                if (i == j) continue;
                // 检查 i→j
                Object timeIJ = matrix.get(i).get(j).get("time");
                // 检查 j→i
                Object timeJI = matrix.get(j).get(i).get("time");
                if (timeIJ != null || timeJI != null) {
                    reachable = true;
                    break;
                }
            }
            if (!reachable) {
                log.info("Place '{}' is unreachable via Valhalla, removing from route", names.get(i));
                toRemove.add(i);
            }
        }

        // 倒序移除，保持索引稳定
        for (int i = toRemove.size() - 1; i >= 0; i--) {
            int idx = toRemove.get(i);
            names.remove(idx);
            coords.remove(idx);
        }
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
            throw new BusinessException(500, "MD5 error: " + e.getMessage());
        }
    }
}
