package cn.wym.wander.plan.service;

import cn.wym.wander.plan.dto.Coordinate;
import cn.wym.wander.plan.dto.DailyItinerary;
import cn.wym.wander.plan.dto.PlanResponse;
import cn.wym.wander.plan.dto.RouteSegment;
import cn.wym.wander.plan.dto.classic.DailyItineraryVO;
import cn.wym.wander.plan.dto.classic.LocationVO;
import cn.wym.wander.plan.dto.classic.PointVO;
import cn.wym.wander.plan.dto.classic.RouteVO;
import cn.wym.wander.plan.dto.classic.TravelPlanDetail;
import cn.wym.wander.plan.entity.ClassicPlan;
import cn.wym.wander.plan.mapper.ClassicPlanMapper;
import cn.wym.wander.plan.util.PolylineUtil;
import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.extern.slf4j.Slf4j;
import org.springframework.core.io.Resource;
import org.springframework.core.io.ResourceLoader;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;

import javax.annotation.PostConstruct;
import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.stream.Collectors;

@Slf4j
@Service
public class ClassicPlanResolverService {

    private static final String ALIAS_DICT_PATH = "classpath:dict/classic_plan_aliases.txt";
    private static final Pattern ROUTE_NUMBER_PATTERN = Pattern.compile("(?i)g?\\d{3,4}");

    private final ClassicPlanMapper classicPlanMapper;
    private final ClassicPlanAliasService classicPlanAliasService;
    private final ObjectMapper objectMapper;
    private final ResourceLoader resourceLoader;

    private volatile Map<String, List<String>> fileAliasMap = Collections.emptyMap();

    public ClassicPlanResolverService(ClassicPlanMapper classicPlanMapper,
                                      ClassicPlanAliasService classicPlanAliasService,
                                      ObjectMapper objectMapper,
                                      ResourceLoader resourceLoader) {
        this.classicPlanMapper = classicPlanMapper;
        this.classicPlanAliasService = classicPlanAliasService;
        this.objectMapper = objectMapper;
        this.resourceLoader = resourceLoader;
    }

    @PostConstruct
    public void init() {
        this.fileAliasMap = loadAliasMap();
        log.info("Loaded {} classic plan file alias entries", fileAliasMap.size());
    }

    public PlanResponse resolvePlan(String text, List<String> extractedTerms) {
        List<String> keywords = buildSearchKeywords(text, extractedTerms);
        if (keywords.isEmpty()) {
            return null;
        }

        List<ClassicPlan> candidates = classicPlanMapper.searchByKeywords(keywords, 12);
        if (candidates == null || candidates.isEmpty()) {
            log.debug("Classic plan fallback miss, text='{}', keywords={}", text, keywords);
            return null;
        }

        ClassicPlan best = null;
        int bestScore = 0;
        for (ClassicPlan candidate : candidates) {
            int score = scoreCandidate(candidate, keywords);
            if (score > bestScore) {
                best = candidate;
                bestScore = score;
            }
        }

        if (best == null || bestScore < 60) {
            log.debug("Classic plan fallback rejected, text='{}', keywords={}, bestScore={}",
                    text, keywords, bestScore);
            return null;
        }

        PlanResponse response = toPlanResponse(best);
        if (response == null) {
            return null;
        }

        log.info("Classic plan fallback hit: text='{}', keywords={}, planId={}, title='{}', score={}",
                text, keywords, best.getId(), best.getTitle(), bestScore);
        return response;
    }

    private List<String> buildSearchKeywords(String text, List<String> extractedTerms) {
        LinkedHashSet<String> keywords = new LinkedHashSet<>();
        addKeyword(keywords, text);
        if (extractedTerms != null) {
            for (String term : extractedTerms) {
                addKeyword(keywords, term);
            }
        }

        String raw = StringUtils.hasText(text) ? text.trim() : "";
        if (!raw.isEmpty()) {
            Matcher matcher = ROUTE_NUMBER_PATTERN.matcher(raw);
            while (matcher.find()) {
                addKeyword(keywords, matcher.group());
            }
        }

        List<String> snapshot = new ArrayList<>(keywords);
        Map<String, List<String>> runtimeAliasMap = getRuntimeAliasMap();
        for (String keyword : snapshot) {
            List<String> aliasTerms = runtimeAliasMap.get(normalize(keyword));
            if (aliasTerms == null) {
                continue;
            }
            for (String alias : aliasTerms) {
                addKeyword(keywords, alias);
            }
        }
        return new ArrayList<>(keywords);
    }

    private Map<String, List<String>> getRuntimeAliasMap() {
        Map<String, List<String>> merged = new LinkedHashMap<>(fileAliasMap);
        Map<String, List<String>> dbAliases = classicPlanAliasService.getActiveAliasMap();
        if (dbAliases != null && !dbAliases.isEmpty()) {
            merged.putAll(dbAliases);
        }
        return merged;
    }

    private int scoreCandidate(ClassicPlan candidate, List<String> keywords) {
        SearchCorpus corpus = buildCorpus(candidate);
        int score = 0;
        for (String keyword : keywords) {
            String normalized = normalize(keyword);
            if (!StringUtils.hasText(normalized)) {
                continue;
            }
            if (corpus.title.equals(normalized)) {
                score += 140;
            } else if (corpus.title.startsWith(normalized)) {
                score += 110;
            } else if (corpus.title.contains(normalized)) {
                score += 90;
            }

            if (corpus.description.contains(normalized)) {
                score += 45;
            }
            if (corpus.locationText.contains(normalized)) {
                score += 55;
            }
            if (corpus.planText.contains(normalized)) {
                score += 25;
            }

            if (normalized.matches(".*\\d{3,4}.*") && corpus.title.contains(normalized)) {
                score += 30;
            }
        }
        return score;
    }

    private SearchCorpus buildCorpus(ClassicPlan candidate) {
        String title = normalize(candidate.getTitle());
        String description = normalize(candidate.getDescription());
        String planText = normalize(candidate.getPlanData());
        String locationText = "";
        TravelPlanDetail detail = parsePlan(candidate.getPlanData(), candidate.getId());
        if (detail != null && detail.getLocations() != null) {
            locationText = normalize(detail.getLocations().stream()
                    .map(LocationVO::getName)
                    .filter(StringUtils::hasText)
                    .collect(Collectors.joining(" ")));
        }
        return new SearchCorpus(title, description, locationText, planText);
    }

    private PlanResponse toPlanResponse(ClassicPlan entity) {
        TravelPlanDetail plan = parsePlan(entity.getPlanData(), entity.getId());
        if (plan == null || plan.getLocations() == null || plan.getLocations().isEmpty()) {
            return null;
        }

        List<LocationVO> orderedLocations = new ArrayList<>(plan.getLocations());
        orderedLocations.sort(Comparator.comparingInt(location -> location.getOrder() != null ? location.getOrder() : Integer.MAX_VALUE));

        Map<String, String> nameById = new LinkedHashMap<>();
        for (LocationVO location : orderedLocations) {
            nameById.put(location.getId(), location.getName());
        }

        List<RouteSegment> segments = buildSegments(plan.getRoutes(), nameById);
        Map<String, RouteSegment> segmentById = segments.stream()
                .collect(Collectors.toMap(RouteSegment::getLegId, segment -> segment, (left, right) -> left, LinkedHashMap::new));

        List<DailyItinerary> dailyItineraries = buildDailyItineraries(plan.getDailyItineraries(), nameById, segmentById);
        double totalDistance = segments.stream().mapToDouble(RouteSegment::getDistance).sum();
        double totalDuration = dailyItineraries.isEmpty()
                ? segments.stream().mapToDouble(RouteSegment::getDuration).sum()
                : dailyItineraries.stream().mapToDouble(DailyItinerary::getTotalDuration).sum();

        PlanResponse response = new PlanResponse();
        response.setRouteRevision(StringUtils.hasText(plan.getRouteRevision())
                ? plan.getRouteRevision()
                : buildFallbackRevision(orderedLocations, segments));
        response.setOverviewGeometry(buildOverviewGeometry(plan, orderedLocations, segments));
        response.setOrder(orderedLocations.stream().map(LocationVO::getName).collect(Collectors.toList()));
        response.setOrderedPlaceIds(orderedLocations.stream().map(LocationVO::getId).collect(Collectors.toList()));
        response.setTotalDistance(round2(totalDistance));
        response.setTotalDuration(round2(totalDuration));
        response.setRoutes(segments);
        response.setLegs(new ArrayList<>(segments));
        response.setDailyItineraries(dailyItineraries);
        return response;
    }

    private List<RouteSegment> buildSegments(List<RouteVO> routes, Map<String, String> nameById) {
        if (routes == null || routes.isEmpty()) {
            return Collections.emptyList();
        }

        List<RouteSegment> segments = new ArrayList<>();
        for (RouteVO route : routes) {
            String fromId = route.getFromLocationId();
            String toId = route.getToLocationId();
            if (!StringUtils.hasText(fromId) || !StringUtils.hasText(toId)) {
                continue;
            }

            String geometry = route.getGeometry();
            if (!StringUtils.hasText(geometry)) {
                geometry = encodePoints(route.getPoints());
            }

            RouteSegment segment = new RouteSegment();
            segment.setFromId(fromId);
            segment.setToId(toId);
            segment.setLegId(StringUtils.hasText(route.getId()) ? route.getId() : fromId + "->" + toId);
            segment.setFrom(nameById.getOrDefault(fromId, fromId));
            segment.setTo(nameById.getOrDefault(toId, toId));
            segment.setDistance(round2(route.getDistance()));
            segment.setDuration(round2(route.getDuration() / 60.0));
            segment.setGeometry(geometry);
            segment.setGeometryHash(md5(StringUtils.hasText(geometry) ? geometry : segment.getLegId()));
            segments.add(segment);
        }
        return segments;
    }

    private List<DailyItinerary> buildDailyItineraries(List<DailyItineraryVO> source,
                                                       Map<String, String> nameById,
                                                       Map<String, RouteSegment> segmentById) {
        if (source == null || source.isEmpty()) {
            return Collections.emptyList();
        }

        List<DailyItinerary> days = new ArrayList<>();
        for (DailyItineraryVO item : source) {
            List<String> placeNames = new ArrayList<>();
            if (item.getLocationIds() != null) {
                for (String locationId : item.getLocationIds()) {
                    String name = nameById.get(locationId);
                    if (StringUtils.hasText(name)) {
                        placeNames.add(name);
                    }
                }
            }

            List<RouteSegment> dayRoutes = new ArrayList<>();
            if (item.getRouteIds() != null) {
                for (String routeId : item.getRouteIds()) {
                    RouteSegment segment = segmentById.get(routeId);
                    if (segment != null) {
                        dayRoutes.add(segment);
                    }
                }
            }

            double driveHours = dayRoutes.stream().mapToDouble(RouteSegment::getDuration).sum();
            double totalHours = item.getTotalDuration() / 60.0;

            DailyItinerary day = new DailyItinerary();
            day.setDay(item.getDay());
            day.setPlaces(placeNames);
            day.setRoutes(dayRoutes);
            day.setTotalDuration(round2(totalHours));
            day.setDriveDuration(round2(driveHours));
            day.setStayDuration(round2(Math.max(0, totalHours - driveHours)));
            day.setTotalDistance(round2(dayRoutes.stream().mapToDouble(RouteSegment::getDistance).sum()));
            days.add(day);
        }
        return days;
    }

    private String buildOverviewGeometry(TravelPlanDetail plan,
                                         List<LocationVO> orderedLocations,
                                         List<RouteSegment> segments) {
        return plan.getOverviewGeometry();
    }

    private String buildFallbackRevision(List<LocationVO> orderedLocations, List<RouteSegment> segments) {
        String joined = orderedLocations.stream()
                .map(LocationVO::getId)
                .collect(Collectors.joining(">"))
                + "|"
                + segments.stream().map(RouteSegment::getLegId).collect(Collectors.joining(">"));
        return md5(joined);
    }

    private TravelPlanDetail parsePlan(String planData, String planId) {
        if (!StringUtils.hasText(planData)) {
            return null;
        }
        try {
            return objectMapper.readValue(planData, TravelPlanDetail.class);
        } catch (Exception e) {
            log.warn("Failed to parse classic plan_data for id={}: {}", planId, e.getMessage());
            return null;
        }
    }

    private Map<String, List<String>> loadAliasMap() {
        Map<String, List<String>> aliases = new LinkedHashMap<>();
        try {
            Resource resource = resourceLoader.getResource(ALIAS_DICT_PATH);
            if (!resource.exists()) {
                return aliases;
            }
            try (BufferedReader reader = new BufferedReader(
                    new InputStreamReader(resource.getInputStream(), StandardCharsets.UTF_8))) {
                String line;
                while ((line = reader.readLine()) != null) {
                    String value = line.trim();
                    if (value.isEmpty() || value.startsWith("#")) {
                        continue;
                    }
                    int split = value.indexOf('=');
                    if (split <= 0 || split >= value.length() - 1) {
                        continue;
                    }
                    String alias = normalize(value.substring(0, split));
                    if (!StringUtils.hasText(alias)) {
                        continue;
                    }
                    List<String> terms = new ArrayList<>();
                    for (String term : value.substring(split + 1).split(",")) {
                        if (StringUtils.hasText(term)) {
                            terms.add(term.trim());
                        }
                    }
                    if (!terms.isEmpty()) {
                        aliases.put(alias, terms);
                    }
                }
            }
        } catch (Exception e) {
            log.warn("Failed to load classic plan alias dictionary: {}", e.getMessage());
        }
        return aliases;
    }

    private void addKeyword(Set<String> keywords, String value) {
        if (!StringUtils.hasText(value)) {
            return;
        }
        String trimmed = value.trim();
        if (trimmed.isEmpty() || trimmed.length() > 64) {
            return;
        }
        keywords.add(trimmed);
    }

    private String normalize(String value) {
        if (!StringUtils.hasText(value)) {
            return "";
        }
        return value.trim()
                .toLowerCase(Locale.ROOT)
                .replaceAll("[\\s,，.。!！?？;；:：()（）\\[\\]【】{}\"'`·•_\\-]+", "");
    }

    private String encodePoints(List<PointVO> points) {
        if (points == null || points.size() < 2) {
            return null;
        }
        List<Coordinate> coordinates = new ArrayList<>();
        for (PointVO point : points) {
            coordinates.add(new Coordinate(point.getLongitude(), point.getLatitude()));
        }
        return PolylineUtil.encode(coordinates);
    }

    private double round2(double value) {
        return Math.round(value * 100D) / 100D;
    }

    private String md5(String text) {
        try {
            MessageDigest md = MessageDigest.getInstance("MD5");
            byte[] digest = md.digest(text.getBytes(StandardCharsets.UTF_8));
            StringBuilder builder = new StringBuilder();
            for (byte b : digest) {
                builder.append(String.format("%02x", b));
            }
            return builder.toString();
        } catch (Exception e) {
            return String.valueOf(text.hashCode());
        }
    }

    private static final class SearchCorpus {
        private final String title;
        private final String description;
        private final String locationText;
        private final String planText;

        private SearchCorpus(String title, String description, String locationText, String planText) {
            this.title = title;
            this.description = description;
            this.locationText = locationText;
            this.planText = planText;
        }
    }
}
