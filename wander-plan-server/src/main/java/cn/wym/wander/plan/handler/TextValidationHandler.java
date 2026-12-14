package cn.wym.wander.plan.handler;

import cn.wym.wander.plan.exception.BusinessException;
import cn.wym.wander.plan.dto.PlanRequest;
import org.springframework.stereotype.Component;
import org.springframework.util.StringUtils;

import java.util.List;

/**
 * 节点 1：校验输入参数。
 * - text 过长（>5000）直接拒绝
 * - text 与 places 不能同时为空
 */
@Component
public class TextValidationHandler extends AbstractPlanHandler {

    private static final int MAX_TEXT_LENGTH = 5000;

    @Override
    public void handle(PlanContext context) {
        PlanRequest request = context.getRequest();
        String text = request.getText();
        List<PlanRequest.PlaceInput> places = request.getPlaces();

        boolean hasPlacePayload = false;
        if (places != null) {
            for (PlanRequest.PlaceInput place : places) {
                if (place != null && StringUtils.hasText(place.getName())) {
                    hasPlacePayload = true;
                    break;
                }
            }
        }

        if (!hasPlacePayload && !StringUtils.hasText(text)) {
            throw new BusinessException(400, "Either text or places is required");
        }

        if (text != null && text.length() > MAX_TEXT_LENGTH) {
            throw new BusinessException(400,
                    "Text too long: " + text.length() + " characters (max " + MAX_TEXT_LENGTH + ")");
        }
        passToNext(context);
    }
}
