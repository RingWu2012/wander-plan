package cn.wym.wander.plan.handler;

import cn.wym.wander.plan.dto.PlanRequest;
import cn.wym.wander.plan.exception.BusinessException;
import cn.wym.wander.plan.service.PlaceTermFilterService;
import cn.wym.wander.plan.util.PlaceExtractorUtil;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;
import org.springframework.util.StringUtils;

import java.util.ArrayList;
import java.util.List;

/**
 * 节点 2：调用 HanLP 从文本中提取地名，未提取到地名则返回错误。
 */
@Component
@RequiredArgsConstructor
@Slf4j
public class PlaceExtractionHandler extends AbstractPlanHandler {

    private final PlaceExtractorUtil placeExtractorUtil;
    private final PlaceTermFilterService placeTermFilterService;

    @Override
    public void handle(PlanContext context) {
        List<String> places = extractPlacesFromPayload(context.getRequest());
        if (places.isEmpty()) {
            places = placeExtractorUtil.extractPlaces(context.getRequest().getText());
        } else {
            log.info("[Plan] using request.places payload, count={}, places={}", places.size(), places);
        }

        List<String> filtered = placeTermFilterService.filterPlaces(places);
        if (filtered.isEmpty()) {
            throw new BusinessException(400, "No specific place names found in the provided input");
        }
        context.setPlaces(filtered);
        passToNext(context);
    }

    private List<String> extractPlacesFromPayload(PlanRequest request) {
        List<String> result = new ArrayList<>();
        if (request == null || request.getPlaces() == null) {
            return result;
        }
        for (PlanRequest.PlaceInput place : request.getPlaces()) {
            if (place == null || !StringUtils.hasText(place.getName())) {
                continue;
            }
            result.add(place.getName().trim());
        }
        return result;
    }
}
