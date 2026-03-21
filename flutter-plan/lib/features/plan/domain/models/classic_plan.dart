import 'package:freezed_annotation/freezed_annotation.dart';
import 'travel_plan.dart';

part 'classic_plan.freezed.dart';
part 'classic_plan.g.dart';

/// 经典旅行计划
@freezed
class ClassicPlan with _$ClassicPlan {
  const factory ClassicPlan({
    required String id,
    required String title,
    required String description,
    required String coverImage,
    required int viewCount,
    required int likeCount,
    required TravelPlan plan,
    DateTime? createdAt,
  }) = _ClassicPlan;

  factory ClassicPlan.fromJson(Map<String, dynamic> json) =>
      _$ClassicPlanFromJson(json);
}
