// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'map_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

/// @nodoc
mixin _$MapState {
  bool get isMapReady => throw _privateConstructorUsedError;
  bool get isDarkTheme => throw _privateConstructorUsedError;
  bool get isFollowingLocation => throw _privateConstructorUsedError;
  double? get currentLatitude => throw _privateConstructorUsedError;
  double? get currentLongitude => throw _privateConstructorUsedError;
  double get currentZoom => throw _privateConstructorUsedError;
  String get errorMessage => throw _privateConstructorUsedError;

  @JsonKey(ignore: true)
  $MapStateCopyWith<MapState> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $MapStateCopyWith<$Res> {
  factory $MapStateCopyWith(MapState value, $Res Function(MapState) then) =
      _$MapStateCopyWithImpl<$Res, MapState>;
  @useResult
  $Res call(
      {bool isMapReady,
      bool isDarkTheme,
      bool isFollowingLocation,
      double? currentLatitude,
      double? currentLongitude,
      double currentZoom,
      String errorMessage});
}

/// @nodoc
class _$MapStateCopyWithImpl<$Res, $Val extends MapState>
    implements $MapStateCopyWith<$Res> {
  _$MapStateCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? isMapReady = null,
    Object? isDarkTheme = null,
    Object? isFollowingLocation = null,
    Object? currentLatitude = freezed,
    Object? currentLongitude = freezed,
    Object? currentZoom = null,
    Object? errorMessage = null,
  }) {
    return _then(_value.copyWith(
      isMapReady: null == isMapReady
          ? _value.isMapReady
          : isMapReady // ignore: cast_nullable_to_non_nullable
              as bool,
      isDarkTheme: null == isDarkTheme
          ? _value.isDarkTheme
          : isDarkTheme // ignore: cast_nullable_to_non_nullable
              as bool,
      isFollowingLocation: null == isFollowingLocation
          ? _value.isFollowingLocation
          : isFollowingLocation // ignore: cast_nullable_to_non_nullable
              as bool,
      currentLatitude: freezed == currentLatitude
          ? _value.currentLatitude
          : currentLatitude // ignore: cast_nullable_to_non_nullable
              as double?,
      currentLongitude: freezed == currentLongitude
          ? _value.currentLongitude
          : currentLongitude // ignore: cast_nullable_to_non_nullable
              as double?,
      currentZoom: null == currentZoom
          ? _value.currentZoom
          : currentZoom // ignore: cast_nullable_to_non_nullable
              as double,
      errorMessage: null == errorMessage
          ? _value.errorMessage
          : errorMessage // ignore: cast_nullable_to_non_nullable
              as String,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$MapStateImplCopyWith<$Res>
    implements $MapStateCopyWith<$Res> {
  factory _$$MapStateImplCopyWith(
          _$MapStateImpl value, $Res Function(_$MapStateImpl) then) =
      __$$MapStateImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {bool isMapReady,
      bool isDarkTheme,
      bool isFollowingLocation,
      double? currentLatitude,
      double? currentLongitude,
      double currentZoom,
      String errorMessage});
}

/// @nodoc
class __$$MapStateImplCopyWithImpl<$Res>
    extends _$MapStateCopyWithImpl<$Res, _$MapStateImpl>
    implements _$$MapStateImplCopyWith<$Res> {
  __$$MapStateImplCopyWithImpl(
      _$MapStateImpl _value, $Res Function(_$MapStateImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? isMapReady = null,
    Object? isDarkTheme = null,
    Object? isFollowingLocation = null,
    Object? currentLatitude = freezed,
    Object? currentLongitude = freezed,
    Object? currentZoom = null,
    Object? errorMessage = null,
  }) {
    return _then(_$MapStateImpl(
      isMapReady: null == isMapReady
          ? _value.isMapReady
          : isMapReady // ignore: cast_nullable_to_non_nullable
              as bool,
      isDarkTheme: null == isDarkTheme
          ? _value.isDarkTheme
          : isDarkTheme // ignore: cast_nullable_to_non_nullable
              as bool,
      isFollowingLocation: null == isFollowingLocation
          ? _value.isFollowingLocation
          : isFollowingLocation // ignore: cast_nullable_to_non_nullable
              as bool,
      currentLatitude: freezed == currentLatitude
          ? _value.currentLatitude
          : currentLatitude // ignore: cast_nullable_to_non_nullable
              as double?,
      currentLongitude: freezed == currentLongitude
          ? _value.currentLongitude
          : currentLongitude // ignore: cast_nullable_to_non_nullable
              as double?,
      currentZoom: null == currentZoom
          ? _value.currentZoom
          : currentZoom // ignore: cast_nullable_to_non_nullable
              as double,
      errorMessage: null == errorMessage
          ? _value.errorMessage
          : errorMessage // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// @nodoc

class _$MapStateImpl implements _MapState {
  const _$MapStateImpl(
      {this.isMapReady = false,
      this.isDarkTheme = false,
      this.isFollowingLocation = false,
      this.currentLatitude = null,
      this.currentLongitude = null,
      this.currentZoom = 14.0,
      this.errorMessage = ''});

  @override
  @JsonKey()
  final bool isMapReady;
  @override
  @JsonKey()
  final bool isDarkTheme;
  @override
  @JsonKey()
  final bool isFollowingLocation;
  @override
  @JsonKey()
  final double? currentLatitude;
  @override
  @JsonKey()
  final double? currentLongitude;
  @override
  @JsonKey()
  final double currentZoom;
  @override
  @JsonKey()
  final String errorMessage;

  @override
  String toString() {
    return 'MapState(isMapReady: $isMapReady, isDarkTheme: $isDarkTheme, isFollowingLocation: $isFollowingLocation, currentLatitude: $currentLatitude, currentLongitude: $currentLongitude, currentZoom: $currentZoom, errorMessage: $errorMessage)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$MapStateImpl &&
            (identical(other.isMapReady, isMapReady) ||
                other.isMapReady == isMapReady) &&
            (identical(other.isDarkTheme, isDarkTheme) ||
                other.isDarkTheme == isDarkTheme) &&
            (identical(other.isFollowingLocation, isFollowingLocation) ||
                other.isFollowingLocation == isFollowingLocation) &&
            (identical(other.currentLatitude, currentLatitude) ||
                other.currentLatitude == currentLatitude) &&
            (identical(other.currentLongitude, currentLongitude) ||
                other.currentLongitude == currentLongitude) &&
            (identical(other.currentZoom, currentZoom) ||
                other.currentZoom == currentZoom) &&
            (identical(other.errorMessage, errorMessage) ||
                other.errorMessage == errorMessage));
  }

  @override
  int get hashCode => Object.hash(
      runtimeType,
      isMapReady,
      isDarkTheme,
      isFollowingLocation,
      currentLatitude,
      currentLongitude,
      currentZoom,
      errorMessage);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$MapStateImplCopyWith<_$MapStateImpl> get copyWith =>
      __$$MapStateImplCopyWithImpl<_$MapStateImpl>(this, _$identity);
}

abstract class _MapState implements MapState {
  const factory _MapState(
      {final bool isMapReady,
      final bool isDarkTheme,
      final bool isFollowingLocation,
      final double? currentLatitude,
      final double? currentLongitude,
      final double currentZoom,
      final String errorMessage}) = _$MapStateImpl;

  @override
  bool get isMapReady;
  @override
  bool get isDarkTheme;
  @override
  bool get isFollowingLocation;
  @override
  double? get currentLatitude;
  @override
  double? get currentLongitude;
  @override
  double get currentZoom;
  @override
  String get errorMessage;
  @override
  @JsonKey(ignore: true)
  _$$MapStateImplCopyWith<_$MapStateImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
