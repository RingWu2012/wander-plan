package cn.wym.wander.plan.entity;

import lombok.Data;

import java.time.OffsetDateTime;

/**
 * DB entity for the classic_plan table.
 * plan_data column stores the nested TravelPlanDetail as JSONB string.
 */
@Data
public class ClassicPlan {
    private String id;
    private String title;
    private String description;
    private String coverImage;
    private Integer viewCount;
    private Integer likeCount;
    /** Raw JSON string of the plan_data JSONB column. */
    private String planData;
    private OffsetDateTime createdAt;
}
