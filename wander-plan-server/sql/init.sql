-- 创建旅行计划表
CREATE TABLE IF NOT EXISTS travel_plan (
    id BIGSERIAL PRIMARY KEY,
    plan_name VARCHAR(255) NOT NULL,
    original_text TEXT NOT NULL,
    places_order TEXT NOT NULL,
    total_distance DOUBLE PRECISION,
    total_duration DOUBLE PRECISION,
    route_data TEXT,
    create_time TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    update_time TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 创建索引
CREATE INDEX idx_travel_plan_create_time ON travel_plan(create_time DESC);
CREATE INDEX idx_travel_plan_name ON travel_plan(plan_name);

-- 添加注释
COMMENT ON TABLE travel_plan IS '旅行计划表';
COMMENT ON COLUMN travel_plan.id IS '主键ID';
COMMENT ON COLUMN travel_plan.plan_name IS '计划名称';
COMMENT ON COLUMN travel_plan.original_text IS '用户输入的原始文本';
COMMENT ON COLUMN travel_plan.places_order IS '地点顺序JSON数组';
COMMENT ON COLUMN travel_plan.total_distance IS '总距离(公里)';
COMMENT ON COLUMN travel_plan.total_duration IS '总时长(小时)';
COMMENT ON COLUMN travel_plan.route_data IS '路线详细数据JSON';
COMMENT ON COLUMN travel_plan.create_time IS '创建时间';
COMMENT ON COLUMN travel_plan.update_time IS '更新时间';
