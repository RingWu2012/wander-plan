package cn.wym.wander.plan.config;

import cn.wym.wander.plan.handler.MultiPlaceRouteHandler;
import cn.wym.wander.plan.handler.PlaceExtractionHandler;
import cn.wym.wander.plan.handler.PlanHandler;
import cn.wym.wander.plan.handler.SinglePlaceRouteHandler;
import cn.wym.wander.plan.handler.TextValidationHandler;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/**
 * 路线规划责任链装配配置。
 * 链条顺序：文本长度校验 → 地名提取 → 单地名 Redis 查询 → 多地名路径规划
 */
@Configuration
public class PlanChainConfig {

    @Bean("planChain")
    public PlanHandler planChain(TextValidationHandler textValidationHandler,
                                  PlaceExtractionHandler placeExtractionHandler,
                                  SinglePlaceRouteHandler singlePlaceRouteHandler,
                                  MultiPlaceRouteHandler multiPlaceRouteHandler) {
        textValidationHandler.setNext(placeExtractionHandler);
        placeExtractionHandler.setNext(singlePlaceRouteHandler);
        singlePlaceRouteHandler.setNext(multiPlaceRouteHandler);
        return textValidationHandler;
    }
}
