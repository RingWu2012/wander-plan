# Flutter MapLibre 地图应用

> 这是早期地图集成记录。当前项目的安装步骤、平台说明和应用截图见 [仓库 README](../README.md)。

一个功能完整的Flutter地图应用，使用MapLibre GL实现，包含位置追踪、标记、路线绘制等功能。

## 功能特性

✅ 全屏MapLibre地图，支持vector tiles  
✅ 实时位置追踪（蓝点显示）  
✅ 自定义Marker标记  
✅ 路线/多边形绘制  
✅ 明暗主题自动切换  
✅ 手势支持（缩放、旋转、倾斜）  
✅ 权限处理（Android/iOS）  
✅ 离线地图支持（可选）  

## 快速开始

### 1. 安装依赖

```bash
flutter pub get
```

### 2. 配置MapTiler API Key（免费）

1. 访问 https://www.maptiler.com/ 注册账号
2. 获取免费API Key
3. 在 `lib/core/config/map_config.dart` 中替换你的API Key

### 3. 运行应用

```bash
flutter run
```

## 平台配置

### Android

在 `android/app/src/main/AndroidManifest.xml` 中已配置：
- 互联网权限
- 位置权限（精确和粗略）

### iOS

在 `ios/Runner/Info.plist` 中已配置：
- 位置权限说明
- App Transport Security

## 项目结构

```
lib/
├── core/                # 核心配置和工具
│   ├── config/         # 配置文件
│   ├── constants/      # 常量定义
│   └── theme/          # 主题配置
├── features/           # 功能模块
│   └── map/
│       ├── data/       # 数据层
│       ├── domain/     # 领域层
│       └── presentation/  # 表现层
└── main.dart          # 应用入口
```

## 技术栈

- Flutter 3.x
- Dart 3.x (null-safety)
- MapLibre GL ^0.20.0
- Riverpod 2.x (状态管理)
- Geolocator (位置服务)
- Permission Handler (权限管理)

## 常见问题

### 1. iOS位置权限不生效
确保Info.plist中包含位置权限说明文字。

### 2. Android地图不显示
检查网络权限和API Key配置。

### 3. Web平台地图不显示
MapLibre GL在Web上需要特殊配置，当前版本主要支持移动端。

## 许可证

项目许可证状态见 [仓库 README](../README.md#许可证)。
