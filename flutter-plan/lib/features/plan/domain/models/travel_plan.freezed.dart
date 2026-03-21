// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'travel_plan.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

TravelPlan _$TravelPlanFromJson(Map<String, dynamic> json) {
  return _TravelPlan.fromJson(json);
}

/// @nodoc
mixin _$TravelPlan {
  String get id => throw _privateConstructorUsedError;
  String get title => throw _privateConstructorUsedError;
  String get userId => throw _privateConstructorUsedError;
  List<TravelLocation> get locations => throw _privateConstructorUsedError;
  List<TravelRoute> get routes => throw _privateConstructorUsedError;
  List<DailyItinerary> get dailyItineraries =>
      throw _privateConstructorUsedError;
  String get travelMode =>
      throw _privateConstructorUsedError; // relaxed, moderate, intensive
  String? get coverImage => throw _privateConstructorUsedError;
  DateTime? get createdAt => throw _privateConstructorUsedError;
  DateTime? get updatedAt => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $TravelPlanCopyWith<TravelPlan> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $TravelPlanCopyWith<$Res> {
  factory $TravelPlanCopyWith(
          TravelPlan value, $Res Function(TravelPlan) then) =
      _$TravelPlanCopyWithImpl<$Res, TravelPlan>;
  @useResult
  $Res call(
      {String id,
      String title,
      String userId,
      List<TravelLocation> locations,
      List<TravelRoute> routes,
      List<DailyItinerary> dailyItineraries,
      String travelMode,
      String? coverImage,
      DateTime? createdAt,
      DateTime? updatedAt});
}

/// @nodoc
class _$TravelPlanCopyWithImpl<$Res, $Val extends TravelPlan>
    implements $TravelPlanCopyWith<$Res> {
  _$TravelPlanCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? title = null,
    Object? userId = null,
    Object? locations = null,
    Object? routes = null,
    Object? dailyItineraries = null,
    Object? travelMode = null,
    Object? coverImage = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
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
      userId: null == userId
          ? _value.userId
          : userId // ignore: cast_nullable_to_non_nullable
              as String,
      locations: null == locations
          ? _value.locations
          : locations // ignore: cast_nullable_to_non_nullable
              as List<TravelLocation>,
      routes: null == routes
          ? _value.routes
          : routes // ignore: cast_nullable_to_non_nullable
              as List<TravelRoute>,
      dailyItineraries: null == dailyItineraries
          ? _value.dailyItineraries
          : dailyItineraries // ignore: cast_nullable_to_non_nullable
              as List<DailyItinerary>,
      travelMode: null == travelMode
          ? _value.travelMode
          : travelMode // ignore: cast_nullable_to_non_nullable
              as String,
      coverImage: freezed == coverImage
          ? _value.coverImage
          : coverImage // ignore: cast_nullable_to_non_nullable
              as String?,
      createdAt: freezed == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      updatedAt: freezed == updatedAt
          ? _value.updatedAt
          : updatedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$TravelPlanImplCopyWith<$Res>
    implements $TravelPlanCopyWith<$Res> {
  factory _$$TravelPlanImplCopyWith(
          _$TravelPlanImpl value, $Res Function(_$TravelPlanImpl) then) =
      __$$TravelPlanImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String id,
      String title,
      String userId,
      List<TravelLocation> locations,
      List<TravelRoute> routes,
      List<DailyItinerary> dailyItineraries,
      String travelMode,
      String? coverImage,
      DateTime? createdAt,
      DateTime? updatedAt});
}

/// @nodoc
class __$$TravelPlanImplCopyWithImpl<$Res>
    extends _$TravelPlanCopyWithImpl<$Res, _$TravelPlanImpl>
    implements _$$TravelPlanImplCopyWith<$Res> {
  __$$TravelPlanImplCopyWithImpl(
      _$TravelPlanImpl _value, $Res Function(_$TravelPlanImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? title = null,
    Object? userId = null,
    Object? locations = null,
    Object? routes = null,
    Object? dailyItineraries = null,
    Object? travelMode = null,
    Object? coverImage = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(_$TravelPlanImpl(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      title: null == title
          ? _value.title
          : title // ignore: cast_nullable_to_non_nullable
              as String,
      userId: null == userId
          ? _value.userId
          : userId // ignore: cast_nullable_to_non_nullable
              as String,
      locations: null == locations
          ? _value._locations
          : locations // ignore: cast_nullable_to_non_nullable
              as List<TravelLocation>,
      routes: null == routes
          ? _value._routes
          : routes // ignore: cast_nullable_to_non_nullable
              as List<TravelRoute>,
      dailyItineraries: null == dailyItineraries
          ? _value._dailyItineraries
          : dailyItineraries // ignore: cast_nullable_to_non_nullable
              as List<DailyItinerary>,
      travelMode: null == travelMode
          ? _value.travelMode
          : travelMode // ignore: cast_nullable_to_non_nullable
              as String,
      coverImage: freezed == coverImage
          ? _value.coverImage
          : coverImage // ignore: cast_nullable_to_non_nullable
              as String?,
      createdAt: freezed == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      updatedAt: freezed == updatedAt
          ? _value.updatedAt
          : updatedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$TravelPlanImpl implements _TravelPlan {
  const _$TravelPlanImpl(
      {required this.id,
      required this.title,
      required this.userId,
      required final List<TravelLocation> locations,
      required final List<TravelRoute> routes,
      required final List<DailyItinerary> dailyItineraries,
      this.travelMode = 'moderate',
      this.coverImage,
      this.createdAt,
      this.updatedAt})
      : _locations = locations,
        _routes = routes,
        _dailyItineraries = dailyItineraries;

  factory _$TravelPlanImpl.fromJson(Map<String, dynamic> json) =>
      _$$TravelPlanImplFromJson(json);

  @override
  final String id;
  @override
  final String title;
  @override
  final String userId;
  final List<TravelLocation> _locations;
  @override
  List<TravelLocation> get locations {
    if (_locations is EqualUnmodifiableListView) return _locations;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_locations);
  }

  final List<TravelRoute> _routes;
  @override
  List<TravelRoute> get routes {
    if (_routes is EqualUnmodifiableListView) return _routes;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_routes);
  }

  final List<DailyItinerary> _dailyItineraries;
  @override
  List<DailyItinerary> get dailyItineraries {
    if (_dailyItineraries is EqualUnmodifiableListView)
      return _dailyItineraries;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_dailyItineraries);
  }

  @override
  @JsonKey()
  final String travelMode;
// relaxed, moderate, intensive
  @override
  final String? coverImage;
  @override
  final DateTime? createdAt;
  @override
  final DateTime? updatedAt;

  @override
  String toString() {
    return 'TravelPlan(id: $id, title: $title, userId: $userId, locations: $locations, routes: $routes, dailyItineraries: $dailyItineraries, travelMode: $travelMode, coverImage: $coverImage, createdAt: $createdAt, updatedAt: $updatedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$TravelPlanImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.userId, userId) || other.userId == userId) &&
            const DeepCollectionEquality()
                .equals(other._locations, _locations) &&
            const DeepCollectionEquality().equals(other._routes, _routes) &&
            const DeepCollectionEquality()
                .equals(other._dailyItineraries, _dailyItineraries) &&
            (identical(other.travelMode, travelMode) ||
                other.travelMode == travelMode) &&
            (identical(other.coverImage, coverImage) ||
                other.coverImage == coverImage) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      id,
      title,
      userId,
      const DeepCollectionEquality().hash(_locations),
      const DeepCollectionEquality().hash(_routes),
      const DeepCollectionEquality().hash(_dailyItineraries),
      travelMode,
      coverImage,
      createdAt,
      updatedAt);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$TravelPlanImplCopyWith<_$TravelPlanImpl> get copyWith =>
      __$$TravelPlanImplCopyWithImpl<_$TravelPlanImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$TravelPlanImplToJson(
      this,
    );
  }
}

abstract class _TravelPlan implements TravelPlan {
  const factory _TravelPlan(
      {required final String id,
      required final String title,
      required final String userId,
      required final List<TravelLocation> locations,
      required final List<TravelRoute> routes,
      required final List<DailyItinerary> dailyItineraries,
      final String travelMode,
      final String? coverImage,
      final DateTime? createdAt,
      final DateTime? updatedAt}) = _$TravelPlanImpl;

  factory _TravelPlan.fromJson(Map<String, dynamic> json) =
      _$TravelPlanImpl.fromJson;

  @override
  String get id;
  @override
  String get title;
  @override
  String get userId;
  @override
  List<TravelLocation> get locations;
  @override
  List<TravelRoute> get routes;
  @override
  List<DailyItinerary> get dailyItineraries;
  @override
  String get travelMode;
  @override // relaxed, moderate, intensive
  String? get coverImage;
  @override
  DateTime? get createdAt;
  @override
  DateTime? get updatedAt;
  @override
  @JsonKey(ignore: true)
  _$$TravelPlanImplCopyWith<_$TravelPlanImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

TravelLocation _$TravelLocationFromJson(Map<String, dynamic> json) {
  return _TravelLocation.fromJson(json);
}

/// @nodoc
mixin _$TravelLocation {
  String get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  double get latitude => throw _privateConstructorUsedError;
  double get longitude => throw _privateConstructorUsedError;
  bool get isDeleted => throw _privateConstructorUsedError;
  int? get order => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $TravelLocationCopyWith<TravelLocation> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $TravelLocationCopyWith<$Res> {
  factory $TravelLocationCopyWith(
          TravelLocation value, $Res Function(TravelLocation) then) =
      _$TravelLocationCopyWithImpl<$Res, TravelLocation>;
  @useResult
  $Res call(
      {String id,
      String name,
      double latitude,
      double longitude,
      bool isDeleted,
      int? order});
}

/// @nodoc
class _$TravelLocationCopyWithImpl<$Res, $Val extends TravelLocation>
    implements $TravelLocationCopyWith<$Res> {
  _$TravelLocationCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? latitude = null,
    Object? longitude = null,
    Object? isDeleted = null,
    Object? order = freezed,
  }) {
    return _then(_value.copyWith(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      name: null == name
          ? _value.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      latitude: null == latitude
          ? _value.latitude
          : latitude // ignore: cast_nullable_to_non_nullable
              as double,
      longitude: null == longitude
          ? _value.longitude
          : longitude // ignore: cast_nullable_to_non_nullable
              as double,
      isDeleted: null == isDeleted
          ? _value.isDeleted
          : isDeleted // ignore: cast_nullable_to_non_nullable
              as bool,
      order: freezed == order
          ? _value.order
          : order // ignore: cast_nullable_to_non_nullable
              as int?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$TravelLocationImplCopyWith<$Res>
    implements $TravelLocationCopyWith<$Res> {
  factory _$$TravelLocationImplCopyWith(_$TravelLocationImpl value,
          $Res Function(_$TravelLocationImpl) then) =
      __$$TravelLocationImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String id,
      String name,
      double latitude,
      double longitude,
      bool isDeleted,
      int? order});
}

/// @nodoc
class __$$TravelLocationImplCopyWithImpl<$Res>
    extends _$TravelLocationCopyWithImpl<$Res, _$TravelLocationImpl>
    implements _$$TravelLocationImplCopyWith<$Res> {
  __$$TravelLocationImplCopyWithImpl(
      _$TravelLocationImpl _value, $Res Function(_$TravelLocationImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? latitude = null,
    Object? longitude = null,
    Object? isDeleted = null,
    Object? order = freezed,
  }) {
    return _then(_$TravelLocationImpl(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      name: null == name
          ? _value.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      latitude: null == latitude
          ? _value.latitude
          : latitude // ignore: cast_nullable_to_non_nullable
              as double,
      longitude: null == longitude
          ? _value.longitude
          : longitude // ignore: cast_nullable_to_non_nullable
              as double,
      isDeleted: null == isDeleted
          ? _value.isDeleted
          : isDeleted // ignore: cast_nullable_to_non_nullable
              as bool,
      order: freezed == order
          ? _value.order
          : order // ignore: cast_nullable_to_non_nullable
              as int?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$TravelLocationImpl implements _TravelLocation {
  const _$TravelLocationImpl(
      {required this.id,
      required this.name,
      required this.latitude,
      required this.longitude,
      this.isDeleted = false,
      this.order});

  factory _$TravelLocationImpl.fromJson(Map<String, dynamic> json) =>
      _$$TravelLocationImplFromJson(json);

  @override
  final String id;
  @override
  final String name;
  @override
  final double latitude;
  @override
  final double longitude;
  @override
  @JsonKey()
  final bool isDeleted;
  @override
  final int? order;

  @override
  String toString() {
    return 'TravelLocation(id: $id, name: $name, latitude: $latitude, longitude: $longitude, isDeleted: $isDeleted, order: $order)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$TravelLocationImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.latitude, latitude) ||
                other.latitude == latitude) &&
            (identical(other.longitude, longitude) ||
                other.longitude == longitude) &&
            (identical(other.isDeleted, isDeleted) ||
                other.isDeleted == isDeleted) &&
            (identical(other.order, order) || other.order == order));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode =>
      Object.hash(runtimeType, id, name, latitude, longitude, isDeleted, order);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$TravelLocationImplCopyWith<_$TravelLocationImpl> get copyWith =>
      __$$TravelLocationImplCopyWithImpl<_$TravelLocationImpl>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$TravelLocationImplToJson(
      this,
    );
  }
}

abstract class _TravelLocation implements TravelLocation {
  const factory _TravelLocation(
      {required final String id,
      required final String name,
      required final double latitude,
      required final double longitude,
      final bool isDeleted,
      final int? order}) = _$TravelLocationImpl;

  factory _TravelLocation.fromJson(Map<String, dynamic> json) =
      _$TravelLocationImpl.fromJson;

  @override
  String get id;
  @override
  String get name;
  @override
  double get latitude;
  @override
  double get longitude;
  @override
  bool get isDeleted;
  @override
  int? get order;
  @override
  @JsonKey(ignore: true)
  _$$TravelLocationImplCopyWith<_$TravelLocationImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

TravelRoute _$TravelRouteFromJson(Map<String, dynamic> json) {
  return _TravelRoute.fromJson(json);
}

/// @nodoc
mixin _$TravelRoute {
  String get id => throw _privateConstructorUsedError;
  String get fromLocationId => throw _privateConstructorUsedError;
  String get toLocationId => throw _privateConstructorUsedError;
  double get distance => throw _privateConstructorUsedError; // 距离（公里）
  int get duration => throw _privateConstructorUsedError; // 时长（分钟）
  List<RoutePoint> get points => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $TravelRouteCopyWith<TravelRoute> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $TravelRouteCopyWith<$Res> {
  factory $TravelRouteCopyWith(
          TravelRoute value, $Res Function(TravelRoute) then) =
      _$TravelRouteCopyWithImpl<$Res, TravelRoute>;
  @useResult
  $Res call(
      {String id,
      String fromLocationId,
      String toLocationId,
      double distance,
      int duration,
      List<RoutePoint> points});
}

/// @nodoc
class _$TravelRouteCopyWithImpl<$Res, $Val extends TravelRoute>
    implements $TravelRouteCopyWith<$Res> {
  _$TravelRouteCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? fromLocationId = null,
    Object? toLocationId = null,
    Object? distance = null,
    Object? duration = null,
    Object? points = null,
  }) {
    return _then(_value.copyWith(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      fromLocationId: null == fromLocationId
          ? _value.fromLocationId
          : fromLocationId // ignore: cast_nullable_to_non_nullable
              as String,
      toLocationId: null == toLocationId
          ? _value.toLocationId
          : toLocationId // ignore: cast_nullable_to_non_nullable
              as String,
      distance: null == distance
          ? _value.distance
          : distance // ignore: cast_nullable_to_non_nullable
              as double,
      duration: null == duration
          ? _value.duration
          : duration // ignore: cast_nullable_to_non_nullable
              as int,
      points: null == points
          ? _value.points
          : points // ignore: cast_nullable_to_non_nullable
              as List<RoutePoint>,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$TravelRouteImplCopyWith<$Res>
    implements $TravelRouteCopyWith<$Res> {
  factory _$$TravelRouteImplCopyWith(
          _$TravelRouteImpl value, $Res Function(_$TravelRouteImpl) then) =
      __$$TravelRouteImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {String id,
      String fromLocationId,
      String toLocationId,
      double distance,
      int duration,
      List<RoutePoint> points});
}

/// @nodoc
class __$$TravelRouteImplCopyWithImpl<$Res>
    extends _$TravelRouteCopyWithImpl<$Res, _$TravelRouteImpl>
    implements _$$TravelRouteImplCopyWith<$Res> {
  __$$TravelRouteImplCopyWithImpl(
      _$TravelRouteImpl _value, $Res Function(_$TravelRouteImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? fromLocationId = null,
    Object? toLocationId = null,
    Object? distance = null,
    Object? duration = null,
    Object? points = null,
  }) {
    return _then(_$TravelRouteImpl(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      fromLocationId: null == fromLocationId
          ? _value.fromLocationId
          : fromLocationId // ignore: cast_nullable_to_non_nullable
              as String,
      toLocationId: null == toLocationId
          ? _value.toLocationId
          : toLocationId // ignore: cast_nullable_to_non_nullable
              as String,
      distance: null == distance
          ? _value.distance
          : distance // ignore: cast_nullable_to_non_nullable
              as double,
      duration: null == duration
          ? _value.duration
          : duration // ignore: cast_nullable_to_non_nullable
              as int,
      points: null == points
          ? _value._points
          : points // ignore: cast_nullable_to_non_nullable
              as List<RoutePoint>,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$TravelRouteImpl implements _TravelRoute {
  const _$TravelRouteImpl(
      {required this.id,
      required this.fromLocationId,
      required this.toLocationId,
      required this.distance,
      required this.duration,
      required final List<RoutePoint> points})
      : _points = points;

  factory _$TravelRouteImpl.fromJson(Map<String, dynamic> json) =>
      _$$TravelRouteImplFromJson(json);

  @override
  final String id;
  @override
  final String fromLocationId;
  @override
  final String toLocationId;
  @override
  final double distance;
// 距离（公里）
  @override
  final int duration;
// 时长（分钟）
  final List<RoutePoint> _points;
// 时长（分钟）
  @override
  List<RoutePoint> get points {
    if (_points is EqualUnmodifiableListView) return _points;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_points);
  }

  @override
  String toString() {
    return 'TravelRoute(id: $id, fromLocationId: $fromLocationId, toLocationId: $toLocationId, distance: $distance, duration: $duration, points: $points)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$TravelRouteImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.fromLocationId, fromLocationId) ||
                other.fromLocationId == fromLocationId) &&
            (identical(other.toLocationId, toLocationId) ||
                other.toLocationId == toLocationId) &&
            (identical(other.distance, distance) ||
                other.distance == distance) &&
            (identical(other.duration, duration) ||
                other.duration == duration) &&
            const DeepCollectionEquality().equals(other._points, _points));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(runtimeType, id, fromLocationId, toLocationId,
      distance, duration, const DeepCollectionEquality().hash(_points));

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$TravelRouteImplCopyWith<_$TravelRouteImpl> get copyWith =>
      __$$TravelRouteImplCopyWithImpl<_$TravelRouteImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$TravelRouteImplToJson(
      this,
    );
  }
}

abstract class _TravelRoute implements TravelRoute {
  const factory _TravelRoute(
      {required final String id,
      required final String fromLocationId,
      required final String toLocationId,
      required final double distance,
      required final int duration,
      required final List<RoutePoint> points}) = _$TravelRouteImpl;

  factory _TravelRoute.fromJson(Map<String, dynamic> json) =
      _$TravelRouteImpl.fromJson;

  @override
  String get id;
  @override
  String get fromLocationId;
  @override
  String get toLocationId;
  @override
  double get distance;
  @override // 距离（公里）
  int get duration;
  @override // 时长（分钟）
  List<RoutePoint> get points;
  @override
  @JsonKey(ignore: true)
  _$$TravelRouteImplCopyWith<_$TravelRouteImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

RoutePoint _$RoutePointFromJson(Map<String, dynamic> json) {
  return _RoutePoint.fromJson(json);
}

/// @nodoc
mixin _$RoutePoint {
  double get latitude => throw _privateConstructorUsedError;
  double get longitude => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $RoutePointCopyWith<RoutePoint> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $RoutePointCopyWith<$Res> {
  factory $RoutePointCopyWith(
          RoutePoint value, $Res Function(RoutePoint) then) =
      _$RoutePointCopyWithImpl<$Res, RoutePoint>;
  @useResult
  $Res call({double latitude, double longitude});
}

/// @nodoc
class _$RoutePointCopyWithImpl<$Res, $Val extends RoutePoint>
    implements $RoutePointCopyWith<$Res> {
  _$RoutePointCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? latitude = null,
    Object? longitude = null,
  }) {
    return _then(_value.copyWith(
      latitude: null == latitude
          ? _value.latitude
          : latitude // ignore: cast_nullable_to_non_nullable
              as double,
      longitude: null == longitude
          ? _value.longitude
          : longitude // ignore: cast_nullable_to_non_nullable
              as double,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$RoutePointImplCopyWith<$Res>
    implements $RoutePointCopyWith<$Res> {
  factory _$$RoutePointImplCopyWith(
          _$RoutePointImpl value, $Res Function(_$RoutePointImpl) then) =
      __$$RoutePointImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({double latitude, double longitude});
}

/// @nodoc
class __$$RoutePointImplCopyWithImpl<$Res>
    extends _$RoutePointCopyWithImpl<$Res, _$RoutePointImpl>
    implements _$$RoutePointImplCopyWith<$Res> {
  __$$RoutePointImplCopyWithImpl(
      _$RoutePointImpl _value, $Res Function(_$RoutePointImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? latitude = null,
    Object? longitude = null,
  }) {
    return _then(_$RoutePointImpl(
      latitude: null == latitude
          ? _value.latitude
          : latitude // ignore: cast_nullable_to_non_nullable
              as double,
      longitude: null == longitude
          ? _value.longitude
          : longitude // ignore: cast_nullable_to_non_nullable
              as double,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$RoutePointImpl implements _RoutePoint {
  const _$RoutePointImpl({required this.latitude, required this.longitude});

  factory _$RoutePointImpl.fromJson(Map<String, dynamic> json) =>
      _$$RoutePointImplFromJson(json);

  @override
  final double latitude;
  @override
  final double longitude;

  @override
  String toString() {
    return 'RoutePoint(latitude: $latitude, longitude: $longitude)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$RoutePointImpl &&
            (identical(other.latitude, latitude) ||
                other.latitude == latitude) &&
            (identical(other.longitude, longitude) ||
                other.longitude == longitude));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(runtimeType, latitude, longitude);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$RoutePointImplCopyWith<_$RoutePointImpl> get copyWith =>
      __$$RoutePointImplCopyWithImpl<_$RoutePointImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$RoutePointImplToJson(
      this,
    );
  }
}

abstract class _RoutePoint implements RoutePoint {
  const factory _RoutePoint(
      {required final double latitude,
      required final double longitude}) = _$RoutePointImpl;

  factory _RoutePoint.fromJson(Map<String, dynamic> json) =
      _$RoutePointImpl.fromJson;

  @override
  double get latitude;
  @override
  double get longitude;
  @override
  @JsonKey(ignore: true)
  _$$RoutePointImplCopyWith<_$RoutePointImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

DailyItinerary _$DailyItineraryFromJson(Map<String, dynamic> json) {
  return _DailyItinerary.fromJson(json);
}

/// @nodoc
mixin _$DailyItinerary {
  int get day => throw _privateConstructorUsedError;
  List<String> get locationIds => throw _privateConstructorUsedError;
  List<String> get routeIds => throw _privateConstructorUsedError;
  int get totalDuration => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $DailyItineraryCopyWith<DailyItinerary> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $DailyItineraryCopyWith<$Res> {
  factory $DailyItineraryCopyWith(
          DailyItinerary value, $Res Function(DailyItinerary) then) =
      _$DailyItineraryCopyWithImpl<$Res, DailyItinerary>;
  @useResult
  $Res call(
      {int day,
      List<String> locationIds,
      List<String> routeIds,
      int totalDuration});
}

/// @nodoc
class _$DailyItineraryCopyWithImpl<$Res, $Val extends DailyItinerary>
    implements $DailyItineraryCopyWith<$Res> {
  _$DailyItineraryCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? day = null,
    Object? locationIds = null,
    Object? routeIds = null,
    Object? totalDuration = null,
  }) {
    return _then(_value.copyWith(
      day: null == day
          ? _value.day
          : day // ignore: cast_nullable_to_non_nullable
              as int,
      locationIds: null == locationIds
          ? _value.locationIds
          : locationIds // ignore: cast_nullable_to_non_nullable
              as List<String>,
      routeIds: null == routeIds
          ? _value.routeIds
          : routeIds // ignore: cast_nullable_to_non_nullable
              as List<String>,
      totalDuration: null == totalDuration
          ? _value.totalDuration
          : totalDuration // ignore: cast_nullable_to_non_nullable
              as int,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$DailyItineraryImplCopyWith<$Res>
    implements $DailyItineraryCopyWith<$Res> {
  factory _$$DailyItineraryImplCopyWith(_$DailyItineraryImpl value,
          $Res Function(_$DailyItineraryImpl) then) =
      __$$DailyItineraryImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {int day,
      List<String> locationIds,
      List<String> routeIds,
      int totalDuration});
}

/// @nodoc
class __$$DailyItineraryImplCopyWithImpl<$Res>
    extends _$DailyItineraryCopyWithImpl<$Res, _$DailyItineraryImpl>
    implements _$$DailyItineraryImplCopyWith<$Res> {
  __$$DailyItineraryImplCopyWithImpl(
      _$DailyItineraryImpl _value, $Res Function(_$DailyItineraryImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? day = null,
    Object? locationIds = null,
    Object? routeIds = null,
    Object? totalDuration = null,
  }) {
    return _then(_$DailyItineraryImpl(
      day: null == day
          ? _value.day
          : day // ignore: cast_nullable_to_non_nullable
              as int,
      locationIds: null == locationIds
          ? _value._locationIds
          : locationIds // ignore: cast_nullable_to_non_nullable
              as List<String>,
      routeIds: null == routeIds
          ? _value._routeIds
          : routeIds // ignore: cast_nullable_to_non_nullable
              as List<String>,
      totalDuration: null == totalDuration
          ? _value.totalDuration
          : totalDuration // ignore: cast_nullable_to_non_nullable
              as int,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$DailyItineraryImpl implements _DailyItinerary {
  const _$DailyItineraryImpl(
      {required this.day,
      required final List<String> locationIds,
      required final List<String> routeIds,
      required this.totalDuration})
      : _locationIds = locationIds,
        _routeIds = routeIds;

  factory _$DailyItineraryImpl.fromJson(Map<String, dynamic> json) =>
      _$$DailyItineraryImplFromJson(json);

  @override
  final int day;
  final List<String> _locationIds;
  @override
  List<String> get locationIds {
    if (_locationIds is EqualUnmodifiableListView) return _locationIds;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_locationIds);
  }

  final List<String> _routeIds;
  @override
  List<String> get routeIds {
    if (_routeIds is EqualUnmodifiableListView) return _routeIds;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_routeIds);
  }

  @override
  final int totalDuration;

  @override
  String toString() {
    return 'DailyItinerary(day: $day, locationIds: $locationIds, routeIds: $routeIds, totalDuration: $totalDuration)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$DailyItineraryImpl &&
            (identical(other.day, day) || other.day == day) &&
            const DeepCollectionEquality()
                .equals(other._locationIds, _locationIds) &&
            const DeepCollectionEquality().equals(other._routeIds, _routeIds) &&
            (identical(other.totalDuration, totalDuration) ||
                other.totalDuration == totalDuration));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(
      runtimeType,
      day,
      const DeepCollectionEquality().hash(_locationIds),
      const DeepCollectionEquality().hash(_routeIds),
      totalDuration);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$DailyItineraryImplCopyWith<_$DailyItineraryImpl> get copyWith =>
      __$$DailyItineraryImplCopyWithImpl<_$DailyItineraryImpl>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$DailyItineraryImplToJson(
      this,
    );
  }
}

abstract class _DailyItinerary implements DailyItinerary {
  const factory _DailyItinerary(
      {required final int day,
      required final List<String> locationIds,
      required final List<String> routeIds,
      required final int totalDuration}) = _$DailyItineraryImpl;

  factory _DailyItinerary.fromJson(Map<String, dynamic> json) =
      _$DailyItineraryImpl.fromJson;

  @override
  int get day;
  @override
  List<String> get locationIds;
  @override
  List<String> get routeIds;
  @override
  int get totalDuration;
  @override
  @JsonKey(ignore: true)
  _$$DailyItineraryImplCopyWith<_$DailyItineraryImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
