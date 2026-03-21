-- Geometry cache table for classic plans.
-- Stores /api/plan/generate output to avoid calling heavy route service every sync.
CREATE TABLE IF NOT EXISTS t_classic_plan_geometry (
    plan_id       VARCHAR(64) PRIMARY KEY,
    request_hash  VARCHAR(64),
    geometry_data JSONB,
    generated_at  TIMESTAMPTZ,
    fail_count    INT          NOT NULL DEFAULT 0,
    last_error    TEXT,
    next_retry_at TIMESTAMPTZ,
    updated_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_t_classic_plan_geometry_retry_at
    ON t_classic_plan_geometry (next_retry_at);
