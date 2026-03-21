// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'map_marker.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

MapMarkerModel _$MapMarkerModelFromJson(Map<String, dynamic> json) {
  return _MapMarkerModel.fromJson(json);
}

/// @nodoc
mixin _$MapMarkerModel {
  String get id => throw _privateConstructorUsedError;
  double get latitude => throw _privateConstructorUsedError;
  double get longitude => throw _privateConstructorUsedError;
  String get title => throw _privateConstructorUsedError;
  String get description => throw _privateConstructorUsedError;
  String? get imageUrl => throw _privateConstructorUsedError;
  String? get iconAsset => throw _privateConstructorUsedError;
  bool get isSelected => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $MapMarkerModelCopyWith<MapMarkerModel> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $MapMarkerModelCopyWith<$Res> {
  factory $MapMarkerModelCopyWith(
          MapMarkerModel value, $Res Function(MapMarkerModel) then) =
      _$MapMarkerModelCopyWithImpl<$Res, MapMarkerModel>;
  @useResult
  $Res call(
      {String id,
      double latitude,
      double longitude,
      String title,
      String description,
      String? imageUrl,
      String? iconAsset,
      bool isSelected});
}

/// @nodoc
class _$MapMarkerModelCopyWithImpl<$Res, $Val extends MapMarkerModel>
    implements $MapMarkerModelCopyWith<$Res> {
  _$MapMarkerModelCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? latitude = null,
    Object? longitude = null,
    Object? title = null,
    Object? description = null,
    Object? imageUrl = freezed,
    Object? iconAsset = freezed,
    Object? isSelected = null,
  }) {
    return _then(_value.copyWith(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      latitude: null == latitude
          ? _value.latitude
          : latitude // ignore: cast_nullable_to_non_nullable
              as double,
      longitude: null == longitude
          ? _value.longitude
          : longitude // ignore: cast_nullable_to_non_nullable
              as double,
      title: null == title
          ? _value.title
          : title // ignore: cast_nullable_to_non_nullable
              as String,
      description: null == description
          ? _value.description
          : description // ignore: cast_nullable_to_non_nullable
              as String,
      imageUrl: freezed == imageUrl
          ? _value.imageUrl
          : imageUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      iconAsset: freezed == iconAsset
          ? _value.iconAsset
          : iconAsset // ignore: cast_nullable_to_non_nullable
              as String?,
      isSelected: null == isSelected
          ? _value.isSelected
          : isSelected // ignore: cast_nullable_to_non_nullable
              as bool,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$MapMarkerModelImplCopyWith<$Res>
    implements $MapMarkerModelCopyWith<$Res> {
  factory _$$MapMarkerModelImplCopyWith(_$MapMarkerModelImpl value,
          $Res Function(_$MapMarkerModelImpl) then) =
      __$$MapMarkerModelImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String id,
      double latitude,
      double longitude,
      String title,
      String description,
      String? imageUrl,
      String? iconAsset,
      bool isSelected});
}

/// @nodoc
class __$$MapMarkerModelImplCopyWithImpl<$Res>
    extends _$MapMarkerModelCopyWithImpl<$Res, _$MapMarkerModelImpl>
    implements _$$MapMarkerModelImplCopyWith<$Res> {
  __$$MapMarkerModelImplCopyWithImpl(
      _$MapMarkerModelImpl _value, $Res Function(_$MapMarkerModelImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? latitude = null,
    Object? longitude = null,
    Object? title = null,
    Object? description = null,
    Object? imageUrl = freezed,
    Object? iconAsset = freezed,
    Object? isSelected = null,
  }) {
    return _then(_$MapMarkerModelImpl(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      latitude: null == latitude
          ? _value.latitude
          : latitude // ignore: cast_nullable_to_non_nullable
              as double,
      longitude: null == longitude
          ? _value.longitude
          : longitude // ignore: cast_nullable_to_non_nullable
              as double,
      title: null == title
          ? _value.title
          : title // ignore: cast_nullable_to_non_nullable
              as String,
      description: null == description
          ? _value.description
          : description // ignore: cast_nullable_to_non_nullable
              as String,
      imageUrl: freezed == imageUrl
          ? _value.imageUrl
          : imageUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      iconAsset: freezed == iconAsset
          ? _value.iconAsset
          : iconAsset // ignore: cast_nullable_to_non_nullable
              as String?,
      isSelected: null == isSelected
          ? _value.isSelected
          : isSelected // ignore: cast_nullable_to_non_nullable
              as bool,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$MapMarkerModelImpl implements _MapMarkerModel {
  const _$MapMarkerModelImpl(
      {required this.id,
      required this.latitude,
      required this.longitude,
      required this.title,
      this.description = '',
      this.imageUrl,
      this.iconAsset,
      this.isSelected = false});

  factory _$MapMarkerModelImpl.fromJson(Map<String, dynamic> json) =>
      _$$MapMarkerModelImplFromJson(json);

  @override
  final String id;
  @override
  final double latitude;
  @override
  final double longitude;
  @override
  final String title;
  @override
  @JsonKey()
  final String description;
  @override
  final String? imageUrl;
  @override
  final String? iconAsset;
  @override
  @JsonKey()
  final bool isSelected;

  @override
  String toString() {
    return 'MapMarkerModel(id: $id, latitude: $latitude, longitude: $longitude, title: $title, description: $description, imageUrl: $imageUrl, iconAsset: $iconAsset, isSelected: $isSelected)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$MapMarkerModelImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.latitude, latitude) ||
                other.latitude == latitude) &&
            (identical(other.longitude, longitude) ||
                other.longitude == longitude) &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.description, description) ||
                other.description == description) &&
            (identical(other.imageUrl, imageUrl) ||
                other.imageUrl == imageUrl) &&
            (identical(other.iconAsset, iconAsset) ||
                other.iconAsset == iconAsset) &&
            (identical(other.isSelected, isSelected) ||
                other.isSelected == isSelected));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(runtimeType, id, latitude, longitude, title,
      description, imageUrl, iconAsset, isSelected);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$MapMarkerModelImplCopyWith<_$MapMarkerModelImpl> get copyWith =>
      __$$MapMarkerModelImplCopyWithImpl<_$MapMarkerModelImpl>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$MapMarkerModelImplToJson(
      this,
    );
  }
}

abstract class _MapMarkerModel implements MapMarkerModel {
  const factory _MapMarkerModel(
      {required final String id,
      required final double latitude,
      required final double longitude,
      required final String title,
      final String description,
      final String? imageUrl,
      final String? iconAsset,
      final bool isSelected}) = _$MapMarkerModelImpl;

  factory _MapMarkerModel.fromJson(Map<String, dynamic> json) =
      _$MapMarkerModelImpl.fromJson;

  @override
  String get id;
  @override
  double get latitude;
  @override
  double get longitude;
  @override
  String get title;
  @override
  String get description;
  @override
  String? get imageUrl;
  @override
  String? get iconAsset;
  @override
  bool get isSelected;
  @override
  @JsonKey(ignore: true)
  _$$MapMarkerModelImplCopyWith<_$MapMarkerModelImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
