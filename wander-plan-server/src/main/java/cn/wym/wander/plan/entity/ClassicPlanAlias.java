package cn.wym.wander.plan.entity;

import lombok.Data;

import java.time.OffsetDateTime;

@Data
public class ClassicPlanAlias {
    private Long id;
    private String alias;
    private String normalizedAlias;
    private String keywordsText;
    private Boolean enabled;
    private Integer priority;
    private String note;
    private OffsetDateTime createdAt;
    private OffsetDateTime updatedAt;
}
