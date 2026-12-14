package cn.wym.wander.task.config;

import lombok.Data;
import org.springframework.boot.context.properties.ConfigurationProperties;

@Data
@ConfigurationProperties(prefix = "wander.task.classic-plan-enhance")
public class ClassicPlanEnhanceProperties {

    /** Whether classic-plan enhancement sync is enabled. */
    private boolean enabled = true;

    /** Cron expression for enhancement sync. */
    private String cron = "0 */20 * * * ?";

    /** Max number of classic plans processed per run. */
    private int maxPlansPerRun = 20;

    /** Retry backoff after a failed sync. */
    private int retryBackoffMinutes = 30;
}
