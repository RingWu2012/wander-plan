package cn.wym.wander.plan.service;

import cn.wym.wander.plan.config.PlanProperties;
import cn.wym.wander.plan.dto.classic.ClassicPlanPageResult;
import cn.wym.wander.plan.dto.classic.ClassicPlanVO;
import cn.wym.wander.plan.dto.classic.TravelPlanDetail;
import cn.wym.wander.plan.entity.ClassicPlan;
import cn.wym.wander.plan.exception.BusinessException;
import cn.wym.wander.plan.mapper.ClassicPlanMapper;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.stereotype.Service;

import java.time.Duration;
import java.util.List;
import java.util.stream.Collectors;

@Slf4j
@Service
@RequiredArgsConstructor
public class ClassicPlanService {

    private static final String CACHE_DETAIL_PREFIX = "classic_plan:detail:";
    private static final String CACHE_PAGE_PREFIX   = "classic_plan:page:";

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
                vo.setPlan(plan);
            } catch (JsonProcessingException e) {
                log.error("Failed to deserialize plan_data for classic plan id={}: {}", entity.getId(), e.getMessage());
            }
        }
        return vo;
    }
}
