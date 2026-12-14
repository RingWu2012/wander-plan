package cn.wym.wander.plan.dto.classic;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

@Data
@NoArgsConstructor
@AllArgsConstructor
public class ClassicPlanAliasPageResult {
    private List<ClassicPlanAliasVO> items;
    private long total;
    private int page;
    private int pageSize;
    private boolean hasMore;
}
