# 地理编码实现变更说明

## 变更内容

### 修改前
- 使用 Nominatim API 进行在线地理编码
- 通过 HTTP 请求查询 OpenStreetMap 的 Nominatim 服务
- 需要网络连接，查询速度受网络影响

### 修改后
- 从本地 PostgreSQL 数据库 `production_db` 的 `t_place_decoder` 表查询坐标
- 支持精确匹配和模糊查询
- 查询速度快，不依赖外部网络

## 新增文件

1. **PlaceDecoder.java** - 地点解码器实体类
   - 路径：`src/main/java/com/example/plan/entity/PlaceDecoder.java`
   - 映射 `t_place_decoder` 表结构

2. **PlaceDecoderMapper.java** - MyBatis Mapper 接口
   - 路径：`src/main/java/com/example/plan/mapper/PlaceDecoderMapper.java`
   - 提供地点查询方法

3. **PlaceDecoderMapper.xml** - MyBatis XML 映射文件
   - 路径：`src/main/resources/mapper/PlaceDecoderMapper.xml`
   - 实现 SQL 查询逻辑

## 修改文件

1. **GeocodeUtil.java**
   - 移除 WebClient 和 Nominatim API 调用
   - 使用 PlaceDecoderMapper 查询数据库
   - 简化代码逻辑

2. **application.yml**
   - 数据库连接修改为 `production_db`
   - Nominatim 配置保留（可选择移除）

3. **DATABASE.md**
   - 更新数据库配置说明
   - 添加地理编码实现说明

## 查询逻辑

### 1. 精确匹配
```sql
WHERE name = #{name} OR name_en = #{name} OR name_zh = #{name}
```

### 2. 模糊查询（如果精确匹配无结果）
```sql
WHERE name ILIKE '%keyword%' 
   OR name_en ILIKE '%keyword%' 
   OR name_zh ILIKE '%keyword%'
```

### 3. 排序优先级
1. 中文名称完全匹配优先
2. 名称完全匹配次之
3. 英文名称完全匹配
4. 按 admin_level 升序（行政级别小的优先）

## 使用示例

```java
// 注入 GeocodeUtil
private final GeocodeUtil geocodeUtil;

// 查询坐标
Coordinate coord = geocodeUtil.geocode("北京", "zh-CN");
// 返回: Coordinate(lon=116.407395, lat=39.904211)
```

## 配置要求

确保 `application.yml` 中数据库配置正确：

```yaml
spring:
  datasource:
    url: jdbc:postgresql://localhost:5432/production_db
    username: postgres
    password: your_password
```

## 注意事项

1. **数据库依赖**：应用启动前需确保 `production_db` 数据库可访问
2. **数据完整性**：`t_place_decoder` 表需包含足够的地点数据
3. **性能优化**：建议在 `name`、`name_en`、`name_zh` 字段上创建索引

## 建议索引

```sql
-- 为提高查询性能，建议创建以下索引
CREATE INDEX IF NOT EXISTS idx_t_place_decoder_name ON t_place_decoder(name);
CREATE INDEX IF NOT EXISTS idx_t_place_decoder_name_en ON t_place_decoder(name_en);
CREATE INDEX IF NOT EXISTS idx_t_place_decoder_name_zh ON t_place_decoder(name_zh);
CREATE INDEX IF NOT EXISTS idx_t_place_decoder_admin_level ON t_place_decoder(admin_level);
```

## 回退方案

如需回退到 Nominatim API：
1. 恢复 `GeocodeUtil.java` 的原始实现
2. 确保 WebClientConfig 中的 nominatimClient Bean 配置正确
3. 检查 Nominatim 相关配置项
