package cn.wym.wander.plan.dto.classic;

import lombok.Data;

import java.util.List;

@Data
public class ClassicPlanAliasVO {
    private Long id;
    private String alias;
    private String normalizedAlias;
    private List<String> keywords;
    private String keywordsText;
    private boolean enabled;
    private int priority;
    private String note;
    private String createdAt;
    private String updatedAt;
}
