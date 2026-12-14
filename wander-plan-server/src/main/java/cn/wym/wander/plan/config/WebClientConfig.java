package cn.wym.wander.plan.config;

import lombok.RequiredArgsConstructor;
import org.springframework.boot.web.client.RestTemplateBuilder;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.client.RestTemplate;

import java.time.Duration;

@Configuration
@RequiredArgsConstructor
public class WebClientConfig {
    private final PlanProperties properties;

    @Bean("vroomTemplate")
    public RestTemplate vroomTemplate(RestTemplateBuilder builder) {
        return builder.rootUri(properties.getVroom().getBaseUrl()).build();
    }

    @Bean("hanlpTemplate")
    public RestTemplate hanlpTemplate(RestTemplateBuilder builder) {
        return builder.rootUri(properties.getHanlp().getBaseUrl()).build();
    }

    @Bean("photonTemplate")
    public RestTemplate photonTemplate(RestTemplateBuilder builder) {
        return builder.rootUri(properties.getPhoton().getBaseUrl()).build();
    }

    @Bean("llmTemplate")
    public RestTemplate llmTemplate(RestTemplateBuilder builder) {
        PlanProperties.Llm llm = properties.getLlm();
        return builder
                .rootUri(llm.getBaseUrl())
                .setConnectTimeout(Duration.ofSeconds(10))
                .setReadTimeout(Duration.ofSeconds(llm.getTimeoutSeconds()))
                .build();
    }

    @Bean("valhallaTemplate")
    public RestTemplate valhallaTemplate(RestTemplateBuilder builder) {
        return builder
                .rootUri(properties.getValhalla().getBaseUrl())
                .setConnectTimeout(Duration.ofSeconds(5))
                .setReadTimeout(Duration.ofSeconds(10))
                .build();
    }
}

