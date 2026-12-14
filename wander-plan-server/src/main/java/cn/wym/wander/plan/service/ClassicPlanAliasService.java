package cn.wym.wander.plan.service;

import cn.wym.wander.plan.dto.classic.ClassicPlanAliasPageResult;
import cn.wym.wander.plan.dto.classic.ClassicPlanAliasRequest;
import cn.wym.wander.plan.dto.classic.ClassicPlanAliasVO;
import cn.wym.wander.plan.entity.ClassicPlanAlias;
import cn.wym.wander.plan.exception.BusinessException;
import cn.wym.wander.plan.mapper.ClassicPlanAliasMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;

import javax.annotation.PostConstruct;
import java.text.Normalizer;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;

@Slf4j
@Service
@RequiredArgsConstructor
public class ClassicPlanAliasService {

    private final ClassicPlanAliasMapper classicPlanAliasMapper;

    private volatile Map<String, List<String>> activeAliasMap = Collections.emptyMap();

    @PostConstruct
    public void init() {
        refreshSnapshot();
    }

    public ClassicPlanAliasPageResult listAliases(int page, int pageSize, String keyword) {
        int safePage = Math.max(page, 1);
        int safeSize = Math.max(1, Math.min(pageSize, 100));
        String trimmedKeyword = StringUtils.hasText(keyword) ? keyword.trim() : null;
        long total = classicPlanAliasMapper.count(trimmedKeyword);
        int offset = (safePage - 1) * safeSize;
        List<ClassicPlanAliasVO> items = new ArrayList<ClassicPlanAliasVO>();
        for (ClassicPlanAlias alias : classicPlanAliasMapper.selectPage(trimmedKeyword, offset, safeSize)) {
            items.add(toVO(alias));
        }
        return new ClassicPlanAliasPageResult(items, total, safePage, safeSize, (long) safePage * safeSize < total);
    }

    public ClassicPlanAliasVO createAlias(ClassicPlanAliasRequest request) {
        ClassicPlanAlias entity = buildEntity(null, request);
        assertUnique(entity.getNormalizedAlias(), null);
        classicPlanAliasMapper.insert(entity);
        refreshSnapshot();
        return toVO(mustGet(entity.getId()));
    }

    public ClassicPlanAliasVO updateAlias(Long id, ClassicPlanAliasRequest request) {
        ClassicPlanAlias current = mustGet(id);
        ClassicPlanAlias entity = buildEntity(id, request);
        assertUnique(entity.getNormalizedAlias(), current.getId());
        classicPlanAliasMapper.update(entity);
        refreshSnapshot();
        return toVO(mustGet(id));
    }

    public void deleteAlias(Long id) {
        mustGet(id);
        classicPlanAliasMapper.deleteById(id);
        refreshSnapshot();
    }

    public Map<String, List<String>> getActiveAliasMap() {
        return activeAliasMap;
    }

    public void refreshSnapshot() {
        Map<String, List<String>> snapshot = new LinkedHashMap<String, List<String>>();
        try {
            for (ClassicPlanAlias entity : classicPlanAliasMapper.selectAllEnabled()) {
                List<String> keywords = parseKeywords(entity.getKeywordsText());
                if (keywords.isEmpty()) {
                    continue;
                }
                snapshot.put(entity.getNormalizedAlias(), keywords);
            }
        } catch (Exception e) {
            log.warn("Failed to refresh classic plan alias snapshot, fallback to empty DB alias set: {}", e.getMessage());
        }
        activeAliasMap = Collections.unmodifiableMap(snapshot);
        log.info("Refreshed classic plan alias snapshot, active aliases={}", activeAliasMap.size());
    }

    private ClassicPlanAlias buildEntity(Long id, ClassicPlanAliasRequest request) {
        String alias = clean(request.getAlias());
        if (!StringUtils.hasText(alias)) {
            throw new BusinessException(400, "alias cannot be blank");
        }
        List<String> keywords = parseKeywords(request.getKeywordsText());
        if (keywords.isEmpty()) {
            throw new BusinessException(400, "keywordsText must contain at least one keyword");
        }

        ClassicPlanAlias entity = new ClassicPlanAlias();
        entity.setId(id);
        entity.setAlias(alias);
        entity.setNormalizedAlias(normalize(alias));
        entity.setKeywordsText(String.join(",", keywords));
        entity.setEnabled(request.getEnabled() == null || request.getEnabled());
        entity.setPriority(request.getPriority() == null ? 0 : request.getPriority());
        entity.setNote(cleanNullable(request.getNote()));
        return entity;
    }

    private void assertUnique(String normalizedAlias, Long selfId) {
        ClassicPlanAlias existing = classicPlanAliasMapper.selectByNormalizedAlias(normalizedAlias);
        if (existing == null) {
            return;
        }
        if (selfId != null && selfId.equals(existing.getId())) {
            return;
        }
        throw new BusinessException(409, "alias already exists: " + existing.getAlias());
    }

    private ClassicPlanAlias mustGet(Long id) {
        ClassicPlanAlias entity = classicPlanAliasMapper.selectById(id);
        if (entity == null) {
            throw new BusinessException(404, "classic plan alias not found: " + id);
        }
        return entity;
    }

    private ClassicPlanAliasVO toVO(ClassicPlanAlias entity) {
        ClassicPlanAliasVO vo = new ClassicPlanAliasVO();
        vo.setId(entity.getId());
        vo.setAlias(entity.getAlias());
        vo.setNormalizedAlias(entity.getNormalizedAlias());
        vo.setKeywords(parseKeywords(entity.getKeywordsText()));
        vo.setKeywordsText(entity.getKeywordsText());
        vo.setEnabled(Boolean.TRUE.equals(entity.getEnabled()));
        vo.setPriority(entity.getPriority() == null ? 0 : entity.getPriority());
        vo.setNote(entity.getNote());
        vo.setCreatedAt(entity.getCreatedAt() == null ? null : entity.getCreatedAt().toString());
        vo.setUpdatedAt(entity.getUpdatedAt() == null ? null : entity.getUpdatedAt().toString());
        return vo;
    }

    private List<String> parseKeywords(String text) {
        if (!StringUtils.hasText(text)) {
            return Collections.emptyList();
        }
        String normalized = Normalizer.normalize(text, Normalizer.Form.NFKC);
        String[] pieces = normalized.split("[,，\\n\\r\\t]+");
        LinkedHashSet<String> values = new LinkedHashSet<>();
        for (String piece : pieces) {
            String cleaned = clean(piece);
            if (StringUtils.hasText(cleaned)) {
                values.add(cleaned);
            }
        }
        return new ArrayList<>(values);
    }

    private String clean(String value) {
        if (!StringUtils.hasText(value)) {
            return null;
        }
        String normalized = Normalizer.normalize(value, Normalizer.Form.NFKC);
        String trimmed = normalized.trim();
        return trimmed.isEmpty() ? null : trimmed;
    }

    private String cleanNullable(String value) {
        String cleaned = clean(value);
        return cleaned == null ? "" : cleaned;
    }

    private String normalize(String value) {
        if (!StringUtils.hasText(value)) {
            return "";
        }
        return Normalizer.normalize(value, Normalizer.Form.NFKC)
                .trim()
                .toLowerCase(Locale.ROOT)
                .replaceAll("[\\s,，.。!！?？;；:：()（）\\[\\]【】{}\"'`·•_\\-]+", "");
    }
}
