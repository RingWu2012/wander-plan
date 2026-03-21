package cn.wym.wander.task.config;

import lombok.Data;
import org.springframework.boot.context.properties.ConfigurationProperties;

@Data
@ConfigurationProperties(prefix = "wander.task.classic-plan-image-sync")
public class ClassicPlanImageSyncProperties {

    /** Whether image sync job is enabled. */
    private boolean enabled = true;

    /** Cron expression for classic plan image sync. */
    private String cron = "0 15 */1 * * ?";

    /** Image provider: auto / foursquare / google. */
    private String provider = "auto";

    /** Foursquare Places API key. */
    private String foursquareApiKey = "";

    /** Base URL for Foursquare Places API v3. */
    private String foursquareBaseUrl = "https://api.foursquare.com";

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

    /** Max candidate locations searched per classic plan. */
    private int maxCandidateLocationsPerPlan = 3;

    /** Retry backoff after a failed sync. */
    private int retryBackoffMinutes = 180;

    /** Search radius for Google Places text search bias. */
    private int searchRadiusMeters = 5000;

    /** Max width requested from image providers when supported. */
    private int maxWidthPx = 1600;

    /** Max Foursquare place candidates searched per location. */
    private int foursquareSearchLimit = 5;

    /** HTTP connect timeout for image provider requests. */
    private int connectTimeoutMs = 5000;

    /** HTTP read timeout for image provider requests. */
    private int readTimeoutMs = 30000;
}
