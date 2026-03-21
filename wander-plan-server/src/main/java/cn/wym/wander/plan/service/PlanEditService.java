package cn.wym.wander.plan.service;

import cn.wym.wander.plan.config.PlanProperties;
import cn.wym.wander.plan.dto.recompute.PlanDraftDetailResponse;
import cn.wym.wander.plan.dto.recompute.PlanDraftPatchRequest;
import cn.wym.wander.plan.dto.recompute.PlanDraftPatchResponse;
import cn.wym.wander.plan.dto.recompute.PlanDraftState;
import cn.wym.wander.plan.dto.recompute.RecomputeDailyAssignment;
import cn.wym.wander.plan.dto.recompute.RecomputeDailyItinerary;
import cn.wym.wander.plan.dto.recompute.RecomputeNotes;
import cn.wym.wander.plan.dto.recompute.RecomputeOptions;
import cn.wym.wander.plan.dto.recompute.RecomputePlace;
import cn.wym.wander.plan.dto.recompute.RecomputePlanData;
import cn.wym.wander.plan.dto.recompute.RecomputePlanRequest;
import cn.wym.wander.plan.dto.recompute.RecomputeRouteSegment;
import cn.wym.wander.plan.exception.BusinessException;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;
import org.springframework.web.client.RestTemplate;

import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;

@Service
public class PlanEditService {

    private static final String DRAFT_KEY_PREFIX = "plan_draft:v1:";
    private static final Duration DRAFT_TTL = Duration.ofDays(30);

    private final RedisTemplate<String, Object> redisTemplate;
    private final RestTemplate valhallaTemplate;
    private final PlanProperties properties;
    private final ObjectMapper objectMapper;

    public PlanEditService(RedisTemplate<String, Object> redisTemplate,
                           @Qualifier("valhallaTemplate") RestTemplate valhallaTemplate,
                           PlanProperties properties,
                           ObjectMapper objectMapper) {
        this.redisTemplate = redisTemplate;
        this.valhallaTemplate = valhallaTemplate;
        this.properties = properties;
        this.objectMapper = objectMapper;
    }

    public RecomputePlanData recompute(RecomputePlanRequest request) {
        String planId = StringUtils.hasText(request.getPlanId())
                ? request.getPlanId().trim()
                : "plan_" + UUID.randomUUID().toString().replace("-", "").substring(0, 12);

        Map<String, RecomputePlace> placeMap = buildPlaceMap(request.getPlaces());
        List<String> order = validateOrder(request.getOrder(), placeMap);
        List<RecomputeDailyAssignment> assignments = normalizeAndValidateAssignments(
                request.getDailyAssignments(), order, placeMap);

        RecomputeOptions options = request.getOptions() == null ? new RecomputeOptions() : request.getOptions();
        List<String> warnings = new ArrayList<>();

        List<RecomputeRouteSegment> routes = new ArrayList<>();
        Map<String, RecomputeRouteSegment> segmentMap = new HashMap<>();
        double driveDuration = 0D;
        double totalDistance = 0D;
        for (int i = 0; i < order.size() - 1; i++) {
            String fromId = order.get(i);
            String toId = order.get(i + 1);
            RecomputePlace from = placeMap.get(fromId);
            RecomputePlace to = placeMap.get(toId);
            SegmentCalc calc = calculateSegment(from, to, options);

            RecomputeRouteSegment seg = new RecomputeRouteSegment();
            seg.setFrom(from.getName());
            seg.setTo(to.getName());
            seg.setFromId(fromId);
            seg.setToId(toId);
            seg.setDuration(round2(calc.durationHours));
            seg.setDistance(round2(calc.distanceKm));
            seg.setGeometry(calc.geometry);
            routes.add(seg);
            segmentMap.put(pairKey(fromId, toId), seg);

            driveDuration += calc.durationHours;
            totalDistance += calc.distanceKm;
        }

        double stayDuration = 0D;
        for (String placeId : order) {
            stayDuration += normalizeStay(placeMap.get(placeId).getStayDuration());
        }
        double totalDuration = driveDuration + stayDuration;

        List<RecomputeDailyItinerary> daily = buildDailyItineraries(assignments, placeMap, segmentMap);

        PlanDraftState state = loadDraftState(planId);
        int revision = nextRevision(state, request.getBaseRevision());
        PlanDraftState toSave = new PlanDraftState();
        toSave.setPlanId(planId);
        toSave.setRevision(revision);
        toSave.setOrder(order);
        toSave.setDailyAssignments(assignments);
        toSave.setNotes(request.getNotes());
        toSave.setUpdatedAt(Instant.now().toString());
        saveDraftState(planId, toSave);

        RecomputePlanData data = new RecomputePlanData();
        data.setPlanId(planId);
        data.setRevision(revision);
        data.setOrder(order);
        data.setTotalDuration(round2(totalDuration));
        data.setTotalDistance(round2(totalDistance));
        data.setRoutes(routes);
        data.setDailyItineraries(daily);
        data.setWarnings(warnings);
        return data;
    }

    public PlanDraftPatchResponse patchDraft(String planId, PlanDraftPatchRequest request) {
        if (!StringUtils.hasText(planId)) {
            throw new BusinessException(400, "planId is required");
        }

        String trimmedPlanId = planId.trim();
        PlanDraftState existing = loadDraftState(trimmedPlanId);
        if (existing == null && request.getBaseRevision() != null && request.getBaseRevision() > 0) {
            throw new BusinessException(409, "revision conflict");
        }
        if (existing != null && request.getBaseRevision() != null
                && request.getBaseRevision().intValue() != existing.getRevision()) {
            throw new BusinessException(409, "revision conflict");
        }

        validateDraftAssignments(request.getOrder(), request.getDailyAssignments());

        int revision = existing == null ? 1 : existing.getRevision() + 1;
        PlanDraftState state = existing == null ? new PlanDraftState() : existing;
        state.setPlanId(trimmedPlanId);
        state.setRevision(revision);
        state.setOrder(new ArrayList<>(request.getOrder()));
        state.setDailyAssignments(request.getDailyAssignments());
        state.setNotes(request.getNotes());
        state.setUpdatedAt(Instant.now().toString());
        saveDraftState(trimmedPlanId, state);

        PlanDraftPatchResponse resp = new PlanDraftPatchResponse();
        resp.setPlanId(trimmedPlanId);
        resp.setRevision(revision);
        resp.setUpdatedAt(state.getUpdatedAt());
        return resp;
    }

    public PlanDraftDetailResponse getDraft(String planId) {
        if (!StringUtils.hasText(planId)) {
            throw new BusinessException(400, "planId is required");
        }
        PlanDraftState state = loadDraftState(planId.trim());
        if (state == null) {
            throw new BusinessException(404, "draft not found");
        }

        PlanDraftDetailResponse resp = new PlanDraftDetailResponse();
        resp.setPlanId(state.getPlanId());
        resp.setRevision(state.getRevision());
        resp.setOrder(state.getOrder());
        resp.setDailyAssignments(state.getDailyAssignments());
        resp.setNotes(state.getNotes());
        return resp;
    }

    private Map<String, RecomputePlace> buildPlaceMap(List<RecomputePlace> places) {
        if (places == null || places.isEmpty()) {
            throw new BusinessException(400, "places cannot be empty");
        }
        Map<String, RecomputePlace> map = new LinkedHashMap<>();
        for (RecomputePlace place : places) {
            if (place == null || !StringUtils.hasText(place.getId()) || !StringUtils.hasText(place.getName())
                    || place.getLatitude() == null || place.getLongitude() == null) {
                throw new BusinessException(400, "invalid place item");
            }
            String id = place.getId().trim();
            if (map.containsKey(id)) {
                throw new BusinessException(400, "duplicate place id: " + id);
            }
            place.setId(id);
            map.put(id, place);
        }
        return map;
    }

    private List<String> validateOrder(List<String> order, Map<String, RecomputePlace> placeMap) {
        if (order == null || order.isEmpty()) {
            throw new BusinessException(400, "order cannot be empty");
        }
        List<String> normalized = new ArrayList<>();
        Set<String> seen = new HashSet<>();
        for (String placeId : order) {
            if (!StringUtils.hasText(placeId)) {
                throw new BusinessException(400, "order contains empty place id");
            }
            String id = placeId.trim();
            if (!placeMap.containsKey(id)) {
                throw new BusinessException(400, "order contains unknown place id: " + id);
            }
            if (!seen.add(id)) {
                throw new BusinessException(400, "order contains duplicated place id: " + id);
            }
            normalized.add(id);
        }
        return normalized;
    }

    private List<RecomputeDailyAssignment> normalizeAndValidateAssignments(
            List<RecomputeDailyAssignment> dailyAssignments,
            List<String> order,
            Map<String, RecomputePlace> placeMap) {
        if (dailyAssignments == null || dailyAssignments.isEmpty()) {
            RecomputeDailyAssignment oneDay = new RecomputeDailyAssignment();
            oneDay.setDay(1);
            oneDay.setPlaceIds(new ArrayList<>(order));
            return Collections.singletonList(oneDay);
        }

        List<RecomputeDailyAssignment> copied = new ArrayList<>();
        Set<String> orderSet = new HashSet<>(order);
        Set<String> seen = new HashSet<>();
        for (RecomputeDailyAssignment assignment : dailyAssignments) {
            if (assignment == null || assignment.getDay() == null || assignment.getPlaceIds() == null
                    || assignment.getPlaceIds().isEmpty()) {
                throw new BusinessException(400, "invalid dailyAssignments item");
            }
            RecomputeDailyAssignment row = new RecomputeDailyAssignment();
            row.setDay(assignment.getDay());
            row.setPlaceIds(new ArrayList<>(assignment.getPlaceIds()));
            copied.add(row);
            for (String pid : row.getPlaceIds()) {
                if (!StringUtils.hasText(pid) || !orderSet.contains(pid)) {
                    throw new BusinessException(422, "dailyAssignments contain unknown place id: " + pid);
                }
                if (!seen.add(pid)) {
                    throw new BusinessException(422, "dailyAssignments contain duplicate place id: " + pid);
                }
                if (!placeMap.containsKey(pid)) {
                    throw new BusinessException(422, "dailyAssignments contain missing place: " + pid);
                }
            }
        }
        if (seen.size() != order.size()) {
            throw new BusinessException(422, "dailyAssignments must cover all places exactly once");
        }
        copied.sort(Comparator.comparingInt(RecomputeDailyAssignment::getDay));
        return copied;
    }

    private List<RecomputeDailyItinerary> buildDailyItineraries(
            List<RecomputeDailyAssignment> assignments,
            Map<String, RecomputePlace> placeMap,
            Map<String, RecomputeRouteSegment> segmentMap) {
        List<RecomputeDailyItinerary> result = new ArrayList<>();
        for (RecomputeDailyAssignment assignment : assignments) {
            RecomputeDailyItinerary day = new RecomputeDailyItinerary();
            day.setDay(assignment.getDay());
            day.setPlaceIds(new ArrayList<>(assignment.getPlaceIds()));

            List<String> placeNames = new ArrayList<>();
            double stay = 0D;
            for (String pid : assignment.getPlaceIds()) {
                RecomputePlace place = placeMap.get(pid);
                if (place == null) {
                    throw new BusinessException(422, "dailyAssignments contain missing place: " + pid);
                }
                placeNames.add(place.getName());
                stay += normalizeStay(place.getStayDuration());
            }
            day.setPlaces(placeNames);

            List<RecomputeRouteSegment> routes = new ArrayList<>();
            double drive = 0D;
            double distance = 0D;
            for (int i = 0; i < assignment.getPlaceIds().size() - 1; i++) {
                String fromId = assignment.getPlaceIds().get(i);
                String toId = assignment.getPlaceIds().get(i + 1);
                RecomputeRouteSegment seg = segmentMap.get(pairKey(fromId, toId));
                if (seg == null) {
                    throw new BusinessException(422,
                            "dailyAssignments conflict with order around " + fromId + " -> " + toId);
                }
                routes.add(seg);
                drive += seg.getDuration();
                distance += seg.getDistance();
            }

            day.setRoutes(routes);
            day.setDriveDuration(round2(drive));
            day.setStayDuration(round2(stay));
            day.setTotalDistance(round2(distance));
            day.setTotalDuration(round2(drive + stay));
            result.add(day);
        }
        return result;
    }

    private void validateDraftAssignments(List<String> order, List<RecomputeDailyAssignment> dailyAssignments) {
        if (order == null || order.isEmpty()) {
            throw new BusinessException(400, "order cannot be empty");
        }
        if (dailyAssignments == null || dailyAssignments.isEmpty()) {
            return;
        }
        Set<String> orderSet = new HashSet<>(order);
        Set<String> seen = new HashSet<>();
        for (RecomputeDailyAssignment assignment : dailyAssignments) {
            if (assignment == null || assignment.getDay() == null || assignment.getPlaceIds() == null) {
                throw new BusinessException(400, "invalid dailyAssignments item");
            }
            for (String pid : assignment.getPlaceIds()) {
                if (!StringUtils.hasText(pid) || !orderSet.contains(pid)) {
                    throw new BusinessException(422, "dailyAssignments contain unknown place id: " + pid);
                }
                if (!seen.add(pid)) {
                    throw new BusinessException(422, "dailyAssignments contain duplicate place id: " + pid);
                }
            }
        }
        if (seen.size() != order.size()) {
            throw new BusinessException(422, "dailyAssignments must cover all places exactly once");
        }
    }

    private SegmentCalc calculateSegment(RecomputePlace from, RecomputePlace to, RecomputeOptions options) {
        Map<String, Object> body = new LinkedHashMap<>();
        List<Map<String, Double>> locations = new ArrayList<>();
        Map<String, Double> p1 = new LinkedHashMap<>();
        p1.put("lon", from.getLongitude());
        p1.put("lat", from.getLatitude());
        locations.add(p1);
        Map<String, Double> p2 = new LinkedHashMap<>();
        p2.put("lon", to.getLongitude());
        p2.put("lat", to.getLatitude());
        locations.add(p2);

        body.put("locations", locations);
        body.put("costing", properties.getValhalla().getCosting());
        body.put("units", "kilometers");
        body.put("shape_format", resolveShapeFormat(options));

        HttpHeaders headers = new HttpHeaders();
        headers.setContentType(MediaType.APPLICATION_JSON);
        HttpEntity<Map<String, Object>> req = new HttpEntity<>(body, headers);

        try {
            @SuppressWarnings("unchecked")
            Map<String, Object> resp = valhallaTemplate.postForObject("/route", req, Map.class);
            if (resp == null) {
                throw new BusinessException(503, "routing service unavailable");
            }
            return parseSegment(resp, options);
        } catch (BusinessException ex) {
            throw ex;
        } catch (Exception ex) {
            throw new BusinessException(503, "routing service unavailable: " + ex.getMessage());
        }
    }

    @SuppressWarnings("unchecked")
    private SegmentCalc parseSegment(Map<String, Object> response, RecomputeOptions options) {
        double distanceKm = 0D;
        double durationHours = 0D;
        String geometry = null;

        Object tripRaw = response.get("trip");
        if (tripRaw instanceof Map) {
            Map<String, Object> trip = (Map<String, Object>) tripRaw;
            Object summaryRaw = trip.get("summary");
            if (summaryRaw instanceof Map) {
                Map<String, Object> summary = (Map<String, Object>) summaryRaw;
                distanceKm = toDouble(summary.get("length"));
                durationHours = toDouble(summary.get("time")) / 3600D;
            }

            if (Boolean.TRUE.equals(options.getReturnGeometry())) {
                Object legsRaw = trip.get("legs");
                if (legsRaw instanceof List && !((List<?>) legsRaw).isEmpty()
                        && ((List<?>) legsRaw).get(0) instanceof Map) {
                    Map<String, Object> leg0 = (Map<String, Object>) ((List<?>) legsRaw).get(0);
                    geometry = toStringValue(leg0.get("shape"));
                }
                if (!StringUtils.hasText(geometry)) {
                    geometry = toStringValue(trip.get("shape"));
                }
            }
        }

        if (distanceKm <= 0 || durationHours <= 0) {
            Object routesRaw = response.get("routes");
            if (routesRaw instanceof List && !((List<?>) routesRaw).isEmpty()
                    && ((List<?>) routesRaw).get(0) instanceof Map) {
                Map<String, Object> first = (Map<String, Object>) ((List<?>) routesRaw).get(0);
                if (distanceKm <= 0) {
                    distanceKm = toDouble(first.get("distance")) / 1000D;
                }
                if (durationHours <= 0) {
                    durationHours = toDouble(first.get("duration")) / 3600D;
                }
                if (Boolean.TRUE.equals(options.getReturnGeometry()) && !StringUtils.hasText(geometry)) {
                    geometry = toStringValue(first.get("geometry"));
                }
            }
        }

        if (distanceKm <= 0 && durationHours <= 0) {
            throw new BusinessException(503, "invalid routing response");
        }

        SegmentCalc calc = new SegmentCalc();
        calc.distanceKm = distanceKm;
        calc.durationHours = durationHours;
        calc.geometry = Boolean.TRUE.equals(options.getReturnGeometry()) ? geometry : null;
        return calc;
    }

    private int nextRevision(PlanDraftState existing, Integer baseRevision) {
        if (existing == null) {
            if (baseRevision != null && baseRevision > 0) {
                throw new BusinessException(409, "revision conflict");
            }
            return 1;
        }
        if (baseRevision != null && baseRevision.intValue() != existing.getRevision()) {
            throw new BusinessException(409, "revision conflict");
        }
        return existing.getRevision() + 1;
    }

    private PlanDraftState loadDraftState(String planId) {
        Object cached = redisTemplate.opsForValue().get(draftKey(planId));
        if (cached == null) {
            return null;
        }
        return objectMapper.convertValue(cached, PlanDraftState.class);
    }

    private void saveDraftState(String planId, PlanDraftState state) {
        redisTemplate.opsForValue().set(draftKey(planId), state, DRAFT_TTL);
    }

    private String draftKey(String planId) {
        return DRAFT_KEY_PREFIX + planId;
    }

    private String pairKey(String fromId, String toId) {
        return fromId + "->" + toId;
    }

    private String resolveShapeFormat(RecomputeOptions options) {
        Integer precision = options.getGeometryPrecision();
        if (precision != null && precision.intValue() >= 6) {
            return "polyline6";
        }
        return "polyline5";
    }

    private double normalizeStay(Double stayHours) {
        if (stayHours == null || stayHours.doubleValue() <= 0D) {
            return 1D;
        }
        return stayHours.doubleValue();
    }

    private double round2(double v) {
        return Math.round(v * 100D) / 100D;
    }

    private double toDouble(Object value) {
        if (value == null) {
            return 0D;
        }
        if (value instanceof Number) {
            return ((Number) value).doubleValue();
        }
        try {
            return Double.parseDouble(String.valueOf(value));
        } catch (NumberFormatException ignored) {
            return 0D;
        }
    }

    private String toStringValue(Object value) {
        return value == null ? null : String.valueOf(value);
    }

    private static class SegmentCalc {
        private double distanceKm;
        private double durationHours;
        private String geometry;
    }
}
