# Classic Plan ID Convention

## Goal

Keep curated classic-plan seed data readable now and easy to migrate to split tables later.

## Current Rule

Top-level plan IDs use normalized business codes plus a short suffix:

- `t_classic_plan.id`: `cp_<region_slug>_<days>d_<shortid>`
- `plan_data.id`: `tp_<region_slug>_<days>d_<shortid>`

`region_slug` should prefer short ASCII business slugs for curated seed data. For machine-generated plans, normalized Chinese text may be kept when no curated ASCII slug is provided.

Examples:

- `cp_diqing_5d_a1b2c3d4`
- `tp_diqing_5d_a1b2c3d4`
- `cp_xj_north_12d_9f8e7d6c`

Nested JSON IDs use stable ASCII slugs:

- location: `loc_<place_slug>`
- route: `route_<from_place_slug>_<to_place_slug>`

Examples:

- `loc_dukezong`
- `loc_songzanlin`
- `route_dukezong_songzanlin`

## Why This Rule

- Better than sequence-only IDs like `cp_149` or `loc_3` for manual maintenance.
- Supports multiple variants for the same region and day count without reusing the same top-level ID.
- Stable enough for app-side references in `locations`, `routes`, and `dailyItineraries`.
- Human-readable when debugging JSON payloads or repairing seed data.
- Does not rely on title text, localized labels, or database auto-increment behavior.

## Nested Slug Rule

- Use ASCII only.
- Prefer short business slugs, not full display names.
- Keep each ID within 64 characters when practical.
- Reuse the same location slug across variants of the same destination if it refers to the same place.
- If two places would collide, append a short suffix such as `_2` or a short hash.

Examples:

- Good: `loc_kanas`
- Good: `loc_kashgar_old_city`
- Avoid: `loc_喀什古城`
- Avoid: `loc_the_old_city_of_kashgar_prefecture_xinjiang_china`

## Migration Path For Split Tables

If classic plans are later normalized into relational tables, keep the current business IDs as stable codes and add surrogate keys for joins.

Recommended shape:

- `t_classic_plan`
  - `pk_id BIGSERIAL` or `UUID`
  - `plan_code VARCHAR(64)` unique, stores values like `cp_diqing_5d_a1b2c3d4`
- `t_classic_plan_location`
  - `pk_id BIGSERIAL`
  - `plan_pk_id`
  - `location_code VARCHAR(64)`, stores values like `loc_dukezong`
- `t_classic_plan_route`
  - `pk_id BIGSERIAL`
  - `plan_pk_id`
  - `route_code VARCHAR(64)`, stores values like `route_dukezong_songzanlin`
- relation tables use surrogate foreign keys internally, while import/export JSON can continue to use `*_code`

This keeps three properties:

- database joins remain efficient with integer or UUID keys
- seed data and exported JSON remain readable
- existing app-side reference semantics can be preserved during migration

## Practical Guidance

- For curated seed data, prefer `cp_<region>_<days>d_<shortid>` / `tp_<region>_<days>d_<shortid>` over sequence numbers.
- Reuse the same generated short suffix for the matching `cp_` and `tp_` pair in the same plan.
- For machine-generated large-scale data, UUID/ULID may be used for top-level rows, but retain readable `code` columns for import/export and diagnostics.
- Do not use numeric sequence assumptions in client logic.
