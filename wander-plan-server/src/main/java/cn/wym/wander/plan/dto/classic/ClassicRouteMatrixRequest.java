package cn.wym.wander.plan.dto.classic;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import javax.validation.Valid;
import javax.validation.constraints.DecimalMax;
import javax.validation.constraints.DecimalMin;
import javax.validation.constraints.NotBlank;
import javax.validation.constraints.NotEmpty;
import javax.validation.constraints.NotNull;
import javax.validation.constraints.Size;
import java.util.List;

@Data
@Schema(description = "Classic plan full pair route matrix request")
public class ClassicRouteMatrixRequest {

    @NotEmpty(message = "places cannot be empty")
    @Size(min = 2, max = 60, message = "places size must be between 2 and 60")
    @Valid
    private List<Point> places;

    @Data
    @Schema(description = "Input place")
    public static class Point {
        @NotBlank(message = "id cannot be blank")
        private String id;

        @NotBlank(message = "name cannot be blank")
        private String name;

        @NotNull(message = "latitude is required")
        @DecimalMin(value = "-90", message = "latitude must be >= -90")
        @DecimalMax(value = "90", message = "latitude must be <= 90")
        private Double latitude;

        @NotNull(message = "longitude is required")
        @DecimalMin(value = "-180", message = "longitude must be >= -180")
        @DecimalMax(value = "180", message = "longitude must be <= 180")
        private Double longitude;
    }
}
