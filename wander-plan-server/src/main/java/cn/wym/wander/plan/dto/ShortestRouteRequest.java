package cn.wym.wander.plan.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import javax.validation.constraints.NotEmpty;
import javax.validation.constraints.Size;
import lombok.Data;

import java.util.List;

@Data
@Schema(description = "最短路径查询请求")
public class ShortestRouteRequest {

    @NotEmpty(message = "地名列表不能为空")
    @Size(min = 2, message = "至少需要提供两个地名")
    @Schema(description = "地名列表，至少两个", example = "[\"北京\", \"上海\", \"杭州\"]")
    private List<String> places;
}
