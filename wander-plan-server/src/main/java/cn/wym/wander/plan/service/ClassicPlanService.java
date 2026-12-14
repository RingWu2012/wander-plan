package cn.wym.wander.plan.service;

import cn.wym.wander.plan.config.PlanProperties;
import cn.wym.wander.plan.dto.classic.ClassicPlanPageResult;
import cn.wym.wander.plan.dto.classic.ClassicPlanVO;
import cn.wym.wander.plan.dto.classic.TravelPlanDetail;
import cn.wym.wander.plan.entity.ClassicPlan;
import cn.wym.wander.plan.exception.BusinessException;
import cn.wym.wander.plan.mapper.ClassicPlanMapper;
import cn.wym.wander.plan.support.RouteTypeSupport;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;

import java.util.ArrayList;
import java.util.Arrays;
import java.time.Duration;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.stream.Collectors;

@Slf4j
@Service
@RequiredArgsConstructor
public class ClassicPlanService {

    private static final String CACHE_DETAIL_PREFIX = "classic_plan:detail:";
    private static final String CACHE_PAGE_PREFIX   = "classic_plan:page:";
    private static final String CACHE_SEARCH_PREFIX = "classic_plan:search:";

    private final ClassicPlanMapper classicPlanMapper;
    private final RedisTemplate<String, Object> redisTemplate;
    private final ObjectMapper objectMapper;
    private final PlanProperties planProperties;

    // -------------------------------------------------------------------
    // List
    // -------------------------------------------------------------------

    public ClassicPlanPageResult listClassicPlans(int page, int pageSize) {
        String cacheKey = CACHE_PAGE_PREFIX + page + ":" + pageSize;

        // 1. Try cache
        Duration ttl = Duration.ofSeconds(planProperties.getCache().getTtlSeconds());
        Object cached = redisTemplate.opsForValue().get(cacheKey);
        if (cached != null) {
            log.debug("Cache hit for classic plan page key: {}", cacheKey);
            redisTemplate.expire(cacheKey, ttl);
            return objectMapper.convertValue(cached, ClassicPlanPageResult.class);
        }

        // 2. Query DB
        long total = classicPlanMapper.count();
        int offset = (page - 1) * pageSize;
        List<ClassicPlan> entities = classicPlanMapper.selectPage(offset, pageSize);

        List<ClassicPlanVO> items = entities.stream()
                .map(this::toVO)
                .collect(Collectors.toList());

        boolean hasMore = (long) page * pageSize < total;
        ClassicPlanPageResult result = new ClassicPlanPageResult(items, total, page, pageSize, hasMore);

        // 3. Store in cache
        redisTemplate.opsForValue().set(cacheKey, result, ttl);
        log.debug("Cached classic plan page key: {} (TTL {} s)", cacheKey, ttl.getSeconds());

        return result;
    }

    public ClassicPlanPageResult searchClassicPlans(String keyword, int page, int pageSize) {
        String normalizedKeyword = normalizeKeyword(keyword);
        if (!StringUtils.hasText(normalizedKeyword)) {
            return listClassicPlans(page, pageSize);
        }

        Duration ttl = Duration.ofSeconds(planProperties.getCache().getTtlSeconds());
        String cacheKey = CACHE_SEARCH_PREFIX + normalizedKeyword + ":" + page + ":" + pageSize;
        Object cached = redisTemplate.opsForValue().get(cacheKey);
        if (cached != null) {
            log.debug("Cache hit for classic plan search key: {}", cacheKey);
            redisTemplate.expire(cacheKey, ttl);
            return objectMapper.convertValue(cached, ClassicPlanPageResult.class);
        }

        List<String> keywords = buildSearchKeywords(normalizedKeyword);
        long total = classicPlanMapper.countSearchByKeywords(keywords);
        int offset = (page - 1) * pageSize;
        List<ClassicPlan> entities = classicPlanMapper.searchPageByKeywords(keywords, offset, pageSize);
        List<ClassicPlanVO> items = entities.stream()
                .map(this::toVO)
                .collect(Collectors.toList());

        cacheDetails(items, ttl);

        boolean hasMore = (long) page * pageSize < total;
        ClassicPlanPageResult result = new ClassicPlanPageResult(items, total, page, pageSize, hasMore);
        redisTemplate.opsForValue().set(cacheKey, result, ttl);
        log.debug("Cached classic plan search key: {} (TTL {} s)", cacheKey, ttl.getSeconds());
        return result;
    }

    // -------------------------------------------------------------------
    // Detail
    // -------------------------------------------------------------------

    public ClassicPlanVO getClassicPlanById(String id) {
        String cacheKey = CACHE_DETAIL_PREFIX + id;

        // 1. Try cache
        Duration ttl = Duration.ofSeconds(planProperties.getCache().getTtlSeconds());
        Object cached = redisTemplate.opsForValue().get(cacheKey);
        if (cached != null) {
            log.debug("Cache hit for classic plan detail key: {}", cacheKey);
            redisTemplate.expire(cacheKey, ttl);
            return objectMapper.convertValue(cached, ClassicPlanVO.class);
        }

        // 2. Query DB
        ClassicPlan entity = classicPlanMapper.selectById(id);
        if (entity == null) {
            throw new BusinessException(404, "Classic plan not found: " + id);
        }

        ClassicPlanVO vo = toVO(entity);

        // 3. Store in cache
        redisTemplate.opsForValue().set(cacheKey, vo, ttl);
        log.debug("Cached classic plan detail key: {} (TTL {} s)", cacheKey, ttl.getSeconds());

        return vo;
    }

    private void cacheDetails(List<ClassicPlanVO> items, Duration ttl) {
        for (ClassicPlanVO item : items) {
            if (!StringUtils.hasText(item.getId())) {
                continue;
            }
            redisTemplate.opsForValue().set(CACHE_DETAIL_PREFIX + item.getId(), item, ttl);
        }
    }

    private List<String> buildSearchKeywords(String normalizedKeyword) {
        List<String> keywords = new ArrayList<>();
        keywords.add(normalizedKeyword);
        keywords.addAll(Arrays.stream(normalizedKeyword.split("\\s+"))
                .filter(StringUtils::hasText)
                .filter(token -> !normalizedKeyword.equals(token))
                .collect(Collectors.toList()));
        return keywords;
    }

    private String normalizeKeyword(String keyword) {
        if (!StringUtils.hasText(keyword)) {
            return "";
        }
        return Arrays.stream(keyword.trim().split("\\s+"))
                .filter(StringUtils::hasText)
                .collect(Collectors.joining(" "))
                .toLowerCase(Locale.ROOT);
    }

    // -------------------------------------------------------------------
    // Internal helpers
    // -------------------------------------------------------------------

    private ClassicPlanVO toVO(ClassicPlan entity) {
        ClassicPlanVO vo = new ClassicPlanVO();
        vo.setId(entity.getId());
        vo.setTitle(entity.getTitle());
        vo.setDescription(entity.getDescription());
        vo.setCoverImage(entity.getCoverImage());
        vo.setViewCount(entity.getViewCount() != null ? entity.getViewCount() : 0);
        vo.setLikeCount(entity.getLikeCount() != null ? entity.getLikeCount() : 0);
        if (entity.getCreatedAt() != null) {
            vo.setCreatedAt(entity.getCreatedAt().toString());
        }

        // Deserialize plan JSON stored as JSONB string in DB
        if (entity.getPlanData() != null && !entity.getPlanData().isEmpty()) {
            try {
                TravelPlanDetail plan = objectMapper.readValue(entity.getPlanData(), TravelPlanDetail.class);
                plan.setRouteType(RouteTypeSupport.inferClassic(plan));
                String preferredCover = pickPreferredCover(entity.getCoverImage(), vo.getTitle(), plan);
                if (StringUtils.hasText(preferredCover)) {
                    vo.setCoverImage(preferredCover);
                    plan.setCoverImage(preferredCover);
                }
                vo.setPlan(plan);
            } catch (JsonProcessingException e) {
                log.error("Failed to deserialize plan_data for classic plan id={}: {}", entity.getId(), e.getMessage());
            }
        }
        return vo;
    }

    private String pickPreferredCover(String coverImage, String planTitle, TravelPlanDetail plan) {
        List<ScoredImage> candidates = new ArrayList<>();
        int order = 0;

        order = addCandidate(candidates, coverImage, planTitle, "cover", 10, order);
        if (plan.getGalleryImages() != null) {
            for (cn.wym.wander.plan.dto.classic.PlanImageVO image : plan.getGalleryImages()) {
                order = addCandidate(candidates, image.getUrl(), image.getTitle(), image.getRelationType(), 4, order);
            }
        }
        if (plan.getLocationImages() != null) {
            for (Map.Entry<String, List<cn.wym.wander.plan.dto.classic.PlanImageVO>> entry : plan.getLocationImages().entrySet()) {
                String locationName = locationName(plan, entry.getKey());
                for (cn.wym.wander.plan.dto.classic.PlanImageVO image : entry.getValue()) {
                    order = addCandidate(candidates, image.getUrl(), joinText(image.getTitle(), locationName),
                            image.getRelationType(), 7, order);
                }
            }
        }
        if (plan.getLocations() != null) {
            for (cn.wym.wander.plan.dto.classic.LocationVO location : plan.getLocations()) {
                if (location.getImages() == null) continue;
                for (cn.wym.wander.plan.dto.classic.PlanImageVO image : location.getImages()) {
                    order = addCandidate(candidates, image.getUrl(), joinText(image.getTitle(), location.getName()),
                            image.getRelationType(), 6, order);
                }
            }
        }

        ScoredImage best = null;
        for (ScoredImage candidate : candidates) {
            if (best == null
                    || candidate.score > best.score
                    || (candidate.score == best.score && candidate.order < best.order)) {
                best = candidate;
            }
        }
        return best == null ? coverImage : best.url;
    }

    private int addCandidate(List<ScoredImage> candidates,
                             String url,
                             String text,
                             String relationType,
                             int sourceBoost,
                             int order) {
        if (!StringUtils.hasText(url)) {
            return order;
        }
        String normalizedUrl = url.trim();
        String normalizedText = StringUtils.hasText(text) ? text.trim() : "";
        int score = scoreImage(normalizedText, relationType, sourceBoost);

        for (int i = 0; i < candidates.size(); i++) {
            ScoredImage existing = candidates.get(i);
            if (!existing.url.equals(normalizedUrl)) continue;
            if (score > existing.score) {
                candidates.set(i, new ScoredImage(normalizedUrl, score, order));
            }
            return order + 1;
        }

        candidates.add(new ScoredImage(normalizedUrl, score, order));
        return order + 1;
    }

    private String locationName(TravelPlanDetail plan, String locationId) {
        if (!StringUtils.hasText(locationId) || plan.getLocations() == null) {
            return "";
        }
        for (cn.wym.wander.plan.dto.classic.LocationVO location : plan.getLocations()) {
            if (locationId.equals(location.getId())) {
                return location.getName();
            }
        }
        return "";
    }

    private int scoreImage(String text, String relationType, int sourceBoost) {
        String haystack = text.toLowerCase(Locale.ROOT);
        int score = sourceBoost;
        if (containsAny(haystack, SCENIC_KEYWORDS)) score += 120;
        if (containsAny(haystack, LANDMARK_KEYWORDS)) score += 110;
        if (containsAny(haystack, NEGATIVE_KEYWORDS)) score -= 160;
        if ("cover".equalsIgnoreCase(relationType)) score += 14;
        if ("location".equalsIgnoreCase(relationType)) score += 10;
        return score;
    }

    private boolean containsAny(String text, List<String> keywords) {
        for (String keyword : keywords) {
            if (text.contains(keyword)) {
                return true;
            }
        }
        return false;
    }

    private String joinText(String first, String second) {
        String left = StringUtils.hasText(first) ? first.trim() : "";
        String right = StringUtils.hasText(second) ? second.trim() : "";
        if (!StringUtils.hasText(left)) return right;
        if (!StringUtils.hasText(right)) return left;
        return left + " " + right;
    }

    private static final List<String> SCENIC_KEYWORDS = Arrays.asList(
            "山", "湖", "海", "江", "河", "湾", "峡", "谷", "林", "森林", "草原", "雪山", "瀑布",
            "公园", "湿地", "海岸", "沙滩", "岛", "日出", "日落", "风景", "景区",
            "scenic", "mount", "mountain", "lake", "river", "bay", "canyon",
            "waterfall", "forest", "beach", "coast", "island", "park"
    );

    private static final List<String> LANDMARK_KEYWORDS = Arrays.asList(
            "塔", "桥", "城堡", "宫", "宫殿", "寺", "庙", "教堂", "纪念碑", "博物馆", "广场", "楼",
            "tower", "bridge", "castle", "palace", "temple", "church", "cathedral",
            "monument", "museum", "landmark"
    );

    private static final List<String> NEGATIVE_KEYWORDS = Arrays.asList(
            "酒店", "宾馆", "餐厅", "饭店", "咖啡", "商场", "超市", "店", "室内", "客房", "大堂", "菜单",
            "hotel", "restaurant", "cafe", "coffee", "mall", "shop", "store",
            "interior", "room", "lobby", "menu", "airport", "station"
    );

    private static final class ScoredImage {
        private final String url;
        private final int score;
        private final int order;

        private ScoredImage(String url, int score, int order) {
            this.url = url;
            this.score = score;
            this.order = order;
        }
    }
}
