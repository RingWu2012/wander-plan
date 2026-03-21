import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 位置服务
class LocationService {
  /// 检查位置权限
  Future<bool> checkPermission() async {
    final status = await Permission.location.status;
    return status.isGranted;
  }

  /// 请求位置权限
  Future<bool> requestPermission() async {
    final status = await Permission.location.request();
    return status.isGranted;
  }

  /// 检查位置服务是否开启
  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  /// 获取当前位置
  Future<Position> getCurrentPosition() async {
    // 检查权限
    if (!await checkPermission()) {
      final granted = await requestPermission();
      if (!granted) {
        throw Exception('位置权限未授予');
      }
    }

    // 检查位置服务
    if (!await isLocationServiceEnabled()) {
      throw Exception('位置服务未开启');
    }

    // 获取位置
    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  /// 监听位置变化
  Stream<Position> getPositionStream() {
    const locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10, // 移动10米后更新
    );

    return Geolocator.getPositionStream(locationSettings: locationSettings);
  }
}

/// LocationService Provider
final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});
