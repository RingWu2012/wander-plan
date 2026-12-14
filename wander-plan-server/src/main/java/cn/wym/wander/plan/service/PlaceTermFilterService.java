package cn.wym.wander.plan.service;

import cn.wym.wander.plan.config.PlanProperties;
import lombok.extern.slf4j.Slf4j;
import org.springframework.core.io.Resource;
import org.springframework.core.io.ResourceLoader;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;

import javax.annotation.PostConstruct;
import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashSet;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;

@Slf4j
@Service
public class PlaceTermFilterService {

    private static final List<String> DEFAULT_GENERIC_TERMS = Arrays.asList(
            "川西", "川西地区", "南疆", "南疆地区", "北疆", "北疆地区",
            "东北", "东北地区", "华北", "华北地区", "华东", "华东地区",
            "华南", "华南地区", "华中", "华中地区", "西北", "西北地区",
            "西南", "西南地区", "江南", "江南地区", "中原", "中原地区"
    );

    private final PlanProperties properties;
    private final ResourceLoader resourceLoader;

    private volatile Set<String> dictionaryTerms = new HashSet<>();

    public PlaceTermFilterService(PlanProperties properties, ResourceLoader resourceLoader) {
        this.properties = properties;
        this.resourceLoader = resourceLoader;
    }

    @PostConstruct
    public void init() {
        this.dictionaryTerms = loadDictionaryTerms();
        log.info("Loaded {} generic region terms for place filtering", dictionaryTerms.size());
    }

    public List<String> filterPlaces(List<String> places) {
        List<String> input = places == null ? new ArrayList<String>() : places;
        if (!properties.getFilter().isEnabled() || input.isEmpty()) {
            return new ArrayList<>(input);
        }

        Set<String> allowTerms = normalizeSet(properties.getFilter().getAllowTerms());
        Set<String> blockedTerms = new HashSet<>(dictionaryTerms);
        blockedTerms.addAll(normalizeSet(properties.getFilter().getExtraBlockTerms()));

        List<String> output = new ArrayList<>();
        List<String> removed = new ArrayList<>();
        for (String place : input) {
            String normalized = normalize(place);
            if (!StringUtils.hasText(normalized)) {
                continue;
            }
            if (allowTerms.contains(normalized) || !blockedTerms.contains(normalized)) {
                output.add(place);
            } else {
                removed.add(place);
            }
        }

        if (!removed.isEmpty()) {
            log.info("Filtered generic region terms from route request: {}", removed);
        }
        return output;
    }

    private Set<String> loadDictionaryTerms() {
        Set<String> loaded = new LinkedHashSet<>();
        String path = properties.getFilter().getDictionaryPath();
        String location = StringUtils.hasText(path) ? path.trim() : "classpath:dict/generic_regions.txt";
        if (!location.startsWith("classpath:") && !location.startsWith("file:")) {
            location = "classpath:" + location;
        }

        try {
            Resource resource = resourceLoader.getResource(location);
            if (!resource.exists()) {
                log.warn("Generic region dictionary not found at {}, fallback to defaults", location);
                return normalizeSet(DEFAULT_GENERIC_TERMS);
            }
            try (BufferedReader reader = new BufferedReader(
                    new InputStreamReader(resource.getInputStream(), StandardCharsets.UTF_8))) {
                String line;
                while ((line = reader.readLine()) != null) {
                    String value = line.trim();
                    if (value.isEmpty() || value.startsWith("#")) {
                        continue;
                    }
                    String normalized = normalize(value);
                    if (StringUtils.hasText(normalized)) {
                        loaded.add(normalized);
                    }
                }
            }
        } catch (Exception e) {
            log.warn("Failed to load dictionary from {}, fallback to defaults: {}", location, e.getMessage());
            return normalizeSet(DEFAULT_GENERIC_TERMS);
        }

        if (loaded.isEmpty()) {
            return normalizeSet(DEFAULT_GENERIC_TERMS);
        }
        return loaded;
    }

    private Set<String> normalizeSet(List<String> terms) {
        Set<String> result = new LinkedHashSet<>();
        if (terms == null) {
            return result;
        }
        for (String term : terms) {
            String normalized = normalize(term);
            if (StringUtils.hasText(normalized)) {
                result.add(normalized);
            }
        }
        return result;
    }

    private String normalize(String input) {
        if (!StringUtils.hasText(input)) {
            return "";
        }
        String trimmed = input.trim().toLowerCase();
        return trimmed.replaceAll("[\\s,，.。!！?？;；:：()（）\\[\\]【】{}\"'`·•-]", "");
    }
}
