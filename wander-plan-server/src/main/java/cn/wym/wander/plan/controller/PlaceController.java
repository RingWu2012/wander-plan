package cn.wym.wander.plan.controller;

import cn.wym.wander.plan.service.PlaceDecoderService;
import cn.wym.wander.plan.dto.Result;
import cn.wym.wander.plan.entity.PlaceDecoder;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/place")
@RequiredArgsConstructor
@Tag(name = "Place Decoder", description = "地名编解码接口")
public class PlaceController {

    @Autowired
    private  PlaceDecoderService placeDecoderService;

    @GetMapping("/decode")
    @Operation(
            summary = "地名编解码",
            description = "根据地名查询坐标及编解码信息。查询顺序：Redis 缓存 → 数据库 → Google Geocoding API"
    )
    public Result<Object> decode(
            @Parameter(description = "地名，支持中文、英文", required = true, example = "北京")
            @RequestParam String name,
            @Parameter(description = "候选数量，默认 12")
            @RequestParam(defaultValue = "12") Integer limit) {
        int safeLimit = Math.max(1, Math.min(limit == null ? 12 : limit, 20));
        if (safeLimit == 1) {
            return Result.success(placeDecoderService.decode(name));
        }

        List<PlaceDecoder> candidates = placeDecoderService.search(name, safeLimit);
        Map<String, Object> payload = new LinkedHashMap<>();
        if (!candidates.isEmpty()) {
            PlaceDecoder best = candidates.get(0);
            payload.put("name", best.getName());
            payload.put("lat", best.getLat());
            payload.put("lon", best.getLon());
            payload.put("place", best.getPlace());
            payload.put("adminLevel", best.getAdminLevel());
        }
        payload.put("candidates", candidates);
        return Result.success(payload);
    }
}
