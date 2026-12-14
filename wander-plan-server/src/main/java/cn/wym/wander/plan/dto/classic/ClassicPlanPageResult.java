package cn.wym.wander.plan.dto.classic;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

/**
 * Paginated response for GET /api/classic-plans.
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class ClassicPlanPageResult {
    private List<ClassicPlanVO> items;
    private long total;
    private int page;
    private int pageSize;
    private boolean hasMore;
}
