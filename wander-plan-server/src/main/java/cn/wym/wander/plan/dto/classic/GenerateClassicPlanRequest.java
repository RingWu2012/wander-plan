package cn.wym.wander.plan.dto.classic;

import lombok.Data;

import javax.validation.constraints.Max;
import javax.validation.constraints.Min;
import javax.validation.constraints.NotBlank;

@Data
public class GenerateClassicPlanRequest {

    /** 目的地名称，例如"东京"、"巴黎"。 */
    @NotBlank(message = "地名不能为空")
    private String place;

    /** 旅行天数，1~30 天。 */
    @Min(value = 1, message = "天数最少为1天")
    @Max(value = 30, message = "天数最多为30天")
    private int days;

    /**
     * 出行风格：relaxed / moderate / intensive（可选，默认 moderate）。
     */
    private String travelMode = "moderate";
}
