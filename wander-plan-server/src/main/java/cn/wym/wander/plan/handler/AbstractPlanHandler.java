package cn.wym.wander.plan.handler;

/**
 * 责任链抽象节点，统一管理 next 指针和传递逻辑。
 */
public abstract class AbstractPlanHandler implements PlanHandler {

    protected PlanHandler next;

    @Override
    public void setNext(PlanHandler next) {
        this.next = next;
    }

    /**
     * 向后传递上下文。若上下文已被终止或已无后继节点则不传递。
     */
    protected void passToNext(PlanContext context) {
        if (next != null && !context.isTerminated()) {
            next.handle(context);
        }
    }
}
