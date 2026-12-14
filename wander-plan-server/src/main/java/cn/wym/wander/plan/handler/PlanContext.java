package cn.wym.wander.plan.handler;

import cn.wym.wander.plan.dto.PlanRequest;
import lombok.Getter;
import lombok.RequiredArgsConstructor;
import lombok.Setter;

import java.util.List;

/**
 * 路线规划责任链上下文，贯穿所有处理节点。
 */
@Getter
@Setter
@RequiredArgsConstructor
public class PlanContext {
    /** 原始请求 */
    private final PlanRequest request;
    /** Handler 提取出的地名列表（由 PlaceExtractionHandler 填充） */
    private List<String> places;
    /** Handler 保留的完整地点 payload（优先作为多地点规划输入） */
    private List<PlanRequest.PlaceInput> placeInputs;
    /** 最终规划结果（由终止节点填充，通常为 PlanResponse） */
    private Object response;
    /** 为 true 时链条不再向后传递 */
    private boolean terminated;
}
