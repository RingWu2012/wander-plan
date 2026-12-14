# PROJECT_CONTEXT.md

Wander Plan is a travel-planning product: users describe or browse trips, the backend extracts places from text, geocodes them, optimizes the visiting order, and returns drivable routes; the Flutter app renders the plan on a map and supports editing, syncing, and sharing.

## Repository Layout

This is a monorepo with three applications plus shared docs:

| Directory | What it is |
|---|---|
| `flutter-plan/` | Flutter mobile/web client (Dart, Riverpod, Isar, PocketBase) |
| `wander-plan-server/` | Java 17 + Spring Boot 3.3 REST API (route planning, classic plans, geocoding) |
| `wander-plan-task/` | Java Spring Boot batch/sync jobs for classic-plan data (cache, enhance, image sync) |
| `doc/` | Cross-cutting conventions (e.g. classic-plan ID convention, route fixes) |

## Flutter App (`flutter-plan/`)

- **Entry**: `lib/main.dart`; layered as `lib/core/` (config, router, services, database, theme, widgets) and `lib/features/` (feature-first: `explore`, `home`, `map`, `plan`, `plan_editor`, `profile`, `settings`, `feedback`), each with `data` / `domain` / `presentation`.
- **State management**: Riverpod 2.x (`flutter_riverpod`); `riverpod_annotation` / `riverpod_generator` are in `pubspec` but **barely used** — most state is hand-written `StateNotifier`. Models via `freezed` + `json_serializable` (partial). Run codegen with `dart run build_runner build`.
- **Maps**: `flutter_map` (Android/web/desktop) + `apple_maps_flutter` (iOS). `map_config.dart` only has default center/zoom — light tiles currently hit public OSM, dark tiles Carto CDN (no MapTiler key wired yet).
- **Local storage**: Isar database (with `_native` / `_web` repository variants — web and native have split implementations, e.g. `classic_plan_repository_native.dart` / `_web.dart`).
- **Backend integration** (`lib/core/services/`):
  - `api_service.dart` / `dioProvider` → intended shared Dio (auth/error TODOs still open; many callers roll their own Dio)
  - `route_planning_service.dart` → `/api/plan/generate` (own Dio instance + VROOM models + polyline decode)
  - `geo_search_service.dart` → `/api/place/decode` (own Dio)
  - `pocketbase_service.dart` → PocketBase (device guest + Apple Sign-In, plan sync, sharing) via `package:http` + pocketbase SDK
  - `share_service.dart` / `deep_link_service.dart` → share posters (QR via `qr_flutter`) and `app_links` deep links
  - Local notifications for daily trip reminders.
- **Navigation**: Bottom tabs via `MainScaffold` + `IndexedStack`. Real navigation is mostly `Navigator.push(MaterialPageRoute(...))`. `lib/core/router/app_router.dart` is a stub (not wired to `MaterialApp`).
- **Environment**: `lib/core/config/app_env.dart` — all endpoints overridable via `--dart-define`. The defaults are `http://127.0.0.1:8083` for the API and `http://127.0.0.1:8090` for PocketBase. `GEO_BASE_URL` defaults to `API_BASE_URL`.
- **Run**: `flutter pub get && flutter run` (see `QUICK_START.md`, `USAGE_GUIDE.md`).
- **Hotspots (LOC, approx., excluding `*.g.dart` / `*.freezed.dart`)**:
  - `plan_query_provider.dart` ~1441 — plan phase, chips, editor, save, workspace, analytics
  - `home_map_view.dart` ~1115 — dual map stacks + custom Apple marker painting
  - `route_planning_service.dart` ~871 — models + HTTP + decode
  - `home_page.dart` ~853 — sheet UI + route-point selection fallbacks
  - `places_section.dart` ~847, `plan_repository_native.dart` ~810

### Flutter client review notes (2026-07-09)

Review of client code for performance, architecture, and product gaps. Use this as the backlog when optimizing the Flutter app. Strengths already present: PocketBase init is non-blocking at startup; text-plan path has `_requestSeq` race guard; geo search debounce ~300ms; explore list has paging + pull-to-refresh; native/web conditional exports; local workspace drafts for dirty plans.

#### P0 — performance / UX (do first)

1. **Coarse Riverpod watches cause full home rebuilds**  
   `HomePage` / `PlacesSection` use `ref.watch(planQueryProvider)` on the entire `PlanQueryState`. Editing notes, day index, or draft flags re-decodes polylines and rebuilds `HomeMapView`.  
   **Fix**: split providers (`routePreview`, `candidates`, `editorDraft`, `phase`) and/or `select(...)`; memoize route geometry by hash.

2. **iOS Apple Map full recreation on route/place change**  
   `HomeMapView` keys `AppleMap` with a fingerprint (`ValueKey`) and clears the controller in `didUpdateWidget`, forcing destroy/recreate. Custom annotation bitmaps are re-painted with `PictureRecorder`.  
   **Fix**: incremental polyline/annotation updates; cache marker bitmaps; avoid key-based full rebuilds when only geometry changes.

3. **Auto-replan is aggressive**  
   Chip add/remove/reorder schedules `/api/plan/generate` after 650ms (`_scheduleAutoReplan`). Sequential edits spam the backend (receive timeout up to 12s). Auto path is weaker on cancel than `submitTextQuery`'s `_requestSeq`.  
   **Fix**: longer debounce or explicit “生成路线”; cancel/seq for replan; show straight-line preview first.

4. **Heavy work inside `HomePage.build`**  
   Multi-level geometry fallback (overview → plan routes → vroom routes → straight line) runs every rebuild.  
   **Fix**: compute once into state / `routeGeometryProvider` when plan/vroom changes.

#### P1 — architecture / maintainability

5. **God objects** — split `plan_query_provider`, `home_map_view`, `route_planning_service` (models vs HTTP vs polyline utils), and home route-selection helpers out of the page.

6. **Riverpod half-adopted** — prefer injected `Provider`s over service singletons (`PocketBaseService.instance`, `RoutePlanningService.instance`, …); use codegen where it reduces boilerplate.

7. **Native/web repository drift** — `plan_repository_native` vs `_web` (and classic plan repos) duplicate business logic. Extract shared base; platform files only swap storage.

8. **Dead / incomplete router** — wire `go_router` (or delete stub) and unify deep links (`viewPlan` / `joinPlan`) with named routes.

#### P2 — network, data, product correctness

9. **Fragmented HTTP** — shared Dio with auth, logging, retry, and mapped errors; retire ad-hoc Dio/`http` where possible.

10. **LAN defaults in `AppEnv`** — clone/run fails off that network; add flavors or safer local defaults.

11. **Deep-link plan is incomplete** — `MainScaffold` builds `TravelPlan` with empty `routes` / `dailyItineraries` from PocketBase fields; map has no geometry until replan. Persist full snapshot or auto-replan after open.

12. **Public tile endpoints** — OSM/Carto are fine for dev; production needs a keyed provider + cache (MapTiler or self-hosted).

#### P3 — security, quality, hygiene

13. **Security** — API auth interceptor still TODO. Existing guest accounts created with a legacy shared password require the `POCKETBASE_DEVICE_PASSWORD` Dart define to sign back in after their saved session expires. Default HTTP LAN URLs are for development.

14. **Tests** — `test/widget_test.dart` is still the Flutter counter template; only light plan-editor model coverage. Prioritize pure polyline/route selection tests and notifier tests with mocked repos.

15. **Logging** — many `debugPrint` paths (including request bodies); gate with `kDebugMode` / a small logger.

16. **Deps** — both `http` and `dio`; freezed/equatable unevenly applied on large states.

17. **IndexedStack** keeps Home map + Explore + Profile alive (good for tab switch, costly on memory).

18. **Explore search** — local `_searchQuery` setState vs server search responsibilities can be clarified to avoid extra rebuilds.

#### Suggested implementation phases

| Phase | Scope | Outcome |
|---|---|---|
| Near-term (~1 week) | State `select`/split for map; stop AppleMap full rebuild; replan debounce + cancel; geometry memo | Home feels smooth under edit |
| Next (~2 weeks) | Shared Dio; complete deep-link plan payload; tile provider decision | Sharing + network reliability |
| Mid-term | Split god files; repository base; go_router | Faster safe iteration |
| Ongoing | Real unit tests; env flavors; release logging policy | Ship confidence |

#### Recommended next coding slice (when ready to implement)

Start with **home map performance**, not a full rewrite:

1. Narrow watches so map only rebuilds on locations / route geometry / phase.
2. Remove AppleMap `ValueKey` fingerprint rebuild; update polylines/annotations in place.
3. Cache decoded route points + Apple marker icons.
4. Harden auto-replan (debounce + request seq/cancel; optional manual generate).

Then product-correctness: deep-link full plan load, shared Dio, env/flavors.

## Backend API (`wander-plan-server/`)

Spring Boot service on port **8083** (`src/main/resources/application.yml`). Package root: `cn.wym.wander.plan` with standard `controller` / `service` / `mapper` (MyBatis) / `entity` / `dto` layers.

- **Core flow** (`POST /api/plan`): extract places from free text → geocode → optimize order → route → simplify geometry (Douglas-Peucker) → cache.
- **Controllers**: `PlanController`, `RouteController`, `PlaceController`, `ClassicPlanController`, `ClassicPlanAliasController`.
- **Classic plans**: curated/generated trip templates (`ClassicPlanService`, `ClassicPlanGenerateService`, `ClassicPlanResolverService`, `DailyItineraryService`); LLM-assisted generation via OpenAI-compatible endpoint configured under `plan.llm`.
- **External dependencies** (all configured in `application.yml`):
  - PostgreSQL `production_db` (tables `t_place_decoder`, `travel_plan`, classic-plan tables; init via `sql/init.sql`, see `DATABASE.md`)
  - Redis (route/geometry caching; segment TTL 30d, multi-path TTL 7d)
  - VROOM `:3000` (route optimization), Valhalla `:8002` (routing), HanLP `:8000` (Chinese NLP place extraction), Photon `:2322` (geocoding)
- **Run**: `mvn spring-boot:run`. Swagger UI at `/swagger-ui.html`.
- Note: README mentions OSRM/Nominatim but current config uses Valhalla/Photon — trust `application.yml`.

## Batch Jobs (`wander-plan-task/`)

Spring Boot app (`cn.wym.wander.task`) with three jobs syncing classic-plan data: `ClassicPlanCacheSyncJob`, `ClassicPlanEnhanceSyncJob`, `ClassicPlanImageSyncJob`.

## Conventions

- **Classic plan IDs** (`doc/classic-plan-id-convention.md`): `cp_<region_slug>_<days>d_<shortid>` for `t_classic_plan.id`, `tp_...` for `plan_data.id`; nested JSON uses `loc_<place_slug>` and `route_<from>_<to>` slugs. Prefer short ASCII slugs for curated seed data.
- Docs and comments are bilingual (Chinese/English); Chinese is common in READMEs and code comments.
- Flutter code that touches storage or platform APIs often ships paired `_native` / `_web` implementations — keep both in sync when changing one.

## Local Dev Stack (full)

1. PostgreSQL (`production_db`) + Redis
2. VROOM, Valhalla, HanLP, Photon services (ports 3000 / 8002 / 8000 / 2322)
3. `wander-plan-server` on 8083 (`mvn spring-boot:run`)
4. PocketBase on 8090
5. `flutter run` with `--dart-define` overrides pointing at your host IP

Run each Java module from its own directory. Set `DB_USER`, `DB_PASSWORD`, and
`REDIS_PASSWORD` in the environment, or use an ignored
`config/application-local.yml` in that module. The API reads `OPENAI_API_KEY`
for plan generation and the task reads `GOOGLE_PLACES_API_KEY` for image sync.
