package cn.wym.wander.plan.dto.classic;

import lombok.Data;

import java.util.List;

@Data
public class DailyItineraryVO {
    /** Day index starting from 1. */
    private int day;
    private List<String> locationIds;
    private List<String> routeIds;
    /** Total duration of the day in minutes. */
    private int totalDuration;
}
