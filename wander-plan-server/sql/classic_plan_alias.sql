-- Alias table for classic-plan retrieval fallback and运营配置
CREATE TABLE IF NOT EXISTS t_classic_plan_alias (
    id               BIGSERIAL PRIMARY KEY,
    alias            VARCHAR(128) NOT NULL,
    normalized_alias VARCHAR(128) NOT NULL,
    keywords_text    TEXT         NOT NULL,
    enabled          BOOLEAN      NOT NULL DEFAULT TRUE,
    priority         INT          NOT NULL DEFAULT 0,
    note             VARCHAR(255) NOT NULL DEFAULT '',
    created_at       TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at       TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

CREATE UNIQUE INDEX IF NOT EXISTS uk_t_classic_plan_alias_normalized
    ON t_classic_plan_alias (normalized_alias);

CREATE INDEX IF NOT EXISTS idx_t_classic_plan_alias_enabled_priority
    ON t_classic_plan_alias (enabled DESC, priority DESC, updated_at DESC);

INSERT INTO t_classic_plan_alias (alias, normalized_alias, keywords_text, enabled, priority, note)
VALUES
    ('川西', '川西', '川西,川藏线,川藏南线,318,318国道,康定,新都桥,理塘,林芝', TRUE, 100, '默认种子'),
    ('川西游', '川西游', '川西,川藏线,川藏南线,318,318国道,康定,新都桥,理塘,林芝', TRUE, 90, '默认种子'),
    ('318', '318', '318,318国道,g318,国道318,川藏线,川藏南线,康定,新都桥,理塘,林芝,拉萨', TRUE, 100, '默认种子'),
    ('318自驾', '318自驾', '318,318国道,g318,国道318,川藏线,川藏南线,康定,新都桥,理塘,林芝,拉萨', TRUE, 95, '默认种子'),
    ('川藏线', '川藏线', '川藏线,川藏南线,318,318国道,康定,新都桥,理塘,林芝,拉萨', TRUE, 100, '默认种子'),
    ('川藏南线', '川藏南线', '川藏线,川藏南线,318,318国道,康定,新都桥,理塘,林芝,拉萨', TRUE, 95, '默认种子'),
    ('g318', 'g318', '318,318国道,g318,国道318,川藏线,川藏南线,康定,新都桥,理塘,林芝,拉萨', TRUE, 90, '默认种子')
ON CONFLICT (normalized_alias) DO NOTHING;
