package cn.wym.wander.plan.dto.classic;

import lombok.Data;

@Data
public class ClassicPlanVO {
    private String id;
    private String title;
    private String description;
    private String coverImage;
    private int viewCount;
    private int likeCount;
    /** ISO-8601, e.g. "2025-12-01T08:00:00.000Z" */
    private String createdAt;
    private TravelPlanDetail plan;
}
