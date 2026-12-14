# Wander Plan Server - 数据库集成说明

## 数据库配置

### 1. 使用PostgreSQL数据库 production_db

应用程序使用PostgreSQL的 `production_db` 数据库，该数据库包含：
- `t_place_decoder` 表：用于地点坐标查询（地理编码）
- `travel_plan` 表：用于存储旅行计划

### 2. 数据库连接配置

编辑 `src/main/resources/application.yml`，更新数据库连接信息：

```yaml
spring:
  datasource:
    url: jdbc:postgresql://localhost:5432/production_db
    username: postgres
    password: your_postgres_password
```

### 3. 初始化travel_plan表

如果 `travel_plan` 表不存在，执行以下脚本创建：

```bash
psql -U postgres -d production_db -f sql/init.sql
```

## 地理编码实现

### GeocodeUtil 工具类

现已修改为从数据库 `t_place_decoder` 表查询坐标，查询逻辑：

1. **精确匹配**：优先在 `name`、`name_en`、`name_zh` 字段中进行精确匹配
2. **模糊查询**：如果精确匹配无结果，则进行模糊查询（ILIKE）
3. **排序优先级**：
   - 中文名称完全匹配 > 名称完全匹配 > 英文名称完全匹配
   - 按 `admin_level` 升序排序（行政级别越小越优先）
4. **返回结果**：返回第一个匹配的坐标

### t_place_decoder 表结构

```sql
CREATE TABLE public.t_place_decoder (
    osm_id int8 NOT NULL,
    lon float8 NULL,
    lat float8 NULL,
    name varchar(255) NULL,
    name_en varchar(255) NULL,
    name_zh varchar(255) NULL,
    place varchar(100) NULL,
    amenity varchar(100) NULL,
    tourism varchar(100) NULL,
    shop varchar(100) NULL,
    highway varchar(100) NULL,
    admin_level int4 NULL,
    CONSTRAINT places_decoder_pkey PRIMARY KEY (osm_id)
);
```

## 新增接口说明

### 1. 保存旅行计划

**POST** `/api/plan/save`

请求体示例：
```json
{
  "planName": "北京三日游",
  "originalText": "我想去故宫、天坛、颐和园",
  "planResponse": {
    "order": ["故宫", "天坛", "颐和园"],
    "totalDistance": 25.5,
    "totalDuration": 1.5,
    "routes": [...]
  }
}
```

响应示例：
```json
{
  "code": 200,
  "message": "success",
  "data": 1
}
```

### 2. 分页查询旅行计划

**GET** `/api/plan/list?pageNum=1&pageSize=10`

响应示例：
```json
{
  "code": 200,
  "message": "success",
  "data": {
    "total": 100,
    "pageNum": 1,
    "pageSize": 10,
    "list": [
      {
        "id": 1,
        "planName": "北京三日游",
        "originalText": "我想去故宫、天坛、颐和园",
        "placesOrder": ["故宫", "天坛", "颐和园"],
        "totalDistance": 25.5,
        "totalDuration": 1.5,
        "routes": [...],
        "createTime": "2026-02-16 10:00:00",
        "updateTime": "2026-02-16 10:00:00"
      }
    ]
  }
}
```

### 3. 查询单个旅行计划

**GET** `/api/plan/{id}`

响应示例：同上的单个计划对象

### 4. 删除旅行计划

**DELETE** `/api/plan/{id}`

响应示例：
```json
{
  "code": 200,
  "message": "success",
  "data": null
}
```

## 技术栈

- **MyBatis 3.0.3**: 持久层框架
- **PostgreSQL**: 关系型数据库
- **PageHelper 2.1.0**: MyBatis分页插件
- **Spring Transaction**: 事务管理

## 项目结构

```
src/main/java/com/example/plan/
├── entity/              # 数据库实体类
│   └── TravelPlan.java
├── mapper/              # MyBatis Mapper接口
│   └── TravelPlanMapper.java
├── service/             # 服务层
│   ├── PlanService.java
│   └── TravelPlanService.java
├── dto/                 # 数据传输对象
│   ├── SavePlanRequest.java
│   ├── PageResult.java
│   └── TravelPlanVO.java
└── controller/          # 控制器
    └── PlanController.java

src/main/resources/
└── mapper/              # MyBatis XML映射文件
    └── TravelPlanMapper.xml

sql/
└── init.sql            # 数据库初始化脚本
```

## 使用说明

1. 启动PostgreSQL数据库服务
2. 创建数据库并执行初始化脚本
3. 更新application.yml中的数据库配置
4. 启动应用程序
5. 访问 http://localhost:8083/swagger-ui.html 查看API文档
