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

    /** Base URL of wander-plan-server. */
    private String planServerBaseUrl = "http://localhost:8083";

    /** Endpoint path for classic route matrix generation. */
    private String planGeneratePath = "/api/classic-plans/route-matrix";

    /** Max number of generate calls per sync run (protect heavy route service). */
    private int maxGeneratePerRun = 20;

    /** Backoff minutes after a generate failure before retrying this plan again. */
    private int retryBackoffMinutes = 60;

    /** HTTP connect timeout when calling wander-plan-server. */
    private int connectTimeoutMs = 5000;

    /** HTTP read timeout when calling wander-plan-server. */
    private int readTimeoutMs = 20000;
}
