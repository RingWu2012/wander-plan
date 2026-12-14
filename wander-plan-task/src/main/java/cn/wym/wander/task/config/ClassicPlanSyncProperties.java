package cn.wym.wander.task.config;

import lombok.Data;
import org.springframework.boot.context.properties.ConfigurationProperties;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

@Data
@ConfigurationProperties(prefix = "wander.task.classic-plan-sync")
public class ClassicPlanSyncProperties {

    /** Whether scheduled sync is enabled. */
    private boolean enabled = true;

    /** Cron expression for scheduled sync. */
    private String cron = "0 */5 * * * ?";

    /** Redis TTL (seconds) for classic-plan cache keys. */
    private int ttlSeconds = 86400;

    /** Page sizes that should be pre-heated. */
    private List<Integer> pageSizes = new ArrayList<Integer>(Collections.singletonList(10));
}
