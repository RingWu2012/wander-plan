package cn.wym.wander.plan.dto.classic;

import lombok.Data;

@Data
public class PlanImageVO {
    private String id;
    private String url;
    private String relationType;
    private String locationId;
    private String title;
    private String mimeType;
    private Integer width;
    private Integer height;
    private String authorName;
    private String authorUri;
    private String authorPhotoUri;
}
