package cn.wym.wander.plan.handler;

import cn.wym.wander.plan.config.PlanProperties;
import cn.wym.wander.plan.entity.PlaceDecoder;
import cn.wym.wander.plan.exception.BusinessException;
import cn.wym.wander.plan.service.PlaceDecoderService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.stereotype.Component;
import org.springframework.util.StringUtils;

import java.security.MessageDigest;
import java.time.Duration;

/**
 * 节点 3：仅提取到 1 个地名时，查询 Redis 缓存寻找对应路线并返回；
 * 未命中则提示前端地名数量不足，无法规划路径。
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class SinglePlaceRouteHandler extends AbstractPlanHandler {

    private static final String CACHE_PREFIX = "shortest_path:v3:";

    private final PlaceDecoderService placeDecoderService;
    private final RedisTemplate<String, Object> redisTemplate;
    private final PlanProperties planProperties;

    @Override
    public void handle(PlanContext context) {
        if (context.getPlaces().size() != 1) {
            passToNext(context);
            return;
        }

        String placeName = context.getPlaces().get(0);
        PlaceDecoder decoder = placeDecoderService.decode(placeName);
        if (decoder == null) {
            // 编解码失败（超长或 DB 未命中），无法用单地名查缓存
            throw new BusinessException(400,
                    "Place '" + placeName + "' could not be resolved. At least two resolvable places are required.");
        }

        String stdName = StringUtils.hasText(decoder.getName()) ? decoder.getName() : placeName;
        String cacheKey = CACHE_PREFIX + md5(stdName);

        Object cached = redisTemplate.opsForValue().get(cacheKey);
        if (cached != null) {
            log.debug("Single-place cache hit for '{}', key={}", placeName, cacheKey);
            redisTemplate.expire(cacheKey, Duration.ofSeconds(planProperties.getCache().getTtlSeconds()));
            context.setResponse(cached);
            context.setTerminated(true);
        } else {
            throw new BusinessException(400,
                    "Only one place found ('" + placeName + "'). At least two places are required for route planning.");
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
