-- Migrate classic plan ids to:
--   cp_<region>_<days>d_<shortid>
--   tp_<region>_<days>d_<shortid>
--
-- This script updates:
--   1. t_classic_plan.id
--   2. t_classic_plan.plan_data->id
--   3. related plan_id foreign-key tables
--
-- Run after taking a DB backup.
-- After the migration, clear Redis keys matching classic_plan:*.

BEGIN;

CREATE OR REPLACE FUNCTION classic_plan_normalize_region(value TEXT)
RETURNS TEXT
LANGUAGE plpgsql
AS $$
DECLARE
    normalized TEXT;
BEGIN
    normalized := lower(coalesce(value, ''));
    normalized := translate(normalized, '，、；：·（）【】', '_________');
    normalized := regexp_replace(normalized, '[[:space:]/.,;:()\\[\\]{}-]+', '_', 'g');
    normalized := regexp_replace(normalized, '[^[:alnum:]_一-龥]+', '', 'g');
    normalized := regexp_replace(normalized, '_+', '_', 'g');
    normalized := btrim(normalized, '_');

    IF normalized = '' THEN
        normalized := 'region';
    END IF;

    RETURN left(normalized, 40);
END;
$$;

DROP TABLE IF EXISTS tmp_classic_plan_id_map;

CREATE TEMP TABLE tmp_classic_plan_id_map AS
WITH base AS (
    SELECT
        cp.id AS old_cp_id,
        coalesce(cp.plan_data ->> 'id', '') AS old_tp_id,
        COALESCE(
            CASE
                WHEN cp.id ~ '^cp_.+_[0-9]+d_[0-9a-f]{8}$'
                    THEN regexp_replace(cp.id, '^cp_(.+)_[0-9]+d_[0-9a-f]{8}$', '\1')
                WHEN cp.id ~ '^cp_.+_[0-9]+d$'
                    THEN regexp_replace(cp.id, '^cp_(.+)_[0-9]+d$', '\1')
                WHEN coalesce(cp.plan_data ->> 'id', '') ~ '^tp_.+_[0-9]+d_[0-9a-f]{8}$'
                    THEN regexp_replace(cp.plan_data ->> 'id', '^tp_(.+)_[0-9]+d_[0-9a-f]{8}$', '\1')
                WHEN coalesce(cp.plan_data ->> 'id', '') ~ '^tp_.+_[0-9]+d$'
                    THEN regexp_replace(cp.plan_data ->> 'id', '^tp_(.+)_[0-9]+d$', '\1')
                ELSE NULL
            END,
            classic_plan_normalize_region(regexp_replace(cp.title, '([0-9]+)(日|天).*$', ''))
        ) AS region_code,
        COALESCE(
            substring(cp.id FROM '_([0-9]+)d(_[0-9a-f]{8})?$')::INT,
            substring(coalesce(cp.plan_data ->> 'id', '') FROM '_([0-9]+)d(_[0-9a-f]{8})?$')::INT,
            substring(cp.title FROM '([0-9]+)(日|天)')::INT,
            CASE
                WHEN jsonb_typeof(cp.plan_data -> 'dailyItineraries') = 'array'
                    THEN jsonb_array_length(cp.plan_data -> 'dailyItineraries')
                ELSE NULL
            END,
            1
        ) AS days,
        CASE
            WHEN cp.id ~ '^cp_.+_[0-9]+d_[0-9a-f]{8}$'
                THEN regexp_replace(cp.id, '^cp_.+_[0-9]+d_([0-9a-f]{8})$', '\1')
            ELSE substring(md5(cp.id), 1, 8)
        END AS short_id
    FROM t_classic_plan cp
),
mapping AS (
    SELECT
        old_cp_id,
        old_tp_id,
        format('cp_%s_%sd_%s', left(region_code, 40), days, short_id) AS new_cp_id,
        format('tp_%s_%sd_%s', left(region_code, 40), days, short_id) AS new_tp_id
    FROM base
)
SELECT *
FROM mapping
WHERE old_cp_id <> new_cp_id
   OR old_tp_id <> new_tp_id;

DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM tmp_classic_plan_id_map
    ) THEN
        ALTER TABLE IF EXISTS t_classic_plan_image_rel
            DROP CONSTRAINT IF EXISTS t_classic_plan_image_rel_plan_id_fkey;

        ALTER TABLE IF EXISTS t_classic_plan_image_sync_state
            DROP CONSTRAINT IF EXISTS t_classic_plan_image_sync_state_plan_id_fkey;

        ALTER TABLE IF EXISTS t_classic_plan_enhance_sync_state
            DROP CONSTRAINT IF EXISTS t_classic_plan_enhance_sync_state_plan_id_fkey;

        IF to_regclass('public.t_classic_plan_image_rel') IS NOT NULL THEN
            UPDATE t_classic_plan_image_rel rel
            SET plan_id = map.new_cp_id
            FROM tmp_classic_plan_id_map map
            WHERE rel.plan_id = map.old_cp_id;
        END IF;

        IF to_regclass('public.t_classic_plan_image_sync_state') IS NOT NULL THEN
            UPDATE t_classic_plan_image_sync_state sync_state
            SET plan_id = map.new_cp_id
            FROM tmp_classic_plan_id_map map
            WHERE sync_state.plan_id = map.old_cp_id;
        END IF;

        IF to_regclass('public.t_classic_plan_enhance_sync_state') IS NOT NULL THEN
            UPDATE t_classic_plan_enhance_sync_state sync_state
            SET plan_id = map.new_cp_id
            FROM tmp_classic_plan_id_map map
            WHERE sync_state.plan_id = map.old_cp_id;
        END IF;

        UPDATE t_classic_plan cp
        SET id = map.new_cp_id,
            plan_data = jsonb_set(cp.plan_data, '{id}', to_jsonb(map.new_tp_id::TEXT), true)
        FROM tmp_classic_plan_id_map map
        WHERE cp.id = map.old_cp_id;

        ALTER TABLE IF EXISTS t_classic_plan_image_rel
            ADD CONSTRAINT t_classic_plan_image_rel_plan_id_fkey
            FOREIGN KEY (plan_id) REFERENCES t_classic_plan(id) ON DELETE CASCADE;

        ALTER TABLE IF EXISTS t_classic_plan_image_sync_state
            ADD CONSTRAINT t_classic_plan_image_sync_state_plan_id_fkey
            FOREIGN KEY (plan_id) REFERENCES t_classic_plan(id) ON DELETE CASCADE;

        ALTER TABLE IF EXISTS t_classic_plan_enhance_sync_state
            ADD CONSTRAINT t_classic_plan_enhance_sync_state_plan_id_fkey
            FOREIGN KEY (plan_id) REFERENCES t_classic_plan(id) ON DELETE CASCADE;
    END IF;
END $$;

COMMIT;
