package cn.wym.wander.plan.dto;

import javax.validation.constraints.NotBlank;
import javax.validation.constraints.NotNull;
import lombok.Data;

@Data
public class SavePlanRequest {
    
    @NotBlank(message = "Plan name cannot be empty")
    private String planName;
    
    @NotNull(message = "Plan response cannot be null")
    private PlanResponse planResponse;
    
    @NotBlank(message = "Original text cannot be empty")
    private String originalText;
}
