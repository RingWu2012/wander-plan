package cn.wym.wander.plan.dto.classic;

import lombok.Data;

import javax.validation.constraints.NotBlank;

@Data
public class ClassicPlanAliasRequest {
    @NotBlank(message = "alias cannot be blank")
    private String alias;

    @NotBlank(message = "keywordsText cannot be blank")
    private String keywordsText;

    private Boolean enabled;
    private Integer priority;
    private String note;
}
