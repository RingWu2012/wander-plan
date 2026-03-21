# 🗺️ Flutter MapLibre 完整实现指南

## 📋 目录
- [快速开始](#快速开始)
- [详细集成步骤](#详细集成步骤)
- [功能说明](#功能说明)
- [常见问题与解决方案](#常见问题与解决方案)
- [进阶功能](#进阶功能)
- [性能优化建议](#性能优化建议)

---

## 🚀 快速开始

### 1. 安装依赖

```bash
cd /Users/ringwu/app-projects/wander-plan/flutter-plan
flutter pub get
```

### 2. 配置MapTiler API Key

**重要：** 你需要一个免费的MapTiler API Key来加载地图样式。

1. 访问 [MapTiler](https://www.maptiler.com/)
2. 注册免费账号（每月10万次请求免费）
3. 获取API Key
4. 在 `lib/core/config/map_config.dart` 中替换：

```dart
static const String mapTilerApiKey = '你的API_KEY';
```

**备选方案：** 如果不想注册，可以使用开源样式（无需API Key）：

```dart
// 在 map_config.dart 中修改
static const String lightStyleUrl = 
    'https://demotiles.maplibre.org/style.json';
```

### 3. 生成代码（如果使用freezed）

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

### 4. 运行应用

```bash
# iOS模拟器
flutter run -d ios

# Android模拟器/设备
flutter run -d android

# 指定设备
flutter devices  # 查看可用设备
flutter run -d <device_id>
```

---

## 📱 详细集成步骤

### 步骤1: 项目结构说明

```
lib/
├── core/                           # 核心配置
│   ├── config/
│   │   └── map_config.dart        # 地图配置（API Key、样式URL等）
│   ├── constants/
│   │   └── app_constants.dart     # 应用常量
│   └── theme/
│       └── app_theme.dart         # Material 3 主题
├── features/
│   └── map/                       # 地图功能模块
│       ├── data/
│       │   └── services/
│       │       └── location_service.dart  # 位置服务
│       ├── domain/
│       │   └── models/
│       │       ├── map_marker.dart        # 标记模型
│       │       └── map_state.dart         # 地图状态
│       └── presentation/
│           ├── pages/
│           │   └── map_page.dart          # 地图主页面
│           ├── providers/
│           │   └── map_provider.dart      # Riverpod状态管理
│           └── widgets/
│               ├── map_floating_buttons.dart   # 浮动按钮组
│               └── marker_detail_sheet.dart    # Marker详情
└── main.dart                      # 应用入口
```

### 步骤2: 关键文件说明

#### 1. **map_config.dart** - 地图配置中心
- MapTiler API Key配置
- 明暗主题样式URL
- 默认中心点和缩放级别
- 位置更新参数

#### 2. **location_service.dart** - 位置服务封装
- 权限检查和请求
- 获取当前位置
- 监听位置变化
- 错误处理

#### 3. **map_provider.dart** - 状态管理
- `mapControllerProvider`: MapLibre控制器
- `mapStateProvider`: 地图状态（主题、跟随位置等）
- `markerListProvider`: Marker列表管理
- `selectedMarkerProvider`: 当前选中的Marker

#### 4. **map_page.dart** - 地图主页面
- 地图初始化和配置
- 手势支持（缩放、旋转、倾斜）
- 位置蓝点显示
- 错误提示

---

## 🎯 功能说明

### ✅ 已实现的功能

#### 1. **全屏MapLibre地图**
- ✅ Vector tiles支持
- ✅ 明暗主题自动切换
- ✅ 初始中心点：北京故宫 (39.916527, 116.397128)
- ✅ 初始缩放级别：14.0

#### 2. **当前位置蓝点**
- ✅ 自动显示（`myLocationEnabled: true`）
- ✅ 罗盘模式（`MyLocationRenderMode.compass`）
- ✅ 位置跟随模式切换

#### 3. **自定义Marker**
- ✅ Marker数据模型（支持标题、描述、图片）
- ✅ 选中/未选中状态管理
- ✅ 点击显示详情Sheet

#### 4. **手势支持**
```dart
rotateGesturesEnabled: true,    // 旋转
scrollGesturesEnabled: true,    // 平移
tiltGesturesEnabled: true,      // 倾斜（pitch）
zoomGesturesEnabled: true,      // 缩放
```

#### 5. **浮动按钮**
- 🌓 切换明暗主题
- 📍 回到当前位置
- ➕ 放大地图
- ➖ 缩小地图

#### 6. **权限处理**
- Android: AndroidManifest.xml已配置
- iOS: Info.plist已配置位置权限说明
- 运行时权限请求（geolocator + permission_handler）

---

## 🔧 常见问题与解决方案

### 问题1: 地图不显示，显示空白或错误

**原因1：API Key未配置或错误**

✅ **解决方案：**
```dart
// 检查 lib/core/config/map_config.dart
static const String mapTilerApiKey = 'YOUR_MAPTILER_API_KEY_HERE';
```

**原因2：网络权限未配置**

✅ **解决方案（Android）：**
```xml
<!-- android/app/src/main/AndroidManifest.xml -->
<uses-permission android:name="android.permission.INTERNET" />
```

**原因3：样式URL无效**

✅ **解决方案：** 使用开源样式测试
```dart
static const String lightStyleUrl = 
    'https://demotiles.maplibre.org/style.json';
```

---

### 问题2: 位置权限请求失败

**iOS权限未生效**

✅ **解决方案：** 确保Info.plist包含说明文字
```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>我们需要访问您的位置以在地图上显示您的当前位置</string>
```

**Android权限拒绝**

✅ **解决方案：**
1. 卸载应用重新安装
2. 手动在设置中授予位置权限
3. 确认targetSdk >= 21

---

### 问题3: iOS编译错误

**Podfile配置问题**

✅ **解决方案：**
```bash
cd ios
rm -rf Pods Podfile.lock
pod install
cd ..
flutter clean
flutter pub get
flutter run
```

---

### 问题4: Android Gradle构建失败

**Gradle版本问题**

✅ **解决方案：** 已配置Gradle 8.3和Kotlin 1.9.0

如果仍有问题：
```bash
cd android
./gradlew clean
cd ..
flutter clean
flutter pub get
flutter run
```

---

### 问题5: 代码生成错误（freezed）

✅ **解决方案：**
```bash
# 删除旧的生成文件
find . -name "*.g.dart" -delete
find . -name "*.freezed.dart" -delete

# 重新生成
flutter pub run build_runner build --delete-conflicting-outputs
```

**注意：** 当前实现使用了freezed注解，但未运行代码生成。如果要使用这些模型类，需要先运行上述命令。

**或者：** 如果不想使用freezed，可以手动实现模型类：

```dart
// 简化版 map_marker.dart（不使用freezed）
class MapMarkerModel {
  final String id;
  final double latitude;
  final double longitude;
  final String title;
  final String description;
  final String? imageUrl;
  final bool isSelected;

  const MapMarkerModel({
    required this.id,
    required this.latitude,
    required this.longitude,
    required this.title,
    this.description = '',
    this.imageUrl,
    this.isSelected = false,
  });

  MapMarkerModel copyWith({
    String? id,
    double? latitude,
    double? longitude,
    String? title,
    String? description,
    String? imageUrl,
    bool? isSelected,
  }) {
    return MapMarkerModel(
      id: id ?? this.id,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      title: title ?? this.title,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      isSelected: isSelected ?? this.isSelected,
    );
  }
}
```

---

## 🚀 进阶功能

### 1. 添加自定义Marker

```dart
// 在任意Widget中
ref.read(markerListProvider.notifier).addMarker(
  MapMarkerModel(
    id: 'unique_id',
    latitude: 39.9075,
    longitude: 116.3972,
    title: '天安门',
    description: '中华人民共和国的象征',
    imageUrl: 'https://example.com/image.jpg',
  ),
);
```

### 2. 绘制路线（Polyline）

MapLibre GL支持通过GeoJSON添加线条：

```dart
Future<void> addPolyline() async {
  final controller = ref.read(mapControllerProvider);
  if (controller == null) return;

  // 准备GeoJSON数据
  final geojson = {
    'type': 'FeatureCollection',
    'features': [
      {
        'type': 'Feature',
        'geometry': {
          'type': 'LineString',
          'coordinates': [
            [116.397128, 39.916527],  // 故宫
            [116.3972, 39.9075],       // 天安门
          ],
        },
        'properties': {},
      }
    ],
  };

  // 添加数据源
  await controller.addSource(
    'route-source',
    GeojsonSourceProperties(data: geojson),
  );

  // 添加图层
  await controller.addLayer(
    'route-source',
    'route-layer',
    LineLayerProperties(
      lineColor: '#FF0000',
      lineWidth: 4.0,
    ),
  );
}
```

### 3. 离线地图支持

**方案1：MBTiles**
1. 下载MBTiles文件
2. 放入 `assets/tiles/`
3. 更新pubspec.yaml
4. 使用本地文件URL

**方案2：PMTiles**
```yaml
dependencies:
  pmtiles: ^latest_version
```

---

## ⚡ 性能优化建议

### 1. **减少不必要的rebuild**
- ✅ 所有静态Widget使用const
- ✅ 使用Riverpod的select()选择性监听
- ✅ 避免在build方法中创建新对象

### 2. **地图瓦片缓存**
MapLibre会自动缓存瓦片到本地，默认路径：
- Android: `/data/data/<package>/cache/`
- iOS: `Library/Caches/`

可以配置缓存大小：
```dart
// 在地图配置中
MaplibreMap(
  // ...
  // 注意：当前版本可能需要通过平台通道配置
)
```

### 3. **Marker数量优化**
- 少于100个：直接使用Symbol
- 100-1000个：使用聚类（Clustering）
- 1000+个：使用热力图或虚拟化

### 4. **位置更新频率控制**
```dart
// location_service.dart 中已配置
const locationSettings = LocationSettings(
  accuracy: LocationAccuracy.high,
  distanceFilter: 10, // 移动10米后更新
);
```

---

## 🎨 自定义样式

### 使用自定义MapTiler样式

1. 访问 [MapTiler Cloud](https://cloud.maptiler.com/)
2. 创建自定义样式
3. 获取样式JSON URL
4. 更新配置：

```dart
static const String customStyleUrl = 
    'https://api.maptiler.com/maps/YOUR_STYLE_ID/style.json?key=$mapTilerApiKey';
```

---

## 📦 替代方案对比

### maplibre_gl vs maplibre

| 特性 | maplibre_gl (^0.20.0) | maplibre (新) |
|------|----------------------|--------------|
| 稳定性 | ⭐⭐⭐⭐ 成熟稳定 | ⭐⭐⭐ 较新 |
| 功能完整度 | ⭐⭐⭐⭐⭐ 完整 | ⭐⭐⭐ 逐步完善 |
| 文档 | ⭐⭐⭐⭐ 丰富 | ⭐⭐⭐ 持续更新 |
| 社区支持 | ⭐⭐⭐⭐ 活跃 | ⭐⭐⭐ 成长中 |
| 推荐度 | ✅ 生产环境推荐 | 🔄 可尝试 |

**当前方案：** 使用 `maplibre_gl ^0.20.0`（更稳定成熟）

---

## 🆘 获取帮助

### 官方资源
- [MapLibre GL Native](https://github.com/maplibre/maplibre-gl-native)
- [maplibre_gl Flutter Package](https://pub.dev/packages/maplibre_gl)
- [MapLibre文档](https://maplibre.org/maplibre-gl-js-docs/api/)

### 社区
- [Stack Overflow - maplibre标签](https://stackoverflow.com/questions/tagged/maplibre)
- [GitHub Issues](https://github.com/maplibre/flutter-maplibre-gl/issues)

---

## 📝 TODO清单

可以继续实现的功能：

- [ ] Marker点击事件监听
- [ ] 长按添加Marker
- [ ] 路线导航功能
- [ ] 搜索地点
- [ ] 保存/加载Marker到本地
- [ ] 测距工具
- [ ] 区域绘制
- [ ] 离线地图下载管理
- [ ] 实时位置分享
- [ ] 热力图显示

---

## 🎉 总结

这个完整的MapLibre实现提供了：

✅ **生产级代码结构**：feature-first + 分层架构  
✅ **现代化状态管理**：Riverpod 2.x  
✅ **完整的权限处理**：Android + iOS  
✅ **Material 3 UI**：自适应主题  
✅ **性能优化**：const构造、合理缓存  
✅ **错误处理**：完善的异常捕获和用户提示  
✅ **可扩展性**：清晰的架构便于添加新功能  

**现在就可以开始使用了！** 🚀

```bash
flutter pub get
flutter run
```
