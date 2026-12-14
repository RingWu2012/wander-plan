package cn.wym.wander.plan.handler;

import cn.wym.wander.plan.dto.PlanRequest;
import cn.wym.wander.plan.exception.BusinessException;
import cn.wym.wander.plan.service.ClassicPlanResolverService;
import cn.wym.wander.plan.service.PlaceTermFilterService;
import cn.wym.wander.plan.util.PlaceExtractorUtil;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;
import org.springframework.util.StringUtils;

import java.util.ArrayList;
import java.util.Collections;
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
    private final ClassicPlanResolverService classicPlanResolverService;

    @Override
    public void handle(PlanContext context) {
        ExtractionResult extraction = extractPlacesFromPayload(context.getRequest());
        List<String> places = extraction.names;
        if (places.isEmpty()) {
            places = placeExtractorUtil.extractPlaces(context.getRequest().getText());
            context.setPlaceInputs(new ArrayList<>());
        } else {
            log.info("[Plan] using request.places payload, count={}, places={}", places.size(), places);
            context.setPlaceInputs(extraction.placeInputs);
        }

        List<String> filtered = placeTermFilterService.filterPlaces(places);
        if (filtered.isEmpty()) {
            Object classicPlan = classicPlanResolverService.resolvePlan(
                    context.getRequest() != null ? context.getRequest().getText() : null,
                    places);
            if (classicPlan != null) {
                context.setResponse(classicPlan);
                context.setTerminated(true);
                return;
            }
            throw new BusinessException(400, "No specific place names found in the provided input");
        }
        context.setPlaces(filtered);
        passToNext(context);
    }

    private ExtractionResult extractPlacesFromPayload(PlanRequest request) {
        List<String> names = new ArrayList<>();
        List<PlanRequest.PlaceInput> placeInputs = new ArrayList<>();
        if (request == null || request.getPlaces() == null) {
            return new ExtractionResult(names, placeInputs);
        }
        for (PlanRequest.PlaceInput place : request.getPlaces()) {
            if (place == null || !StringUtils.hasText(place.getName())) {
                continue;
            }
            String name = place.getName().trim();
            List<String> filtered = placeTermFilterService.filterPlaces(Collections.singletonList(name));
            if (filtered.isEmpty()) {
                continue;
            }

            names.add(name);
            PlanRequest.PlaceInput normalized = new PlanRequest.PlaceInput();
            normalized.setId(StringUtils.hasText(place.getId()) ? place.getId().trim() : null);
            normalized.setName(name);
            normalized.setLatitude(place.getLatitude() != null ? place.getLatitude() : place.getLat());
            normalized.setLongitude(place.getLongitude() != null ? place.getLongitude() : place.getLon());
            normalized.setLat(normalized.getLatitude());
            normalized.setLon(normalized.getLongitude());
            placeInputs.add(normalized);
        }
        return new ExtractionResult(names, placeInputs);
    }

    private static final class ExtractionResult {
        private final List<String> names;
        private final List<PlanRequest.PlaceInput> placeInputs;

        private ExtractionResult(List<String> names, List<PlanRequest.PlaceInput> placeInputs) {
            this.names = names;
            this.placeInputs = placeInputs;
        }
    }
}
