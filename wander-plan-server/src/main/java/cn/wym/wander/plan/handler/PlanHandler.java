package cn.wym.wander.plan.handler;

/**
 * 路线规划责任链处理器接口。
 */
public interface PlanHandler {
    void setNext(PlanHandler next);
    void handle(PlanContext context);
}
