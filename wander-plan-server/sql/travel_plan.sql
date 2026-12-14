-- 旅行计划表 DDL
-- 根据 TravelPlanMapper.xml 配置生成

DROP TABLE IF EXISTS travel_plan;

CREATE TABLE travel_plan (
    id BIGSERIAL PRIMARY KEY,
    plan_name VARCHAR(255) NOT NULL COMMENT '计划名称',
    original_text TEXT NOT NULL COMMENT '用户输入的原始文本',
    places_order TEXT NOT NULL COMMENT '地点顺序JSON数组',
    total_distance DOUBLE PRECISION COMMENT '总距离(公里)',
    total_duration DOUBLE PRECISION COMMENT '总时长(小时)',
    route_data TEXT COMMENT '路线详细数据JSON',
    create_time TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_time TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间'
);

-- 创建索引以提高查询性能
CREATE INDEX idx_travel_plan_create_time ON travel_plan(create_time DESC);
CREATE INDEX idx_travel_plan_name ON travel_plan(plan_name);

-- 添加表注释 (PostgreSQL)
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

-- 示例插入数据
-- INSERT INTO travel_plan (plan_name, original_text, places_order, total_distance, total_duration, route_data)
-- VALUES ('北京三日游', '我想去故宫、天坛、颐和园', 
--         '["故宫", "天坛", "颐和园"]', 25.5, 1.5, 
--         '[{"from":"故宫","to":"天坛","distance":8.5,"duration":0.5}]');
