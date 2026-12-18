# 漫游计划 · Wander Plan

漫游计划是一款以地图为起点的多站点旅行规划工具。输入目的地或一段旅行想法，查看路线和每日行程，或者在「探索」中找一条经典路线，改成自己的计划。

## 应用截图

| 首页 · 输入目的地 | 探索 · 经典路线 | 探索 · 加载状态 |
| :---: | :---: | :---: |
| <img src="doc/screenshots/home.jpg" width="240" alt="首页的完整地图、旅行规划输入框和导航栏"> | <img src="doc/screenshots/explore.jpg" width="240" alt="探索页的经典路线和天数筛选"> | <img src="doc/screenshots/explore-loading.jpg" width="240" alt="探索页加载经典路线时的状态"> |

| 经典路线 · 行程详情 | 我的 · 最近编辑 | 设置 · 外观与账号 |
| :---: | :---: | :---: |
| <img src="doc/screenshots/classic-plan-detail.jpg" width="240" alt="云南12日大环线的简介、途经地点和每日行程"> | <img src="doc/screenshots/profile.jpg" width="240" alt="我的页面和最近编辑的示例行程"> | <img src="doc/screenshots/settings.jpg" width="240" alt="设置页的主题、账号、语言及出行提醒选项"> |

## 安装与运行

项目包含 [Flutter 客户端](flutter-plan/)、[Spring Boot API](wander-plan-server/) 和 [定时任务](wander-plan-task/)。目前提供源码安装。

```bash
git clone https://github.com/RingWu2012/wander-plan.git
cd wander-plan
```

### 1. 启动客户端

准备 Flutter SDK（当前工作区使用 Flutter 3.41 / Dart 3.11）。iOS 和 macOS 需要 Xcode 与 CocoaPods，Android 需要 Android SDK。先用 `flutter doctor` 检查对应平台，再启动客户端。即使还没配置后端，也可以先查看应用界面。

```bash
cd flutter-plan
flutter pub get
flutter devices
flutter run -d macos
```

macOS 打包使用 `flutter build macos`，应用会生成在 `build/macos/Build/Products/Release/`。运行 iOS 模拟器时，将 `macos` 替换为 `flutter devices` 列出的设备 ID。真机调试需要在 `ios/Runner.xcworkspace` 的 **Signing & Capabilities** 中选择自己的团队和可用的 Bundle Identifier。

客户端默认连接本机的 API `127.0.0.1:8083` 和 PocketBase `127.0.0.1:8090`。真机上的 `127.0.0.1` 指向手机本身，请改用开发机的局域网地址，或使用自己的服务域名。Android Studio 模拟器连接宿主机可用 `10.0.2.2`。

```bash
# 在 flutter-plan/ 中运行。将示例 IP 和设备 ID 替换为实际值。
flutter run -d YOUR_DEVICE_ID \
  --dart-define=API_BASE_URL=http://192.0.2.10:8083 \
  --dart-define=GEO_BASE_URL=http://192.0.2.10:8083 \
  --dart-define=POCKETBASE_BASE_URL=http://192.0.2.10:8090
```

### 2. 启动计划 API

两个 Java 模块使用 Spring Boot 2.7.18 和 Java 8 编译目标。准备 JDK 8 或 17、Maven 3.8+、PostgreSQL 和 Redis。先建一个空的 `production_db`，然后从仓库根目录执行以下脚本。执行前按自己的 PostgreSQL 实例调整 `-h`、`-U` 和库名。

```bash
psql -h 127.0.0.1 -U postgres -d production_db -v ON_ERROR_STOP=1 \
  -f wander-plan-server/sql/init.sql \
  -f wander-plan-server/sql/place_decoder.sql \
  -f wander-plan-server/sql/classic_plan.sql \
  -f wander-plan-server/sql/classic_plan_alias.sql
```

`classic_plan.sql` 自带示例路线，其他地区的数据可按需导入 `sql/t_classic_plan_data*.sql`。地点表刚建好时为空，可以导入自己的地点数据，或者准备覆盖目标地区的 Photon 索引供地名解析使用。

从 `wander-plan-server/` 目录启动。通过环境变量设置 `DB_USER` 和 `DB_PASSWORD`，也可以使用该模块的 `config/application-local.yml`。Redis 启用了认证时，通过 Spring Boot 2.7 的 `SPRING_REDIS_PASSWORD` 提供密码，异机服务可以用 `SPRING_REDIS_HOST` 和 `SPRING_REDIS_PORT` 覆盖。

```bash
mvn spring-boot:run
```

服务默认监听 `8083`。先验证示例路线读取，再联调地点解析与规划。本机浏览器可以打开 [Swagger UI](http://localhost:8083/swagger-ui.html)。

```bash
curl --fail-with-body 'http://localhost:8083/api/classic-plans?page=1&pageSize=10'
```

### 3. 按需接入规划和同步服务

| 服务 | 默认端口 | 用途与准备工作 |
| --- | --- | --- |
| PostgreSQL / Redis | `5432` / `6379` | 地点和路线存储、缓存 |
| HanLP | `8000` | 从自然语言提取地点。此项目需要提供 `POST /parse` 的适配服务，返回 `result.ner/msra` |
| Photon | `2322` | 地名搜索补充。需准备相应地区的地理编码索引 |
| Valhalla | `8002` | 可达性检查与道路几何。需准备覆盖目标地区的路网瓦片 |
| VROOM | `3000` | 优化访问顺序。将 `auto` profile 的路由后端配置为 Valhalla |
| PocketBase | `8090` | 游客或用户登录、行程同步与分享。配置 `users`、`user_plans`，反馈功能另需 `user_feedback` |
| Nginx 或其他静态文件服务 | `8081`（示例） | 可选。对外提供定时任务生成的路线图片 |

![开发环境的 Docker 服务和端口示例](doc/screenshots/docker-services.jpg)

上图是开发环境示例。当前仓库未提供这套 Docker Compose、Photon 索引、Valhalla 瓦片或 PocketBase 迁移文件。配置结构可以参考 [后端配置](wander-plan-server/src/main/resources/application.yml) 和 [PocketBase 客户端读写字段](flutter-plan/lib/core/services/pocketbase_service.dart)。部署 PocketBase 时，按所有者、受邀用户与公开计划分别设置访问规则，并用两个测试账号验证。Web 客户端跨域访问时，请配置反向代理或服务端 CORS。

定时任务可从 `wander-plan-task/` 用 `mvn spring-boot:run` 单独启动，连接同一个数据库和 Redis。图片同步需配置 `GOOGLE_PLACES_API_KEY`、`CLASSIC_PLAN_IMAGE_DOWNLOAD_ROOT_DIR` 和 `CLASSIC_PLAN_IMAGE_PUBLIC_BASE_URL`，或设 `CLASSIC_PLAN_IMAGE_SYNC_ENABLED=false`。使用 API 的经典路线生成接口时，再配置 `OPENAI_API_KEY`。

## 使用方式

1. 在「首页」输入几个具体地点，或输入一段旅行想法。选择地点候选后，查看地图和按天展示的行程。
2. 在「探索」按目的地或天数找经典路线，打开详情后选择「使用此计划」，回到首页编辑。
3. 保存行程后，在「我的」查看已保存的计划，或从「最近编辑」继续修改。跨设备同步和在线分享依赖 PocketBase。

## 自托管与贡献

- 公开部署前，为 API 配置访问控制和 HTTPS，保护路线生成与别名管理接口。数据库、Redis 和路由服务建议仅在服务网络内开放。
- 本地配置、签名材料、数据库导出和真实行程日志请留在仓库外。问题报告请附运行平台、复现步骤和脱敏后的日志。
- 欢迎通过 [Issues](https://github.com/RingWu2012/wander-plan/issues) 分享反馈、提出改进或讨论可复现的问题。

## 许可证

项目正在准备开源，根目录许可证尚未确定。第三方地图、地点数据和图片分别遵循其来源的使用条款。
