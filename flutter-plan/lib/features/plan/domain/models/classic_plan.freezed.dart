// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'classic_plan.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

ClassicPlan _$ClassicPlanFromJson(Map<String, dynamic> json) {
  return _ClassicPlan.fromJson(json);
}

/// @nodoc
mixin _$ClassicPlan {
  String get id => throw _privateConstructorUsedError;
  String get title => throw _privateConstructorUsedError;
  String get description => throw _privateConstructorUsedError;
  String get coverImage => throw _privateConstructorUsedError;
  int get viewCount => throw _privateConstructorUsedError;
  int get likeCount => throw _privateConstructorUsedError;
  TravelPlan get plan => throw _privateConstructorUsedError;
  DateTime? get createdAt => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $ClassicPlanCopyWith<ClassicPlan> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ClassicPlanCopyWith<$Res> {
  factory $ClassicPlanCopyWith(
          ClassicPlan value, $Res Function(ClassicPlan) then) =
      _$ClassicPlanCopyWithImpl<$Res, ClassicPlan>;
  @useResult
  $Res call(
      {String id,
      String title,
      String description,
      String coverImage,
      int viewCount,
      int likeCount,
      TravelPlan plan,
      DateTime? createdAt});

  $TravelPlanCopyWith<$Res> get plan;
}

/// @nodoc
class _$ClassicPlanCopyWithImpl<$Res, $Val extends ClassicPlan>
    implements $ClassicPlanCopyWith<$Res> {
  _$ClassicPlanCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? title = null,
    Object? description = null,
    Object? coverImage = null,
    Object? viewCount = null,
    Object? likeCount = null,
    Object? plan = null,
    Object? createdAt = freezed,
  }) {
    return _then(_value.copyWith(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      title: null == title
          ? _value.title
          : title // ignore: cast_nullable_to_non_nullable
              as String,
      description: null == description
          ? _value.description
          : description // ignore: cast_nullable_to_non_nullable
              as String,
      coverImage: null == coverImage
          ? _value.coverImage
          : coverImage // ignore: cast_nullable_to_non_nullable
              as String,
      viewCount: null == viewCount
          ? _value.viewCount
          : viewCount // ignore: cast_nullable_to_non_nullable
              as int,
      likeCount: null == likeCount
          ? _value.likeCount
          : likeCount // ignore: cast_nullable_to_non_nullable
              as int,
      plan: null == plan
          ? _value.plan
          : plan // ignore: cast_nullable_to_non_nullable
              as TravelPlan,
      createdAt: freezed == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ) as $Val);
  }

  @override
  @pragma('vm:prefer-inline')
  $TravelPlanCopyWith<$Res> get plan {
    return $TravelPlanCopyWith<$Res>(_value.plan, (value) {
      return _then(_value.copyWith(plan: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$ClassicPlanImplCopyWith<$Res>
    implements $ClassicPlanCopyWith<$Res> {
  factory _$$ClassicPlanImplCopyWith(
          _$ClassicPlanImpl value, $Res Function(_$ClassicPlanImpl) then) =
      __$$ClassicPlanImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String id,
      String title,
      String description,
      String coverImage,
      int viewCount,
      int likeCount,
      TravelPlan plan,
      DateTime? createdAt});

  @override
  $TravelPlanCopyWith<$Res> get plan;
}

/// @nodoc
class __$$ClassicPlanImplCopyWithImpl<$Res>
    extends _$ClassicPlanCopyWithImpl<$Res, _$ClassicPlanImpl>
    implements _$$ClassicPlanImplCopyWith<$Res> {
  __$$ClassicPlanImplCopyWithImpl(
      _$ClassicPlanImpl _value, $Res Function(_$ClassicPlanImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? title = null,
    Object? description = null,
    Object? coverImage = null,
    Object? viewCount = null,
    Object? likeCount = null,
    Object? plan = null,
    Object? createdAt = freezed,
  }) {
    return _then(_$ClassicPlanImpl(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      title: null == title
          ? _value.title
          : title // ignore: cast_nullable_to_non_nullable
              as String,
      description: null == description
          ? _value.description
          : description // ignore: cast_nullable_to_non_nullable
              as String,
      coverImage: null == coverImage
          ? _value.coverImage
          : coverImage // ignore: cast_nullable_to_non_nullable
              as String,
      viewCount: null == viewCount
          ? _value.viewCount
          : viewCount // ignore: cast_nullable_to_non_nullable
              as int,
      likeCount: null == likeCount
          ? _value.likeCount
          : likeCount // ignore: cast_nullable_to_non_nullable
              as int,
      plan: null == plan
          ? _value.plan
          : plan // ignore: cast_nullable_to_non_nullable
              as TravelPlan,
      createdAt: freezed == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$ClassicPlanImpl implements _ClassicPlan {
  const _$ClassicPlanImpl(
      {required this.id,
      required this.title,
      required this.description,
      required this.coverImage,
      required this.viewCount,
      required this.likeCount,
      required this.plan,
      this.createdAt});

  factory _$ClassicPlanImpl.fromJson(Map<String, dynamic> json) =>
      _$$ClassicPlanImplFromJson(json);

  @override
  final String id;
  @override
  final String title;
  @override
  final String description;
  @override
  final String coverImage;
  @override
  final int viewCount;
  @override
  final int likeCount;
  @override
  final TravelPlan plan;
  @override
  final DateTime? createdAt;

  @override
  String toString() {
    return 'ClassicPlan(id: $id, title: $title, description: $description, coverImage: $coverImage, viewCount: $viewCount, likeCount: $likeCount, plan: $plan, createdAt: $createdAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ClassicPlanImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.description, description) ||
                other.description == description) &&
            (identical(other.coverImage, coverImage) ||
                other.coverImage == coverImage) &&
            (identical(other.viewCount, viewCount) ||
                other.viewCount == viewCount) &&
            (identical(other.likeCount, likeCount) ||
                other.likeCount == likeCount) &&
            (identical(other.plan, plan) || other.plan == plan) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(runtimeType, id, title, description,
      coverImage, viewCount, likeCount, plan, createdAt);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$ClassicPlanImplCopyWith<_$ClassicPlanImpl> get copyWith =>
      __$$ClassicPlanImplCopyWithImpl<_$ClassicPlanImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ClassicPlanImplToJson(
      this,
    );
  }
}

abstract class _ClassicPlan implements ClassicPlan {
  const factory _ClassicPlan(
      {required final String id,
      required final String title,
      required final String description,
      required final String coverImage,
      required final int viewCount,
      required final int likeCount,
      required final TravelPlan plan,
      final DateTime? createdAt}) = _$ClassicPlanImpl;

  factory _ClassicPlan.fromJson(Map<String, dynamic> json) =
      _$ClassicPlanImpl.fromJson;

  @override
  String get id;
  @override
  String get title;
  @override
  String get description;
  @override
  String get coverImage;
  @override
  int get viewCount;
  @override
  int get likeCount;
  @override
  TravelPlan get plan;
  @override
  DateTime? get createdAt;
  @override
  @JsonKey(ignore: true)
  _$$ClassicPlanImplCopyWith<_$ClassicPlanImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
