package cn.wym.wander.task.config;

import lombok.Data;
import org.springframework.boot.context.properties.ConfigurationProperties;

@Data
@ConfigurationProperties(prefix = "wander.task.classic-plan-image-sync")
public class ClassicPlanImageSyncProperties {

    /** Whether image sync job is enabled. */
    private boolean enabled = true;

    /** Cron expression for classic plan image sync. */
    private String cron = "0 */15 * * * ?";

    /** Image provider. Only google is supported. */
    private String provider = "google";

    /** Google Places API key. */
    private String googleApiKey = "";

    /** Base URL for Google Places API (New). */
    private String googlePlacesBaseUrl = "https://places.googleapis.com";

    /** Public base URL exposed by nginx for downloaded images. */
    private String publicBaseUrl = "http://localhost/img";

    /** Absolute filesystem root where nginx serves images. */
    private String downloadRootDir = "/Users/ringwu/dockers/nginx/img";

    /** Relative directory under the nginx image root. */
    private String relativeDir = "classic-plan";

    /** Max number of classic plans processed per run. */
    private int maxPlansPerRun = 10;

    /** Max candidate locations searched per classic plan. 0 means all locations. */
    private int maxCandidateLocationsPerPlan = 0;

    /** Minimum number of images required for one location to be considered complete. */
    private int minImagesPerLocation = 3;

    /** Best-effort upper bound of images downloaded for one location. */
    private int maxImagesPerLocation = 5;

    /** Retry backoff after a failed sync. */
    private int retryBackoffMinutes = 30;

    /** Search radius for Google Places text search bias. */
    private int searchRadiusMeters = 5000;

    /** Max width requested from image providers when supported. */
    private int maxWidthPx = 1600;

    /** HTTP connect timeout for image provider requests. */
    private int connectTimeoutMs = 5000;

    /** HTTP read timeout for image provider requests. */
    private int readTimeoutMs = 30000;
}
