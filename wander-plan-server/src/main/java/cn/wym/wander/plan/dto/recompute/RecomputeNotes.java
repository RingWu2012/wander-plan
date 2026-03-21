package cn.wym.wander.plan.dto.recompute;

import lombok.Data;

import java.util.Map;

@Data
public class RecomputeNotes {
    private String global;
    private Map<String, String> day;
    private Map<String, String> place;
}
