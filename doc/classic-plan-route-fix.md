# 经典计划路线修复说明

## 问题背景

从 `classic_plan_detail_page.dart` 点击【使用此计划】后，加载到首页地图的路线不完整或错乱。
根本原因有两个：

1. **Flutter 端**：经典计划的 `vroomResponse` 是从每天的分段腿重新拼接构建的，跨天的路段（如第一天最后一个地点 → 第二天第一个地点）无法被包含进去，导致路线丢失。
2. **服务端**：`overviewGeometry`（全程路线概览）是通过手动拼接多段 polyline 坐标生成的，这种拼接方式容易出错，而且完全没有必要——Valhalla 路由引擎本身就能一次性返回完整路线。

## 设计原则

> 路线是路线，天数是天数，二者完全互不影响。天数只是划分地点的标签，不管天数怎么变，都不影响路线；只有地点增加或减少才改变路线。经典计划里的路线是一个固定模板。

## 改动说明

### 1. Flutter — `flutter-plan`

#### `lib/features/home/presentation/providers/plan_query_provider.dart`

- 删除了 `_buildCachedPreviewVroom()`（原来从每天分段腿重建 vroomResponse 的逻辑）。
- 新增 `_buildClassicVroom(TravelPlan plan)`：为经典计划构建轻量级 `VroomResponse`，仅携带 `overviewGeometry` 和 `order`，`routes` 为空列表。
- `_scheduleDraftRecompute()` 中增加守卫：`sourceType == 'classic_edit'` 时直接返回，不触发 recompute。经典计划路线固定，天数变化不应引发重新计算。

```dart
// 经典计划路线固定，天数变化不触发 recompute
if (state.currentDraftSourceType == 'classic_edit') return;
```

#### `lib/features/plan_editor/domain/models/plan_editor_models.dart`

- `ServerSnapshot.fromPlan()` 中，原来只要 `vroomResponse != null` 就从中构建 `routeLegs`。
- 改为：仅当 `vroomResponse != null && vroomResponse.routes.isNotEmpty` 时才从 vroomResponse 构建；否则 fallthrough 到 `plan.routes`。
- 经典计划的 vroomResponse.routes 为空，因此始终使用 `plan.routes`（包含全部腿，含跨天段）。

---

### 2. 服务端 — `wander-plan-server`

所有通过手动 decode → 合并坐标 → re-encode 方式拼接 polyline 的逻辑全部删除，统一改为单次多停靠点 Valhalla 调用。

#### `ClassicRouteMatrixService.java`

- 注入 `RouteGeometryService`。
- `buildRouteMatrix()` 中，原来对每对相邻地点分别调用 Valhalla 再手动拼接概览；现改为：
  - 调用 `routeGeometryService.resolveOrderedRouteGeometry(orderedCoords)` 一次性获取全程路线及各腿几何。
  - 各腿的 geometry 取自 `bundle.legGeometryAt(i)`，overview 取自 `bundle.getOverviewGeometry()`，直接赋值，不拼接。
- 删除了 `buildOverviewGeometry(List<PairRoute>)` 拼接方法。

#### `RouteGeometryService.java`

- 删除了 `buildOverviewGeometry(List<RouteSegment>)` 拼接方法。
- `resolveOrderedRouteGeometry(List<Coordinate> stops)` 已有实现：调用 Valhalla 多停靠点接口，返回 `GeometryBundle`，其中 `overviewGeometry` 来自 `trip.shape`，各腿 geometry 来自 `trip.legs[i].shape`，无需拼接。

#### `ClassicPlanResolverService.java`

- `buildOverviewGeometry()` 简化为直接返回 `plan.getOverviewGeometry()`，删除了原来的拼接 fallback 分支。

#### `PlanService.java`

- 删除了形如 `hasText(geometryBundle.getOverviewGeometry()) ? ... : routeGeometryService.buildOverviewGeometry(segments)` 的拼接 fallback，直接使用 `geometryBundle.getOverviewGeometry()`。

#### `PlanEditService.java`

- 注入 `RouteGeometryService`。
- recompute 流程中原来拼接 overviewGeometry 的逻辑，改为调用 `routeGeometryService.resolveOrderedRouteGeometry(orderedCoords)`，overview 取 `bundle.getOverviewGeometry()`。
- 删除了 `buildOverviewGeometry(List<RecomputeRouteSegment>)` 拼接方法。
- 移除了不再使用的 `PolylineUtil` import。

---

### 3. 定时任务 — `wander-plan-task`

#### `ClassicPlanCacheSyncJob.java` — `mergePlanWithGeometry()`

原来 Case B（planRoutes 非空且部分匹配）只把已匹配路线写回，不补充缺失的相邻腿。

**修复**：匹配完成后，按 `orderedPlaceIds` 顺序遍历相邻对，将 `planRoutes` 中不存在但 `generatedByIdPair` 中有的腿（通常是跨天过渡段）追加进去，确保缓存到 Redis 的计划包含完整路线。

```
orderedPlaceIds: [A, B, C, D]
planRoutes 原有: A→B, B→C         (跨天 C→D 缺失)
generatedByIdPair: A→B, B→C, C→D
修复后写入:       A→B, B→C, C→D   (补全)
```

---

## 变更文件汇总

| 文件 | 改动类型 |
|------|----------|
| `flutter-plan/lib/features/home/presentation/providers/plan_query_provider.dart` | 重构 classic vroom 构建逻辑，禁止 classic_edit recompute |
| `flutter-plan/lib/features/plan_editor/domain/models/plan_editor_models.dart` | routeLegs 构建 fallthrough 修复 |
| `wander-plan-server/.../ClassicRouteMatrixService.java` | 删除拼接，改为多点 Valhalla 调用 |
| `wander-plan-server/.../RouteGeometryService.java` | 删除 buildOverviewGeometry 拼接方法 |
| `wander-plan-server/.../ClassicPlanResolverService.java` | 删除拼接 fallback |
| `wander-plan-server/.../PlanService.java` | 删除拼接 fallback |
| `wander-plan-server/.../PlanEditService.java` | 删除拼接方法，改为多点 Valhalla 调用 |
| `wander-plan-task/.../ClassicPlanCacheSyncJob.java` | Case B 补全缺失相邻腿 |
