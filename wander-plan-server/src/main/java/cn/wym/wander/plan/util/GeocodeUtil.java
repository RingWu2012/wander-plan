package cn.wym.wander.plan.util;

import cn.wym.wander.plan.dto.Coordinate;
import cn.wym.wander.plan.entity.PlaceDecoder;
import cn.wym.wander.plan.exception.BusinessException;
import cn.wym.wander.plan.mapper.PlaceDecoderMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;
import org.springframework.util.CollectionUtils;

import java.util.List;

@Slf4j
@Component
@RequiredArgsConstructor
public class GeocodeUtil {
    private final PlaceDecoderMapper placeDecoderMapper;

    /**
     * 根据地点名称从数据库查询坐标
     * @param place 地点名称
     * @param acceptLanguage 语言（此参数保留用于兼容性，当前实现中未使用）
     * @return 坐标信息
     */
    public Coordinate geocode(String place, String acceptLanguage) {
        try {
            if (place == null || place.trim().isEmpty()) {
                throw new BusinessException(400, "Place name cannot be empty");
            }

            String trimmedPlace = place.trim();
            log.debug("Geocoding place: {}", trimmedPlace);

            // 从数据库查询地点坐标
            List<PlaceDecoder> results = placeDecoderMapper.findByName(trimmedPlace);
            
            if (CollectionUtils.isEmpty(results)) {
                // 如果精确查询没有结果，尝试模糊查询
                log.debug("Exact match not found, trying fuzzy search for: {}", trimmedPlace);
                results = placeDecoderMapper.searchByName(trimmedPlace);
            }

            if (CollectionUtils.isEmpty(results)) {
                throw new BusinessException(404, "Geocode not found: " + place);
            }

            // 获取第一个匹配结果
            PlaceDecoder placeDecoder = results.get(0);
            if (placeDecoder.getLon() == null || placeDecoder.getLat() == null) {
                throw new BusinessException(404, "Coordinate data is incomplete for: " + place);
            }

            log.info("Geocode found for '{}': lon={}, lat={}, osmId={}", 
                    place, placeDecoder.getLon(), placeDecoder.getLat(), placeDecoder.getOsmId());

            return new Coordinate(placeDecoder.getLon(), placeDecoder.getLat());
            
        } catch (BusinessException e) {
            throw e;
        } catch (Exception e) {
            log.error("Geocode error for place: {}", place, e);
            throw new BusinessException(500, "Geocode error: " + e.getMessage());
        }
    }
}
