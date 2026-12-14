package cn.wym.wander.plan.config;

import lombok.Data;
import org.springframework.boot.context.properties.ConfigurationProperties;

import java.util.ArrayList;
import java.util.List;

@Data
@ConfigurationProperties(prefix = "plan")
public class PlanProperties {
    private Nominatim nominatim = new Nominatim();
    private Vroom vroom = new Vroom();
    private Google google = new Google();
    private Cache cache = new Cache();
    private Routing routing = new Routing();
    private Hanlp hanlp = new Hanlp();
    private Photon photon = new Photon();
    private Llm llm = new Llm();
    private Valhalla valhalla = new Valhalla();
    private Filter filter = new Filter();

    @Data
    public static class Nominatim {
        private String baseUrl;
        private String acceptLanguage;
        private String userAgent;
        private int limit = 1;
    }

    @Data
    public static class Vroom {
        private String baseUrl;
    }

    @Data
    public static class Google {
        private String baseUrl = "https://maps.googleapis.com";
        private String apiKey;
    }

    @Data
    public static class Cache {
        private int multiTtlDays = 7;
        private int placeDecoderTtlDays = 90;
        private int shortestPathTtlDays = 7;
        private int classicPlanTtlDays = 1;
        /** 统一缓存有效期（秒），每次命中后自动续期 */
        private int ttlSeconds = 86400;
        /** HanLP 地名提取结果缓存有效期（秒）。 */
        private int hanlpTtlSeconds = 86400;
        /** 分段 geometry 缓存有效期（秒）。 */
        private int geometryTtlSeconds = 604800;
    }

    @Data
    public static class Routing {
        private boolean closedLoop = true;
        /** Default stay time for each place when step service is missing. */
        private int defaultStayMinutes = 60;
        /** Max total time budget (driving + stay) for one day. */
        private double maxDayHours = 8.0;
        /** Max driving distance for one day. */
        private double maxDayDriveKm = 300.0;
    }

    @Data
    public static class Hanlp {
        private String baseUrl = "http://localhost:8000";
    }

    @Data
    public static class Photon {
        private String baseUrl = "http://localhost:2322";
        private int limit = 1;
    }

    @Data
    public static class Llm {
        private String baseUrl = "https://api.openai.com";
        private String apiKey = "";
        private String model = "gpt-4o-mini";
        /** Max tokens for the plan generation response. */
        private int maxTokens = 4096;
        /** Request timeout in seconds. */
        private int timeoutSeconds = 60;
    }

    @Data
    public static class Valhalla {
        private String baseUrl = "http://localhost:8002";
        /** Costing model used for matrix reachability check. */
        private String costing = "auto";
    }

    @Data
    public static class Filter {
        /** Whether to filter generic region aliases from extracted places. */
        private boolean enabled = true;
        /** Classpath/file path for generic region dictionary. */
        private String dictionaryPath = "classpath:dict/generic_regions.txt";
        /** Explicit allow-list terms, overriding dictionary filtering. */
        private List<String> allowTerms = new ArrayList<>();
        /** Extra block-list terms appended to dictionary. */
        private List<String> extraBlockTerms = new ArrayList<>();
    }
}
