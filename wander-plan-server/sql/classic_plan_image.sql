-- Classic plan image cache tables:
-- stores downloaded Google Places images and their relation to classic plans.

CREATE TABLE IF NOT EXISTS t_classic_plan_image_asset (
    id               BIGSERIAL PRIMARY KEY,
    source           VARCHAR(32)   NOT NULL DEFAULT 'google_places',
    source_place_id  VARCHAR(128),
    title            VARCHAR(255)  NOT NULL DEFAULT '',
    mime_type        VARCHAR(64)   NOT NULL DEFAULT '',
    file_ext         VARCHAR(16)   NOT NULL DEFAULT '',
    file_size        BIGINT        NOT NULL DEFAULT 0,
    width            INT,
    height           INT,
    author_name      VARCHAR(255)  NOT NULL DEFAULT '',
    author_uri       VARCHAR(512)  NOT NULL DEFAULT '',
    author_photo_uri VARCHAR(512)  NOT NULL DEFAULT '',
    local_path       VARCHAR(1024) NOT NULL,
    public_url       VARCHAR(1024) NOT NULL,
    sha256           VARCHAR(64)   NOT NULL DEFAULT '',
    status           VARCHAR(32)   NOT NULL DEFAULT 'READY',
    last_error       TEXT,
    created_at       TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
    updated_at       TIMESTAMPTZ   NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS t_classic_plan_image_rel (
    id            BIGSERIAL PRIMARY KEY,
    plan_id       VARCHAR(64)  NOT NULL REFERENCES t_classic_plan(id) ON DELETE CASCADE,
    image_id      BIGINT       NOT NULL REFERENCES t_classic_plan_image_asset(id) ON DELETE CASCADE,
    relation_type VARCHAR(32)  NOT NULL,
    location_id   VARCHAR(64)  NOT NULL DEFAULT '',
    sort_order    INT          NOT NULL DEFAULT 0,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    CONSTRAINT uk_t_classic_plan_image_rel_plan_type_location_sort
        UNIQUE (plan_id, relation_type, location_id, sort_order)
);

ALTER TABLE t_classic_plan_image_rel
    DROP CONSTRAINT IF EXISTS uk_t_classic_plan_image_rel_plan_type;

ALTER TABLE t_classic_plan_image_rel
    DROP CONSTRAINT IF EXISTS uk_t_classic_plan_image_rel_plan_type_location;

DO $$ BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'uk_t_classic_plan_image_rel_plan_type_location_sort'
    ) THEN
        ALTER TABLE t_classic_plan_image_rel
            ADD CONSTRAINT uk_t_classic_plan_image_rel_plan_type_location_sort
            UNIQUE (plan_id, relation_type, location_id, sort_order);
    END IF;
END $$;

UPDATE t_classic_plan_image_rel
SET location_id = ''
WHERE relation_type = 'cover' AND location_id <> '';

UPDATE t_classic_plan_image_rel
SET sort_order = 0
WHERE relation_type = 'cover' AND sort_order <> 0;

CREATE TABLE IF NOT EXISTS t_classic_plan_image_sync_state (
    plan_id       VARCHAR(64) PRIMARY KEY REFERENCES t_classic_plan(id) ON DELETE CASCADE,
    request_hash  VARCHAR(64),
    fail_count    INT         NOT NULL DEFAULT 0,
    last_error    TEXT,
    next_retry_at TIMESTAMPTZ,
    last_synced_at TIMESTAMPTZ,
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_t_classic_plan_image_sync_state_retry_at
    ON t_classic_plan_image_sync_state (next_retry_at);
