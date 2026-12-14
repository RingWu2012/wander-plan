-- Classic Plan table: stores curated/preset travel plans
CREATE TABLE IF NOT EXISTS t_classic_plan (
    id          VARCHAR(64)  PRIMARY KEY,
    title       VARCHAR(255) NOT NULL,
    description TEXT         NOT NULL DEFAULT '',
    cover_image VARCHAR(512) NOT NULL DEFAULT '',
    view_count  INT          NOT NULL DEFAULT 0,
    like_count  INT          NOT NULL DEFAULT 0,
    plan_data   JSONB        NOT NULL,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- Index for pagination (most-recent first)
CREATE INDEX IF NOT EXISTS idx_t_classic_plan_created_at ON t_classic_plan (created_at DESC);

-- Optional geometry cache table:
-- run sql/classic_plan_geometry.sql to persist /api/plan/generate geometry output
-- and reduce heavy route-service calls during cache sync.
-- Optional image cache tables:
-- run sql/classic_plan_image.sql to persist downloaded Google Places cover images
-- and their relation to classic plans.

-- -------------------------------------------------------
-- Sample data (Tokyo 5-day classic plan)
-- -------------------------------------------------------
INSERT INTO t_classic_plan (id, title, description, cover_image, view_count, like_count, plan_data, created_at)
VALUES (
    'cp_tokyo_5d_a1b2c3d4',
    '东京5日精华游',
    '覆盖浅草寺、涉谷、富士山的经典东京五日游，含交通路线与推荐餐厅。',
    'https://cdn.example.com/covers/tokyo.jpg',
    12480,
    843,
    '{
      "id": "tp_tokyo_5d_a1b2c3d4",
      "title": "东京5日精华游",
      "userId": "system",
      "travelMode": "moderate",
      "coverImage": "https://cdn.example.com/covers/tokyo.jpg",
      "createdAt": "2025-12-01T08:00:00.000Z",
      "updatedAt": "2025-12-01T08:00:00.000Z",
      "locations": [
        {"id":"loc_1","name":"浅草寺","latitude":35.7148,"longitude":139.7967,"isDeleted":false,"order":1},
        {"id":"loc_2","name":"涉谷","latitude":35.6580,"longitude":139.7016,"isDeleted":false,"order":2},
        {"id":"loc_3","name":"新宿御苑","latitude":35.6852,"longitude":139.7100,"isDeleted":false,"order":3},
        {"id":"loc_4","name":"富士山","latitude":35.3606,"longitude":138.7274,"isDeleted":false,"order":4},
        {"id":"loc_5","name":"箱根","latitude":35.2328,"longitude":139.1069,"isDeleted":false,"order":5}
      ],
      "routes": [
        {
          "id":"route_1_2",
          "fromLocationId":"loc_1",
          "toLocationId":"loc_2",
          "distance":4.2,
          "duration":25,
          "points":[
            {"latitude":35.7148,"longitude":139.7967},
            {"latitude":35.6850,"longitude":139.7500},
            {"latitude":35.6580,"longitude":139.7016}
          ]
        }
      ],
      "dailyItineraries": [
        {"day":1,"locationIds":["loc_1","loc_2"],"routeIds":["route_1_2"],"totalDuration":180},
        {"day":2,"locationIds":["loc_3"],"routeIds":[],"totalDuration":120},
        {"day":3,"locationIds":["loc_4","loc_5"],"routeIds":[],"totalDuration":360}
      ]
    }',
    '2025-12-01T08:00:00+00:00'
) ON CONFLICT (id) DO NOTHING;
