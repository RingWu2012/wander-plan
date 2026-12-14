package cn.wym.wander.task.job;

import cn.wym.wander.task.config.ClassicPlanImageSyncProperties;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.dao.DataAccessException;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpMethod;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.support.GeneratedKeyHolder;
import org.springframework.jdbc.support.KeyHolder;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestTemplate;

import javax.imageio.ImageIO;
import java.awt.image.BufferedImage;
import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.net.URI;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.StandardCopyOption;
import java.security.MessageDigest;
import java.sql.PreparedStatement;
import java.sql.Statement;
import java.sql.Timestamp;
import java.time.Instant;
import java.time.OffsetDateTime;
import java.time.ZonedDateTime;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

@Slf4j
@Component
public class ClassicPlanImageSyncJob {

    private static final String SQL_ALL_CLASSIC_PLANS =
            "SELECT cp.id, cp.title, cp.cover_image, cp.plan_data::text AS plan_data, cp.created_at, " +
            "s.request_hash AS image_request_hash, s.fail_count AS image_fail_count, " +
            "s.next_retry_at AS image_next_retry_at, s.last_synced_at AS image_last_synced_at, " +
            "a.id AS cover_asset_id, a.public_url AS cover_public_url, a.local_path AS cover_local_path " +
            "FROM t_classic_plan cp " +
            "LEFT JOIN t_classic_plan_image_sync_state s ON s.plan_id = cp.id " +
            "LEFT JOIN t_classic_plan_image_rel r ON r.plan_id = cp.id AND r.relation_type = 'cover' AND r.location_id = '' " +
            "LEFT JOIN t_classic_plan_image_asset a ON a.id = r.image_id " +
            "ORDER BY cp.created_at DESC";

    private static final String SQL_CREATE_ASSET_TABLE =
            "CREATE TABLE IF NOT EXISTS t_classic_plan_image_asset (" +
            "id BIGSERIAL PRIMARY KEY, " +
            "source VARCHAR(32) NOT NULL DEFAULT 'google_places', " +
            "source_place_id VARCHAR(128), " +
            "title VARCHAR(255) NOT NULL DEFAULT '', " +
            "mime_type VARCHAR(64) NOT NULL DEFAULT '', " +
            "file_ext VARCHAR(16) NOT NULL DEFAULT '', " +
            "file_size BIGINT NOT NULL DEFAULT 0, " +
            "width INT, " +
            "height INT, " +
            "author_name VARCHAR(255) NOT NULL DEFAULT '', " +
            "author_uri VARCHAR(512) NOT NULL DEFAULT '', " +
            "author_photo_uri VARCHAR(512) NOT NULL DEFAULT '', " +
            "local_path VARCHAR(1024) NOT NULL, " +
            "public_url VARCHAR(1024) NOT NULL, " +
            "sha256 VARCHAR(64) NOT NULL DEFAULT '', " +
            "status VARCHAR(32) NOT NULL DEFAULT 'READY', " +
            "last_error TEXT, " +
            "created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), " +
            "updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()" +
            ")";

    private static final String SQL_CREATE_REL_TABLE =
            "CREATE TABLE IF NOT EXISTS t_classic_plan_image_rel (" +
            "id BIGSERIAL PRIMARY KEY, " +
            "plan_id VARCHAR(64) NOT NULL REFERENCES t_classic_plan(id) ON DELETE CASCADE, " +
            "image_id BIGINT NOT NULL REFERENCES t_classic_plan_image_asset(id) ON DELETE CASCADE, " +
            "relation_type VARCHAR(32) NOT NULL, " +
            "location_id VARCHAR(64) NOT NULL DEFAULT '', " +
            "sort_order INT NOT NULL DEFAULT 0, " +
            "created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), " +
            "updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW() " +
            ")";

    private static final String SQL_DROP_OLD_REL_CONSTRAINT =
            "ALTER TABLE t_classic_plan_image_rel DROP CONSTRAINT IF EXISTS uk_t_classic_plan_image_rel_plan_type";

    private static final String SQL_ADD_REL_CONSTRAINT =
            "DO $$ BEGIN " +
            "IF NOT EXISTS ( " +
            "SELECT 1 FROM pg_constraint WHERE conname = 'uk_t_classic_plan_image_rel_plan_type_location' " +
            ") THEN " +
            "ALTER TABLE t_classic_plan_image_rel " +
            "ADD CONSTRAINT uk_t_classic_plan_image_rel_plan_type_location UNIQUE (plan_id, relation_type, location_id); " +
            "END IF; " +
            "END $$";

    private static final String SQL_NORMALIZE_COVER_RELATION =
            "UPDATE t_classic_plan_image_rel SET location_id = '' WHERE relation_type = 'cover' AND location_id <> ''";

    private static final String SQL_CREATE_SYNC_STATE_TABLE =
            "CREATE TABLE IF NOT EXISTS t_classic_plan_image_sync_state (" +
            "plan_id VARCHAR(64) PRIMARY KEY REFERENCES t_classic_plan(id) ON DELETE CASCADE, " +
            "request_hash VARCHAR(64), " +
            "fail_count INT NOT NULL DEFAULT 0, " +
            "last_error TEXT, " +
            "next_retry_at TIMESTAMPTZ, " +
            "last_synced_at TIMESTAMPTZ, " +
            "updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()" +
            ")";

    private static final String SQL_CREATE_SYNC_STATE_RETRY_INDEX =
            "CREATE INDEX IF NOT EXISTS idx_t_classic_plan_image_sync_state_retry_at " +
            "ON t_classic_plan_image_sync_state(next_retry_at)";

    private static final String SQL_INSERT_ASSET =
            "INSERT INTO t_classic_plan_image_asset " +
            "(source, source_place_id, title, mime_type, file_ext, file_size, width, height, " +
            "author_name, author_uri, author_photo_uri, local_path, public_url, sha256, status, last_error, created_at, updated_at) " +
            "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'READY', NULL, NOW(), NOW())";

    private static final String SQL_UPDATE_ASSET =
            "UPDATE t_classic_plan_image_asset SET " +
            "source = ?, source_place_id = ?, title = ?, mime_type = ?, file_ext = ?, file_size = ?, width = ?, height = ?, " +
            "author_name = ?, author_uri = ?, author_photo_uri = ?, local_path = ?, public_url = ?, sha256 = ?, " +
            "status = 'READY', last_error = NULL, updated_at = NOW() " +
            "WHERE id = ?";

    private static final String SQL_UPSERT_RELATION =
            "INSERT INTO t_classic_plan_image_rel " +
            "(plan_id, image_id, relation_type, location_id, sort_order, created_at, updated_at) " +
            "VALUES (?, ?, ?, ?, ?, NOW(), NOW()) " +
            "ON CONFLICT (plan_id, relation_type, location_id) DO UPDATE SET " +
            "image_id = EXCLUDED.image_id, location_id = EXCLUDED.location_id, sort_order = EXCLUDED.sort_order, updated_at = NOW()";

    private static final String SQL_PLAN_IMAGE_RELATIONS =
            "SELECT r.id AS relation_id, r.relation_type, r.location_id, r.sort_order, " +
            "a.id AS asset_id, a.title, a.public_url, a.local_path, a.mime_type, a.width, a.height, " +
            "a.author_name, a.author_uri, a.author_photo_uri " +
            "FROM t_classic_plan_image_rel r " +
            "JOIN t_classic_plan_image_asset a ON a.id = r.image_id " +
            "WHERE r.plan_id = ? " +
            "ORDER BY CASE WHEN r.relation_type = 'cover' THEN 0 ELSE 1 END, r.sort_order ASC, a.id ASC";

    private static final String SQL_DELETE_RELATION =
            "DELETE FROM t_classic_plan_image_rel WHERE id = ?";

    private static final String SQL_DELETE_ASSET_IF_ORPHAN =
            "DELETE FROM t_classic_plan_image_asset a " +
            "WHERE a.id = ? AND NOT EXISTS (SELECT 1 FROM t_classic_plan_image_rel r WHERE r.image_id = a.id)";

    private static final String SQL_UPSERT_SYNC_SUCCESS =
            "INSERT INTO t_classic_plan_image_sync_state " +
            "(plan_id, request_hash, fail_count, last_error, next_retry_at, last_synced_at, updated_at) " +
            "VALUES (?, ?, 0, NULL, NULL, ?, NOW()) " +
            "ON CONFLICT (plan_id) DO UPDATE SET " +
            "request_hash = EXCLUDED.request_hash, fail_count = 0, last_error = NULL, next_retry_at = NULL, " +
            "last_synced_at = EXCLUDED.last_synced_at, updated_at = NOW()";

    private static final String SQL_UPSERT_SYNC_FAILURE =
            "INSERT INTO t_classic_plan_image_sync_state " +
            "(plan_id, request_hash, fail_count, last_error, next_retry_at, updated_at) " +
            "VALUES (?, ?, 1, ?, ?, NOW()) " +
            "ON CONFLICT (plan_id) DO UPDATE SET " +
            "request_hash = EXCLUDED.request_hash, fail_count = t_classic_plan_image_sync_state.fail_count + 1, " +
            "last_error = EXCLUDED.last_error, next_retry_at = EXCLUDED.next_retry_at, updated_at = NOW()";

    private static final String SQL_UPDATE_CLASSIC_PLAN_CONTENT =
            "UPDATE t_classic_plan SET " +
            "cover_image = ?, " +
            "plan_data = ?::jsonb " +
            "WHERE id = ?";

    private static final TypeReference<Map<String, Object>> MAP_TYPE = new TypeReference<Map<String, Object>>() {};
    private static final String PROVIDER_AUTO = "auto";
    private static final String PROVIDER_FOURSQUARE = "foursquare";
    private static final String PROVIDER_GOOGLE = "google";

    private final JdbcTemplate jdbcTemplate;
    private final ObjectMapper objectMapper;
    private final ClassicPlanImageSyncProperties properties;
    private final RestTemplate imageRestTemplate;

    public ClassicPlanImageSyncJob(JdbcTemplate jdbcTemplate,
                                   ObjectMapper objectMapper,
                                   ClassicPlanImageSyncProperties properties,
                                   @Qualifier("classicPlanImageRestTemplate") RestTemplate imageRestTemplate) {
        this.jdbcTemplate = jdbcTemplate;
        this.objectMapper = objectMapper;
        this.properties = properties;
        this.imageRestTemplate = imageRestTemplate;
    }

    @EventListener(ApplicationReadyEvent.class)
    public void onApplicationReady() {
        if (!properties.isEnabled()) {
            log.info("Classic plan image sync is disabled on startup.");
            return;
        }
        syncClassicPlanImages();
    }

    @Scheduled(cron = "${wander.task.classic-plan-image-sync.cron:0 15 */1 * * ?}")
    public void scheduledSyncClassicPlanImages() {
        if (!properties.isEnabled()) {
            return;
        }
        syncClassicPlanImages();
    }

    private void syncClassicPlanImages() {
        String provider = resolveProvider();
        if (provider == null) {
            log.warn("Classic plan image sync skipped: no usable image provider key configured.");
            return;
        }
        if (!hasText(properties.getPublicBaseUrl()) || !hasText(properties.getDownloadRootDir())) {
            log.warn("Classic plan image sync skipped: publicBaseUrl/downloadRootDir is not configured.");
            return;
        }

        long start = System.currentTimeMillis();
        int scanned = 0;
        int attempted = 0;
        int succeeded = 0;
        int failed = 0;
        int skippedByQuota = 0;
        int skippedByBackoff = 0;
        int skippedUpToDate = 0;

        try {
            ensureTables();
            List<Map<String, Object>> rows = jdbcTemplate.queryForList(SQL_ALL_CLASSIC_PLANS);
            int maxPlansPerRun = Math.max(0, properties.getMaxPlansPerRun());
            Instant now = Instant.now();

            for (Map<String, Object> row : rows) {
                scanned++;
                String planId = asString(row.get("id"));
                Map<String, Object> plan = parseJsonMap(asString(row.get("plan_data")), "plan_data");
                String requestHash = buildRequestHash(plan);
                boolean hashMatched = hasText(requestHash) && requestHash.equals(asString(row.get("image_request_hash")));
                boolean coverReady = hasUsableCover(row);

                if (hashMatched && coverReady) {
                    String currentCover = asString(row.get("cover_image"));
                    String storedPublicUrl = asString(row.get("cover_public_url"));
                    if (hasText(storedPublicUrl) && !storedPublicUrl.equals(currentCover)) {
                        List<ExistingImageRelation> refreshedRelations = loadExistingImageRelations(planId);
                        Map<String, Object> updatedPlan = mergeImagesIntoPlan(plan, refreshedRelations);
                        updateClassicPlanContent(planId, storedPublicUrl, updatedPlan);
                    }
                    skippedUpToDate++;
                    continue;
                }

                if (maxPlansPerRun <= 0 || attempted >= maxPlansPerRun) {
                    skippedByQuota++;
                    continue;
                }
                if (!isRetryAllowed(row.get("image_next_retry_at"), now)) {
                    skippedByBackoff++;
                    continue;
                }

                attempted++;
                try {
                    List<LocationCandidate> candidates = extractCandidateLocations(plan);
                    if (candidates.isEmpty()) {
                        throw new IllegalStateException("No valid locations found in classic plan");
                    }

                    List<ExistingImageRelation> existingRelations = loadExistingImageRelations(planId);
                    List<DownloadedImage> downloadedImages = downloadLocationImages(planId, asString(row.get("title")), candidates);
                    if (downloadedImages.isEmpty()) {
                        throw new IllegalStateException("No image downloaded from active image provider");
                    }

                    Map<String, Long> locationAssetIds = saveLocationAssets(planId, existingRelations, downloadedImages);
                    DownloadedImage coverImage = downloadedImages.get(0);
                    Long coverAssetId = locationAssetIds.get(coverImage.locationId);
                    if (coverAssetId == null) {
                        throw new IllegalStateException("Cover asset is missing after save");
                    }

                    upsertRelation(planId, coverAssetId, "cover", "", 0);
                    cleanupStaleLocationRelations(existingRelations, locationAssetIds);

                    List<ExistingImageRelation> refreshedRelations = loadExistingImageRelations(planId);
                    Map<String, Object> updatedPlan = mergeImagesIntoPlan(plan, refreshedRelations);
                    updateClassicPlanContent(planId, coverImage.publicUrl, updatedPlan);
                    markSuccess(planId, requestHash, now);
                    succeeded++;
                    log.info("Classic plan images synced. planId={}, imageCount={}, coverLocationId={}",
                            planId, refreshedRelations.size(), coverImage.locationId);
                } catch (Exception e) {
                    failed++;
                    markFailure(planId, requestHash, e.getMessage(), now);
                    log.warn("Classic plan image sync failed for planId={}: {}", planId, e.getMessage());
                }
            }

            log.info("Classic plan image sync finished. scanned={}, attempted={}, succeeded={}, failed={}, " +
                            "skippedUpToDate={}, skippedByQuota={}, skippedByBackoff={}, cost={}ms",
                    scanned, attempted, succeeded, failed, skippedUpToDate, skippedByQuota, skippedByBackoff,
                    System.currentTimeMillis() - start);
            log.info("Classic plan image sync provider used: {}", provider);
        } catch (DataAccessException e) {
            log.error("Classic plan image sync failed when querying t_classic_plan", e);
        } catch (Exception e) {
            log.error("Classic plan image sync failed", e);
        }
    }

    private void ensureTables() {
        jdbcTemplate.execute(SQL_CREATE_ASSET_TABLE);
        jdbcTemplate.execute(SQL_CREATE_REL_TABLE);
        jdbcTemplate.execute(SQL_DROP_OLD_REL_CONSTRAINT);
        jdbcTemplate.execute(SQL_ADD_REL_CONSTRAINT);
        jdbcTemplate.execute(SQL_NORMALIZE_COVER_RELATION);
        jdbcTemplate.execute(SQL_CREATE_SYNC_STATE_TABLE);
        jdbcTemplate.execute(SQL_CREATE_SYNC_STATE_RETRY_INDEX);
    }

    private List<DownloadedImage> downloadLocationImages(String planId,
                                                         String planTitle,
                                                         List<LocationCandidate> candidates) throws IOException {
        List<DownloadedImage> images = new ArrayList<DownloadedImage>();
        Exception lastException = null;

        for (LocationCandidate candidate : candidates) {
            try {
                DownloadedImage image = downloadImageForLocation(planId, planTitle, candidate);
                if (image != null) {
                    image.sortOrder = images.size();
                    images.add(image);
                }
            } catch (Exception e) {
                lastException = e;
                log.warn("Classic plan image candidate failed. planId={}, locationId={}, message={}",
                        planId, candidate.id, e.getMessage());
            }
        }

        if (!images.isEmpty()) {
            return images;
        }
        if (lastException instanceof IOException) {
            throw (IOException) lastException;
        }
        throw new IllegalStateException(lastException == null ? "No photo found from Google Places" : lastException.getMessage());
    }

    private DownloadedImage downloadImageForLocation(String planId,
                                                     String planTitle,
                                                     LocationCandidate candidate) throws IOException {
        String provider = resolveProvider();
        if (PROVIDER_FOURSQUARE.equals(provider)) {
            return downloadImageForLocationWithFoursquare(planId, planTitle, candidate);
        }
        return downloadImageForLocationWithGoogle(planId, planTitle, candidate);
    }

    private DownloadedImage downloadImageForLocationWithGoogle(String planId,
                                                               String planTitle,
                                                               LocationCandidate candidate) throws IOException {
        Exception lastException = null;
        List<String> searchTexts = buildSearchTexts(planTitle, candidate.name);
        for (String searchText : searchTexts) {
            try {
                PlacePhotoCandidate photoCandidate = searchCoverPhoto(searchText, candidate);
                if (photoCandidate == null) {
                    continue;
                }

                String mediaUri = fetchPhotoMediaUri(photoCandidate.photoName);
                if (!hasText(mediaUri)) {
                    continue;
                }

                ResponseEntity<byte[]> imageResponse =
                        imageRestTemplate.getForEntity(URI.create(mediaUri), byte[].class);
                byte[] bytes = imageResponse.getBody();
                if (bytes == null || bytes.length == 0) {
                    throw new IllegalStateException("Downloaded image is empty");
                }

                String mimeType = normalizeMimeType(imageResponse.getHeaders().getContentType());
                String fileExt = resolveFileExtension(mimeType);
                String relativePath = buildRelativePath(planId, candidate.id, fileExt);
                Path absolutePath = buildAbsolutePath(relativePath);
                Files.createDirectories(absolutePath.getParent());
                Files.copy(new ByteArrayInputStream(bytes), absolutePath, StandardCopyOption.REPLACE_EXISTING);

                ImageSize imageSize = detectImageSize(bytes);
                DownloadedImage downloadedImage = new DownloadedImage();
                downloadedImage.locationId = candidate.id;
                downloadedImage.title = firstNonBlank(photoCandidate.placeName, candidate.name);
                downloadedImage.placeId = photoCandidate.placeId;
                downloadedImage.source = "google_places";
                downloadedImage.mimeType = mimeType;
                downloadedImage.fileExt = fileExt;
                downloadedImage.fileSize = bytes.length;
                downloadedImage.width = positiveOrFallback(photoCandidate.width, imageSize.width);
                downloadedImage.height = positiveOrFallback(photoCandidate.height, imageSize.height);
                downloadedImage.authorName = photoCandidate.authorName;
                downloadedImage.authorUri = photoCandidate.authorUri;
                downloadedImage.authorPhotoUri = photoCandidate.authorPhotoUri;
                downloadedImage.localPath = absolutePath.toString();
                downloadedImage.publicUrl = buildPublicUrl(relativePath);
                downloadedImage.sha256 = sha256Hex(bytes);
                return downloadedImage;
            } catch (Exception e) {
                lastException = e;
            }
        }

        if (lastException instanceof IOException) {
            throw (IOException) lastException;
        }
        if (lastException != null) {
            throw new IllegalStateException(lastException.getMessage(), lastException);
        }
        return null;
    }

    private DownloadedImage downloadImageForLocationWithFoursquare(String planId,
                                                                   String planTitle,
                                                                   LocationCandidate candidate) throws IOException {
        List<String> searchTexts = buildSearchTexts(planTitle, candidate.name);
        Exception lastException = null;

        for (String searchText : searchTexts) {
            try {
                FoursquarePhotoCandidate photoCandidate = searchFoursquarePhoto(searchText, candidate);
                if (photoCandidate == null || !hasText(photoCandidate.photoUrl)) {
                    continue;
                }

                ResponseEntity<byte[]> imageResponse =
                        imageRestTemplate.getForEntity(URI.create(photoCandidate.photoUrl), byte[].class);
                byte[] bytes = imageResponse.getBody();
                if (bytes == null || bytes.length == 0) {
                    throw new IllegalStateException("Downloaded image is empty");
                }

                String mimeType = normalizeMimeType(imageResponse.getHeaders().getContentType());
                String fileExt = resolveFileExtension(mimeType);
                String relativePath = buildRelativePath(planId, candidate.id, fileExt);
                Path absolutePath = buildAbsolutePath(relativePath);
                Files.createDirectories(absolutePath.getParent());
                Files.copy(new ByteArrayInputStream(bytes), absolutePath, StandardCopyOption.REPLACE_EXISTING);

                ImageSize imageSize = detectImageSize(bytes);
                DownloadedImage downloadedImage = new DownloadedImage();
                downloadedImage.locationId = candidate.id;
                downloadedImage.title = firstNonBlank(photoCandidate.placeName, candidate.name);
                downloadedImage.placeId = photoCandidate.placeId;
                downloadedImage.source = "foursquare_places";
                downloadedImage.mimeType = mimeType;
                downloadedImage.fileExt = fileExt;
                downloadedImage.fileSize = bytes.length;
                downloadedImage.width = positiveOrFallback(photoCandidate.width, imageSize.width);
                downloadedImage.height = positiveOrFallback(photoCandidate.height, imageSize.height);
                downloadedImage.authorName = "";
                downloadedImage.authorUri = "";
                downloadedImage.authorPhotoUri = "";
                downloadedImage.localPath = absolutePath.toString();
                downloadedImage.publicUrl = buildPublicUrl(relativePath);
                downloadedImage.sha256 = sha256Hex(bytes);
                return downloadedImage;
            } catch (Exception e) {
                lastException = e;
            }
        }

        if (lastException instanceof IOException) {
            throw (IOException) lastException;
        }
        if (lastException != null) {
            throw new IllegalStateException(lastException.getMessage(), lastException);
        }
        return null;
    }

    private List<String> buildSearchTexts(String planTitle, String locationName) {
        List<String> searchTexts = new ArrayList<String>();
        if (hasText(locationName)) {
            searchTexts.add(locationName.trim());
        }
        if (hasText(locationName) && hasText(planTitle)) {
            String combined = locationName.trim() + " " + planTitle.trim();
            if (!searchTexts.contains(combined)) {
                searchTexts.add(combined);
            }
        }
        return searchTexts;
    }

    private PlacePhotoCandidate searchCoverPhoto(String searchText, LocationCandidate candidate) {
        String url = trimTrailingSlash(properties.getGooglePlacesBaseUrl()) + "/v1/places:searchText";

        HttpHeaders headers = new HttpHeaders();
        headers.setContentType(MediaType.APPLICATION_JSON);
        headers.set("X-Goog-Api-Key", properties.getGoogleApiKey());
        headers.set("X-Goog-FieldMask",
                "places.id,places.displayName,places.location,places.photos.name," +
                        "places.photos.widthPx,places.photos.heightPx," +
                        "places.photos.authorAttributions.displayName," +
                        "places.photos.authorAttributions.uri," +
                        "places.photos.authorAttributions.photoUri");

        Map<String, Object> center = new LinkedHashMap<String, Object>();
        center.put("latitude", candidate.latitude);
        center.put("longitude", candidate.longitude);

        Map<String, Object> circle = new LinkedHashMap<String, Object>();
        circle.put("center", center);
        circle.put("radius", Math.max(1000, properties.getSearchRadiusMeters()));

        Map<String, Object> locationBias = new LinkedHashMap<String, Object>();
        locationBias.put("circle", circle);

        Map<String, Object> body = new LinkedHashMap<String, Object>();
        body.put("textQuery", searchText);
        body.put("languageCode", "zh-CN");
        body.put("pageSize", 5);
        body.put("locationBias", locationBias);

        HttpEntity<Map<String, Object>> entity = new HttpEntity<Map<String, Object>>(body, headers);
        ResponseEntity<String> response = imageRestTemplate.exchange(url, HttpMethod.POST, entity, String.class);
        Map<String, Object> payload = parseJsonMap(response.getBody(), "google_places_search");
        if (payload == null) {
            return null;
        }

        List<Map<String, Object>> places = asMapList(payload.get("places"));
        for (Map<String, Object> place : places) {
            List<Map<String, Object>> photos = asMapList(place.get("photos"));
            if (photos.isEmpty()) {
                continue;
            }

            Map<String, Object> photo = photos.get(0);
            PlacePhotoCandidate photoCandidate = new PlacePhotoCandidate();
            photoCandidate.placeId = asString(place.get("id"));
            photoCandidate.placeName = nestedText(place.get("displayName"), "text");
            photoCandidate.photoName = asString(photo.get("name"));
            photoCandidate.width = asInt(photo.get("widthPx"));
            photoCandidate.height = asInt(photo.get("heightPx"));

            List<Map<String, Object>> attributions = asMapList(photo.get("authorAttributions"));
            if (!attributions.isEmpty()) {
                Map<String, Object> attribution = attributions.get(0);
                photoCandidate.authorName = asString(attribution.get("displayName"));
                photoCandidate.authorUri = asString(attribution.get("uri"));
                photoCandidate.authorPhotoUri = asString(attribution.get("photoUri"));
            }
            if (hasText(photoCandidate.photoName)) {
                return photoCandidate;
            }
        }
        return null;
    }

    private String fetchPhotoMediaUri(String photoName) {
        try {
            String url = trimTrailingSlash(properties.getGooglePlacesBaseUrl()) +
                    "/v1/" + photoName + "/media?maxWidthPx=" + Math.max(400, properties.getMaxWidthPx()) +
                    "&skipHttpRedirect=true&key=" + URLEncoder.encode(properties.getGoogleApiKey(), "UTF-8");
            String response = imageRestTemplate.getForObject(url, String.class);
            Map<String, Object> payload = parseJsonMap(response, "google_photo_media");
            return payload == null ? null : asString(payload.get("photoUri"));
        } catch (Exception e) {
            throw new IllegalStateException("Failed to fetch Google photo media URI: " + e.getMessage(), e);
        }
    }

    private FoursquarePhotoCandidate searchFoursquarePhoto(String searchText, LocationCandidate candidate) {
        try {
            String url = trimTrailingSlash(properties.getFoursquareBaseUrl()) +
                    "/v3/places/search?query=" + urlEncode(searchText) +
                    "&ll=" + candidate.latitude + "," + candidate.longitude +
                    "&radius=" + Math.max(1000, properties.getSearchRadiusMeters()) +
                    "&limit=" + Math.max(1, properties.getFoursquareSearchLimit());

            HttpHeaders headers = new HttpHeaders();
            headers.set("Accept", "application/json");
            headers.set("Authorization", properties.getFoursquareApiKey());

            ResponseEntity<String> response = imageRestTemplate.exchange(
                    url,
                    HttpMethod.GET,
                    new HttpEntity<Object>(headers),
                    String.class
            );

            Map<String, Object> payload = parseJsonMap(response.getBody(), "foursquare_place_search");
            if (payload == null) {
                return null;
            }

            List<Map<String, Object>> results = asMapList(payload.get("results"));
            for (Map<String, Object> result : results) {
                String fsqId = asString(result.get("fsq_id"));
                if (!hasText(fsqId)) {
                    continue;
                }

                FoursquarePhotoCandidate photoCandidate = fetchFoursquarePlacePhoto(fsqId);
                if (photoCandidate == null) {
                    continue;
                }
                photoCandidate.placeId = fsqId;
                photoCandidate.placeName = firstNonBlank(asString(result.get("name")), candidate.name);
                return photoCandidate;
            }
            return null;
        } catch (Exception e) {
            throw new IllegalStateException("Failed to search Foursquare place: " + e.getMessage(), e);
        }
    }

    private FoursquarePhotoCandidate fetchFoursquarePlacePhoto(String fsqId) {
        try {
            String url = trimTrailingSlash(properties.getFoursquareBaseUrl()) +
                    "/v3/places/" + fsqId + "/photos?limit=1";

            HttpHeaders headers = new HttpHeaders();
            headers.set("Accept", "application/json");
            headers.set("Authorization", properties.getFoursquareApiKey());

            ResponseEntity<String> response = imageRestTemplate.exchange(
                    url,
                    HttpMethod.GET,
                    new HttpEntity<Object>(headers),
                    String.class
            );

            List<Map<String, Object>> photos = parseJsonList(response.getBody(), "foursquare_place_photos");
            if (photos.isEmpty()) {
                return null;
            }

            Map<String, Object> photo = photos.get(0);
            String prefix = asString(photo.get("prefix"));
            String suffix = asString(photo.get("suffix"));
            if (!hasText(prefix) || !hasText(suffix)) {
                return null;
            }

            FoursquarePhotoCandidate candidate = new FoursquarePhotoCandidate();
            candidate.photoUrl = prefix + "original" + suffix;
            candidate.width = asNullableInt(photo.get("width"));
            candidate.height = asNullableInt(photo.get("height"));
            return candidate;
        } catch (Exception e) {
            throw new IllegalStateException("Failed to fetch Foursquare place photos: " + e.getMessage(), e);
        }
    }

    private Map<String, Long> saveLocationAssets(String planId,
                                                 List<ExistingImageRelation> existingRelations,
                                                 List<DownloadedImage> downloadedImages) {
        Map<String, ExistingImageRelation> existingByLocation = new LinkedHashMap<String, ExistingImageRelation>();
        for (ExistingImageRelation relation : existingRelations) {
            if ("location".equals(relation.relationType) && hasText(relation.locationId)) {
                existingByLocation.put(relation.locationId, relation);
            }
        }

        Map<String, Long> locationAssetIds = new LinkedHashMap<String, Long>();
        for (DownloadedImage downloadedImage : downloadedImages) {
            ExistingImageRelation existingRelation = existingByLocation.get(downloadedImage.locationId);
            Long assetId;
            if (existingRelation == null || existingRelation.assetId == null) {
                assetId = insertAsset(downloadedImage);
            } else {
                assetId = existingRelation.assetId;
                updateAsset(assetId, downloadedImage);
                deleteIfReplaced(existingRelation.localPath, downloadedImage.localPath);
            }

            upsertRelation(planId, assetId, "location", downloadedImage.locationId, downloadedImage.sortOrder);
            locationAssetIds.put(downloadedImage.locationId, assetId);
        }
        return locationAssetIds;
    }

    private void upsertRelation(String planId, Long assetId, String relationType, String locationId, int sortOrder) {
        jdbcTemplate.update(SQL_UPSERT_RELATION,
                planId,
                assetId,
                relationType,
                firstNonBlank(locationId, ""),
                sortOrder);
    }

    private List<ExistingImageRelation> loadExistingImageRelations(String planId) {
        List<Map<String, Object>> rows = jdbcTemplate.queryForList(SQL_PLAN_IMAGE_RELATIONS, planId);
        List<ExistingImageRelation> relations = new ArrayList<ExistingImageRelation>();
        for (Map<String, Object> row : rows) {
            ExistingImageRelation relation = new ExistingImageRelation();
            relation.relationId = asLong(row.get("relation_id"));
            relation.relationType = asString(row.get("relation_type"));
            relation.locationId = asString(row.get("location_id"));
            relation.sortOrder = asInt(row.get("sort_order"));
            relation.assetId = asLong(row.get("asset_id"));
            relation.title = asString(row.get("title"));
            relation.publicUrl = asString(row.get("public_url"));
            relation.localPath = asString(row.get("local_path"));
            relation.mimeType = asString(row.get("mime_type"));
            relation.width = asNullableInt(row.get("width"));
            relation.height = asNullableInt(row.get("height"));
            relation.authorName = asString(row.get("author_name"));
            relation.authorUri = asString(row.get("author_uri"));
            relation.authorPhotoUri = asString(row.get("author_photo_uri"));
            relations.add(relation);
        }
        return relations;
    }

    private void cleanupStaleLocationRelations(List<ExistingImageRelation> existingRelations,
                                               Map<String, Long> currentLocationAssetIds) {
        for (ExistingImageRelation relation : existingRelations) {
            if (!"location".equals(relation.relationType)) {
                continue;
            }
            if (currentLocationAssetIds.containsKey(relation.locationId)) {
                continue;
            }
            if (relation.relationId != null) {
                jdbcTemplate.update(SQL_DELETE_RELATION, relation.relationId);
            }
            deleteIfOrphan(relation.assetId, relation.localPath);
        }

        for (ExistingImageRelation relation : existingRelations) {
            if (!"cover".equals(relation.relationType)) {
                continue;
            }
            Long currentCoverAssetId = currentLocationAssetIds.isEmpty() ? null :
                    currentLocationAssetIds.values().iterator().next();
            if (relation.assetId != null && !relation.assetId.equals(currentCoverAssetId)) {
                deleteIfOrphan(relation.assetId, relation.localPath);
            }
        }
    }

    private Long insertAsset(DownloadedImage downloadedImage) {
        KeyHolder keyHolder = new GeneratedKeyHolder();
        jdbcTemplate.update(connection -> {
            PreparedStatement ps = connection.prepareStatement(SQL_INSERT_ASSET, Statement.RETURN_GENERATED_KEYS);
            bindAssetStatement(ps, downloadedImage);
            return ps;
        }, keyHolder);

        Number key = keyHolder.getKey();
        if (key == null) {
            throw new IllegalStateException("Failed to insert classic plan image asset");
        }
        return key.longValue();
    }

    private void updateAsset(Long assetId, DownloadedImage downloadedImage) {
        jdbcTemplate.update(SQL_UPDATE_ASSET,
                downloadedImage.source,
                downloadedImage.placeId,
                downloadedImage.title,
                downloadedImage.mimeType,
                downloadedImage.fileExt,
                downloadedImage.fileSize,
                nullableInt(downloadedImage.width),
                nullableInt(downloadedImage.height),
                downloadedImage.authorName,
                downloadedImage.authorUri,
                downloadedImage.authorPhotoUri,
                downloadedImage.localPath,
                downloadedImage.publicUrl,
                downloadedImage.sha256,
                assetId);
    }

    private void bindAssetStatement(PreparedStatement ps, DownloadedImage downloadedImage) throws java.sql.SQLException {
        ps.setString(1, downloadedImage.source);
        ps.setString(2, downloadedImage.placeId);
        ps.setString(3, downloadedImage.title);
        ps.setString(4, downloadedImage.mimeType);
        ps.setString(5, downloadedImage.fileExt);
        ps.setLong(6, downloadedImage.fileSize);
        if (downloadedImage.width == null) {
            ps.setObject(7, null);
        } else {
            ps.setInt(7, downloadedImage.width);
        }
        if (downloadedImage.height == null) {
            ps.setObject(8, null);
        } else {
            ps.setInt(8, downloadedImage.height);
        }
        ps.setString(9, downloadedImage.authorName);
        ps.setString(10, downloadedImage.authorUri);
        ps.setString(11, downloadedImage.authorPhotoUri);
        ps.setString(12, downloadedImage.localPath);
        ps.setString(13, downloadedImage.publicUrl);
        ps.setString(14, downloadedImage.sha256);
    }

    private void updateClassicPlanContent(String planId, String publicUrl, Map<String, Object> updatedPlan) {
        if (updatedPlan == null) {
            throw new IllegalArgumentException("updatedPlan is null");
        }
        updatedPlan.put("coverImage", publicUrl);
        jdbcTemplate.update(SQL_UPDATE_CLASSIC_PLAN_CONTENT, publicUrl, writeJson(updatedPlan), planId);
    }

    private void markSuccess(String planId, String requestHash, Instant now) {
        jdbcTemplate.update(SQL_UPSERT_SYNC_SUCCESS, planId, requestHash, Timestamp.from(now));
    }

    private void markFailure(String planId, String requestHash, String errorMessage, Instant now) {
        Timestamp nextRetryAt = Timestamp.from(now.plusSeconds((long) Math.max(10, properties.getRetryBackoffMinutes()) * 60L));
        jdbcTemplate.update(SQL_UPSERT_SYNC_FAILURE,
                planId,
                requestHash,
                truncate(errorMessage, 1000),
                nextRetryAt);
    }

    private boolean hasUsableCover(Map<String, Object> row) {
        String publicUrl = asString(row.get("cover_public_url"));
        String localPath = asString(row.get("cover_local_path"));
        return hasText(publicUrl) && hasText(localPath) && Files.exists(Paths.get(localPath));
    }

    private boolean isRetryAllowed(Object nextRetryAt, Instant now) {
        if (nextRetryAt == null) {
            return true;
        }
        Instant retryAt = toInstant(nextRetryAt);
        return retryAt == null || !retryAt.isAfter(now);
    }

    private List<LocationCandidate> extractCandidateLocations(Map<String, Object> plan) {
        List<Map<String, Object>> locations = asMapList(plan == null ? null : plan.get("locations"));
        if (locations.isEmpty()) {
            return Collections.emptyList();
        }

        List<LocationCandidate> candidates = new ArrayList<LocationCandidate>();
        Collections.sort(locations, (left, right) -> Integer.compare(asInt(left.get("order")), asInt(right.get("order"))));

        for (Map<String, Object> item : locations) {
            if (Boolean.TRUE.equals(item.get("isDeleted"))) {
                continue;
            }
            String id = asString(item.get("id"));
            String name = asString(item.get("name"));
            Double latitude = asDouble(item.get("latitude"));
            Double longitude = asDouble(item.get("longitude"));
            if (!hasText(id) || !hasText(name) || latitude == null || longitude == null) {
                continue;
            }

            LocationCandidate candidate = new LocationCandidate();
            candidate.id = id;
            candidate.name = name;
            candidate.latitude = latitude;
            candidate.longitude = longitude;
            candidates.add(candidate);

            if (candidates.size() >= Math.max(1, properties.getMaxCandidateLocationsPerPlan())) {
                break;
            }
        }
        return candidates;
    }

    private String buildRequestHash(Map<String, Object> plan) {
        List<LocationCandidate> candidates = extractCandidateLocations(plan);
        if (candidates.isEmpty()) {
            return null;
        }
        List<String> tokens = new ArrayList<String>();
        tokens.add("v2");
        for (LocationCandidate candidate : candidates) {
            tokens.add(candidate.id + "|" + candidate.name + "|" + candidate.latitude + "|" + candidate.longitude);
        }
        return sha256Hex(String.join(";", tokens).getBytes(StandardCharsets.UTF_8));
    }

    private Map<String, Object> parseJsonMap(String json, String fieldName) {
        if (!hasText(json)) {
            return null;
        }
        try {
            return objectMapper.readValue(json, MAP_TYPE);
        } catch (Exception e) {
            log.warn("Failed to parse {} JSON: {}", fieldName, e.getMessage());
            return null;
        }
    }

    private List<Map<String, Object>> parseJsonList(String json, String fieldName) {
        if (!hasText(json)) {
            return new ArrayList<Map<String, Object>>();
        }
        try {
            return asMapList(objectMapper.readValue(json, List.class));
        } catch (Exception e) {
            log.warn("Failed to parse {} JSON list: {}", fieldName, e.getMessage());
            return new ArrayList<Map<String, Object>>();
        }
    }

    private List<Map<String, Object>> asMapList(Object value) {
        if (!(value instanceof List)) {
            return new ArrayList<Map<String, Object>>();
        }
        List<?> rawList = (List<?>) value;
        List<Map<String, Object>> items = new ArrayList<Map<String, Object>>();
        for (Object item : rawList) {
            if (item instanceof Map) {
                Map<?, ?> map = (Map<?, ?>) item;
                Map<String, Object> normalized = new LinkedHashMap<String, Object>();
                for (Map.Entry<?, ?> entry : map.entrySet()) {
                    normalized.put(String.valueOf(entry.getKey()), entry.getValue());
                }
                items.add(normalized);
            }
        }
        return items;
    }

    private String nestedText(Object value, String key) {
        if (!(value instanceof Map)) {
            return null;
        }
        Object nested = ((Map<?, ?>) value).get(key);
        return nested == null ? null : String.valueOf(nested);
    }

    private Map<String, Object> mergeImagesIntoPlan(Map<String, Object> plan,
                                                    List<ExistingImageRelation> relations) {
        Map<String, Object> targetPlan = plan == null ? new LinkedHashMap<String, Object>() : plan;
        List<Map<String, Object>> galleryImages = new ArrayList<Map<String, Object>>();
        Map<String, List<Map<String, Object>>> locationImages = new LinkedHashMap<String, List<Map<String, Object>>>();

        String coverUrl = null;
        for (ExistingImageRelation relation : relations) {
            if (!hasText(relation.publicUrl)) {
                continue;
            }
            Map<String, Object> image = toPlanImageMap(relation);
            if ("cover".equals(relation.relationType)) {
                coverUrl = relation.publicUrl;
                continue;
            }
            galleryImages.add(image);
            if (hasText(relation.locationId)) {
                List<Map<String, Object>> images = locationImages.get(relation.locationId);
                if (images == null) {
                    images = new ArrayList<Map<String, Object>>();
                    locationImages.put(relation.locationId, images);
                }
                images.add(image);
            }
        }

        List<Map<String, Object>> locations = asMapList(targetPlan.get("locations"));
        for (Map<String, Object> location : locations) {
            String locationId = asString(location.get("id"));
            List<Map<String, Object>> images = locationImages.get(locationId);
            location.put("images", images == null ? new ArrayList<Map<String, Object>>() : images);
        }
        targetPlan.put("locations", locations);
        targetPlan.put("galleryImages", galleryImages);
        targetPlan.put("locationImages", locationImages);
        if (hasText(coverUrl)) {
            targetPlan.put("coverImage", coverUrl);
        }
        return targetPlan;
    }

    private Map<String, Object> toPlanImageMap(ExistingImageRelation relation) {
        Map<String, Object> image = new LinkedHashMap<String, Object>();
        image.put("id", relation.assetId == null ? null : String.valueOf(relation.assetId));
        image.put("url", relation.publicUrl);
        image.put("relationType", relation.relationType);
        image.put("locationId", relation.locationId);
        image.put("title", relation.title);
        image.put("mimeType", relation.mimeType);
        image.put("width", relation.width);
        image.put("height", relation.height);
        image.put("authorName", relation.authorName);
        image.put("authorUri", relation.authorUri);
        image.put("authorPhotoUri", relation.authorPhotoUri);
        return image;
    }

    private void deleteIfOrphan(Long assetId, String localPath) {
        if (assetId == null) {
            return;
        }
        int deleted = jdbcTemplate.update(SQL_DELETE_ASSET_IF_ORPHAN, assetId);
        if (deleted > 0) {
            deleteFile(localPath);
        }
    }

    private String writeJson(Map<String, Object> value) {
        try {
            return objectMapper.writeValueAsString(value);
        } catch (Exception e) {
            throw new IllegalStateException("Failed to serialize classic plan data", e);
        }
    }

    private Path buildAbsolutePath(String relativePath) {
        return Paths.get(properties.getDownloadRootDir()).resolve(relativePath).normalize();
    }

    private String buildRelativePath(String planId, String locationId, String fileExt) {
        String safePlanId = sanitizePathSegment(planId);
        String safeLocationId = sanitizePathSegment(locationId);
        String relativeDir = trimSlashes(properties.getRelativeDir());
        if (!hasText(relativeDir)) {
            return safePlanId + "/location_" + safeLocationId + "." + fileExt;
        }
        return relativeDir + "/" + safePlanId + "/location_" + safeLocationId + "." + fileExt;
    }

    private String buildPublicUrl(String relativePath) {
        return trimTrailingSlash(properties.getPublicBaseUrl()) + "/" + trimLeadingSlash(relativePath);
    }

    private void deleteIfReplaced(String oldLocalPath, String newLocalPath) {
        if (!hasText(oldLocalPath) || !hasText(newLocalPath) || oldLocalPath.equals(newLocalPath)) {
            return;
        }
        deleteFile(oldLocalPath);
    }

    private void deleteFile(String localPath) {
        if (!hasText(localPath)) {
            return;
        }
        try {
            Files.deleteIfExists(Paths.get(localPath));
        } catch (IOException e) {
            log.warn("Failed to delete classic plan image file {}: {}", localPath, e.getMessage());
        }
    }

    private ImageSize detectImageSize(byte[] bytes) {
        ImageSize imageSize = new ImageSize();
        try {
            BufferedImage image = ImageIO.read(new ByteArrayInputStream(bytes));
            if (image != null) {
                imageSize.width = image.getWidth();
                imageSize.height = image.getHeight();
            }
        } catch (IOException ignored) {
            // Keep width/height null when the decoder cannot identify the image.
        }
        return imageSize;
    }

    private String normalizeMimeType(MediaType mediaType) {
        if (mediaType == null) {
            return "image/jpeg";
        }
        String value = mediaType.toString().toLowerCase(Locale.ROOT);
        if (!value.startsWith("image/")) {
            return "image/jpeg";
        }
        return value;
    }

    private String resolveFileExtension(String mimeType) {
        if ("image/png".equalsIgnoreCase(mimeType)) {
            return "png";
        }
        if ("image/webp".equalsIgnoreCase(mimeType)) {
            return "webp";
        }
        return "jpg";
    }

    private Integer nullableInt(Integer value) {
        return value;
    }

    private Integer positiveOrFallback(Integer preferred, Integer fallback) {
        if (preferred != null && preferred > 0) {
            return preferred;
        }
        return fallback;
    }

    private String sanitizePathSegment(String value) {
        if (!hasText(value)) {
            return "unknown";
        }
        return value.replaceAll("[^A-Za-z0-9._-]", "_");
    }

    private String trimTrailingSlash(String value) {
        if (!hasText(value)) {
            return "";
        }
        return value.endsWith("/") ? value.substring(0, value.length() - 1) : value;
    }

    private String trimLeadingSlash(String value) {
        if (!hasText(value)) {
            return "";
        }
        return value.startsWith("/") ? value.substring(1) : value;
    }

    private String trimSlashes(String value) {
        return trimLeadingSlash(trimTrailingSlash(value));
    }

    private String urlEncode(String value) {
        try {
            return URLEncoder.encode(value, "UTF-8");
        } catch (Exception e) {
            throw new IllegalStateException("Failed to URL encode value", e);
        }
    }

    private String firstNonBlank(String left, String right) {
        return hasText(left) ? left : right;
    }

    private String truncate(String value, int maxLength) {
        if (value == null || value.length() <= maxLength) {
            return value;
        }
        return value.substring(0, maxLength);
    }

    private boolean hasText(String value) {
        return value != null && !value.trim().isEmpty();
    }

    private String resolveProvider() {
        String configured = asString(properties.getProvider());
        if (hasText(configured)) {
            String normalized = configured.trim().toLowerCase(Locale.ROOT);
            if (PROVIDER_FOURSQUARE.equals(normalized) && hasText(properties.getFoursquareApiKey())) {
                return PROVIDER_FOURSQUARE;
            }
            if (PROVIDER_GOOGLE.equals(normalized) && hasText(properties.getGoogleApiKey())) {
                return PROVIDER_GOOGLE;
            }
            if (!PROVIDER_AUTO.equals(normalized)) {
                return null;
            }
        }
        if (hasText(properties.getFoursquareApiKey())) {
            return PROVIDER_FOURSQUARE;
        }
        if (hasText(properties.getGoogleApiKey())) {
            return PROVIDER_GOOGLE;
        }
        return null;
    }

    private String asString(Object value) {
        return value == null ? null : String.valueOf(value);
    }

    private int asInt(Object value) {
        if (value == null) {
            return 0;
        }
        if (value instanceof Number) {
            return ((Number) value).intValue();
        }
        try {
            return Integer.parseInt(String.valueOf(value));
        } catch (NumberFormatException e) {
            return 0;
        }
    }

    private Long asLong(Object value) {
        if (value == null) {
            return null;
        }
        if (value instanceof Number) {
            return ((Number) value).longValue();
        }
        try {
            return Long.parseLong(String.valueOf(value));
        } catch (NumberFormatException e) {
            return null;
        }
    }

    private Integer asNullableInt(Object value) {
        if (value == null) {
            return null;
        }
        if (value instanceof Number) {
            return ((Number) value).intValue();
        }
        try {
            return Integer.valueOf(String.valueOf(value));
        } catch (NumberFormatException e) {
            return null;
        }
    }

    private Double asDouble(Object value) {
        if (value == null) {
            return null;
        }
        if (value instanceof Number) {
            return ((Number) value).doubleValue();
        }
        try {
            return Double.parseDouble(String.valueOf(value));
        } catch (NumberFormatException e) {
            return null;
        }
    }

    private Instant toInstant(Object value) {
        if (value == null) {
            return null;
        }
        if (value instanceof Timestamp) {
            return ((Timestamp) value).toInstant();
        }
        if (value instanceof OffsetDateTime) {
            return ((OffsetDateTime) value).toInstant();
        }
        if (value instanceof ZonedDateTime) {
            return ((ZonedDateTime) value).toInstant();
        }
        if (value instanceof Instant) {
            return (Instant) value;
        }
        try {
            return Instant.parse(String.valueOf(value));
        } catch (Exception e) {
            return null;
        }
    }

    private String sha256Hex(byte[] data) {
        try {
            MessageDigest messageDigest = MessageDigest.getInstance("SHA-256");
            byte[] digest = messageDigest.digest(data);
            StringBuilder sb = new StringBuilder();
            for (byte b : digest) {
                sb.append(String.format("%02x", b));
            }
            return sb.toString();
        } catch (Exception e) {
            throw new IllegalStateException("Failed to build SHA-256", e);
        }
    }

    private static class LocationCandidate {
        private String id;
        private String name;
        private double latitude;
        private double longitude;
    }

    private static class PlacePhotoCandidate {
        private String placeId;
        private String placeName;
        private String photoName;
        private Integer width;
        private Integer height;
        private String authorName = "";
        private String authorUri = "";
        private String authorPhotoUri = "";
    }

    private static class FoursquarePhotoCandidate {
        private String placeId;
        private String placeName;
        private String photoUrl;
        private Integer width;
        private Integer height;
    }

    private static class DownloadedImage {
        private String locationId;
        private String title;
        private String placeId;
        private String source;
        private String mimeType;
        private String fileExt;
        private long fileSize;
        private Integer width;
        private Integer height;
        private String authorName = "";
        private String authorUri = "";
        private String authorPhotoUri = "";
        private String localPath;
        private String publicUrl;
        private String sha256;
        private int sortOrder;
    }

    private static class ExistingImageRelation {
        private Long relationId;
        private String relationType;
        private String locationId;
        private int sortOrder;
        private Long assetId;
        private String title;
        private String publicUrl;
        private String localPath;
        private String mimeType;
        private Integer width;
        private Integer height;
        private String authorName = "";
        private String authorUri = "";
        private String authorPhotoUri = "";
    }

    private static class ImageSize {
        private Integer width;
        private Integer height;
    }
}
