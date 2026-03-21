import 'package:isar/isar.dart';

part 'geo_info.g.dart';

/// 地名编解码信息（本地 Isar Collection）
@collection
class GeoInfo {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  late String placeName;

  /// 规范化名称（去掉省/市/区后缀）
  @Index()
  late String normalizedName;

  late double latitude;
  late double longitude;

  /// 行政级别：country / province / city / district / poi
  late String level;

  /// 国家代码
  String? countryCode;

  /// 省份
  String? province;

  /// 城市
  String? city;

  /// 行政区
  String? district;

  DateTime? updatedAt;
}
