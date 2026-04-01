// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_plan.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetUserPlanCollection on Isar {
  IsarCollection<UserPlan> get userPlans => this.collection();
}

const UserPlanSchema = CollectionSchema(
  name: r'UserPlan',
  id: 542219916561372257,
  properties: {
    r'coverImagePath': PropertySchema(
      id: 0,
      name: r'coverImagePath',
      type: IsarType.string,
    ),
    r'createdAt': PropertySchema(
      id: 1,
      name: r'createdAt',
      type: IsarType.dateTime,
    ),
    r'dailyItinerariesJson': PropertySchema(
      id: 2,
      name: r'dailyItinerariesJson',
      type: IsarType.string,
    ),
    r'endDate': PropertySchema(
      id: 3,
      name: r'endDate',
      type: IsarType.dateTime,
    ),
    r'isSynced': PropertySchema(
      id: 4,
      name: r'isSynced',
      type: IsarType.bool,
    ),
    r'locationsJson': PropertySchema(
      id: 5,
      name: r'locationsJson',
      type: IsarType.string,
    ),
    r'pbRecordId': PropertySchema(
      id: 6,
      name: r'pbRecordId',
      type: IsarType.string,
    ),
    r'placeSignatureMd5': PropertySchema(
      id: 7,
      name: r'placeSignatureMd5',
      type: IsarType.string,
    ),
    r'queryKeyword': PropertySchema(
      id: 8,
      name: r'queryKeyword',
      type: IsarType.string,
    ),
    r'routesJson': PropertySchema(
      id: 9,
      name: r'routesJson',
      type: IsarType.string,
    ),
    r'shareToken': PropertySchema(
      id: 10,
      name: r'shareToken',
      type: IsarType.string,
    ),
    r'sharedWithJson': PropertySchema(
      id: 11,
      name: r'sharedWithJson',
      type: IsarType.string,
    ),
    r'startDate': PropertySchema(
      id: 12,
      name: r'startDate',
      type: IsarType.dateTime,
    ),
    r'tags': PropertySchema(
      id: 13,
      name: r'tags',
      type: IsarType.string,
    ),
    r'title': PropertySchema(
      id: 14,
      name: r'title',
      type: IsarType.string,
    ),
    r'travelMode': PropertySchema(
      id: 15,
      name: r'travelMode',
      type: IsarType.string,
    ),
    r'updatedAt': PropertySchema(
      id: 16,
      name: r'updatedAt',
      type: IsarType.dateTime,
    ),
    r'userId': PropertySchema(
      id: 17,
      name: r'userId',
      type: IsarType.string,
    ),
    r'visibility': PropertySchema(
      id: 18,
      name: r'visibility',
      type: IsarType.string,
    )
  },
  estimateSize: _userPlanEstimateSize,
  serialize: _userPlanSerialize,
  deserialize: _userPlanDeserialize,
  deserializeProp: _userPlanDeserializeProp,
  idName: r'id',
  indexes: {
    r'pbRecordId': IndexSchema(
      id: 2708545471192877394,
      name: r'pbRecordId',
      unique: true,
      replace: true,
      properties: [
        IndexPropertySchema(
          name: r'pbRecordId',
          type: IndexType.hash,
          caseSensitive: true,
        )
      ],
    ),
    r'queryKeyword': IndexSchema(
      id: -3715166840082669306,
      name: r'queryKeyword',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'queryKeyword',
          type: IndexType.hash,
          caseSensitive: true,
        )
      ],
    ),
    r'placeSignatureMd5': IndexSchema(
      id: 2285968886128451452,
      name: r'placeSignatureMd5',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'placeSignatureMd5',
          type: IndexType.hash,
          caseSensitive: true,
        )
      ],
    ),
    r'travelMode': IndexSchema(
      id: -6645117465910099706,
      name: r'travelMode',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'travelMode',
          type: IndexType.hash,
          caseSensitive: true,
        )
      ],
    ),
    r'visibility': IndexSchema(
      id: 3694774238852621761,
      name: r'visibility',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'visibility',
          type: IndexType.hash,
          caseSensitive: true,
        )
      ],
    )
  },
  links: {},
  embeddedSchemas: {},
  getId: _userPlanGetId,
  getLinks: _userPlanGetLinks,
  attach: _userPlanAttach,
  version: '3.1.0+1',
);

int _userPlanEstimateSize(
  UserPlan object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  {
    final value = object.coverImagePath;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.dailyItinerariesJson.length * 3;
  bytesCount += 3 + object.locationsJson.length * 3;
  {
    final value = object.pbRecordId;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.placeSignatureMd5.length * 3;
  bytesCount += 3 + object.queryKeyword.length * 3;
  bytesCount += 3 + object.routesJson.length * 3;
  {
    final value = object.shareToken;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.sharedWithJson.length * 3;
  {
    final value = object.tags;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.title.length * 3;
  bytesCount += 3 + object.travelMode.length * 3;
  bytesCount += 3 + object.userId.length * 3;
  bytesCount += 3 + object.visibility.length * 3;
  return bytesCount;
}

void _userPlanSerialize(
  UserPlan object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeString(offsets[0], object.coverImagePath);
  writer.writeDateTime(offsets[1], object.createdAt);
  writer.writeString(offsets[2], object.dailyItinerariesJson);
  writer.writeDateTime(offsets[3], object.endDate);
  writer.writeBool(offsets[4], object.isSynced);
  writer.writeString(offsets[5], object.locationsJson);
  writer.writeString(offsets[6], object.pbRecordId);
  writer.writeString(offsets[7], object.placeSignatureMd5);
  writer.writeString(offsets[8], object.queryKeyword);
  writer.writeString(offsets[9], object.routesJson);
  writer.writeString(offsets[10], object.shareToken);
  writer.writeString(offsets[11], object.sharedWithJson);
  writer.writeDateTime(offsets[12], object.startDate);
  writer.writeString(offsets[13], object.tags);
  writer.writeString(offsets[14], object.title);
  writer.writeString(offsets[15], object.travelMode);
  writer.writeDateTime(offsets[16], object.updatedAt);
  writer.writeString(offsets[17], object.userId);
  writer.writeString(offsets[18], object.visibility);
}

UserPlan _userPlanDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = UserPlan();
  object.coverImagePath = reader.readStringOrNull(offsets[0]);
  object.createdAt = reader.readDateTimeOrNull(offsets[1]);
  object.dailyItinerariesJson = reader.readString(offsets[2]);
  object.endDate = reader.readDateTimeOrNull(offsets[3]);
  object.id = id;
  object.isSynced = reader.readBool(offsets[4]);
  object.locationsJson = reader.readString(offsets[5]);
  object.pbRecordId = reader.readStringOrNull(offsets[6]);
  object.placeSignatureMd5 = reader.readString(offsets[7]);
  object.queryKeyword = reader.readString(offsets[8]);
  object.routesJson = reader.readString(offsets[9]);
  object.shareToken = reader.readStringOrNull(offsets[10]);
  object.sharedWithJson = reader.readString(offsets[11]);
  object.startDate = reader.readDateTimeOrNull(offsets[12]);
  object.tags = reader.readStringOrNull(offsets[13]);
  object.title = reader.readString(offsets[14]);
  object.travelMode = reader.readString(offsets[15]);
  object.updatedAt = reader.readDateTimeOrNull(offsets[16]);
  object.userId = reader.readString(offsets[17]);
  object.visibility = reader.readString(offsets[18]);
  return object;
}

P _userPlanDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readStringOrNull(offset)) as P;
    case 1:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 2:
      return (reader.readString(offset)) as P;
    case 3:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 4:
      return (reader.readBool(offset)) as P;
    case 5:
      return (reader.readString(offset)) as P;
    case 6:
      return (reader.readStringOrNull(offset)) as P;
    case 7:
      return (reader.readString(offset)) as P;
    case 8:
      return (reader.readString(offset)) as P;
    case 9:
      return (reader.readString(offset)) as P;
    case 10:
      return (reader.readStringOrNull(offset)) as P;
    case 11:
      return (reader.readString(offset)) as P;
    case 12:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 13:
      return (reader.readStringOrNull(offset)) as P;
    case 14:
      return (reader.readString(offset)) as P;
    case 15:
      return (reader.readString(offset)) as P;
    case 16:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 17:
      return (reader.readString(offset)) as P;
    case 18:
      return (reader.readString(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _userPlanGetId(UserPlan object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _userPlanGetLinks(UserPlan object) {
  return [];
}

void _userPlanAttach(IsarCollection<dynamic> col, Id id, UserPlan object) {
  object.id = id;
}

extension UserPlanByIndex on IsarCollection<UserPlan> {
  Future<UserPlan?> getByPbRecordId(String? pbRecordId) {
    return getByIndex(r'pbRecordId', [pbRecordId]);
  }

  UserPlan? getByPbRecordIdSync(String? pbRecordId) {
    return getByIndexSync(r'pbRecordId', [pbRecordId]);
  }

  Future<bool> deleteByPbRecordId(String? pbRecordId) {
    return deleteByIndex(r'pbRecordId', [pbRecordId]);
  }

  bool deleteByPbRecordIdSync(String? pbRecordId) {
    return deleteByIndexSync(r'pbRecordId', [pbRecordId]);
  }

  Future<List<UserPlan?>> getAllByPbRecordId(List<String?> pbRecordIdValues) {
    final values = pbRecordIdValues.map((e) => [e]).toList();
    return getAllByIndex(r'pbRecordId', values);
  }

  List<UserPlan?> getAllByPbRecordIdSync(List<String?> pbRecordIdValues) {
    final values = pbRecordIdValues.map((e) => [e]).toList();
    return getAllByIndexSync(r'pbRecordId', values);
  }

  Future<int> deleteAllByPbRecordId(List<String?> pbRecordIdValues) {
    final values = pbRecordIdValues.map((e) => [e]).toList();
    return deleteAllByIndex(r'pbRecordId', values);
  }

  int deleteAllByPbRecordIdSync(List<String?> pbRecordIdValues) {
    final values = pbRecordIdValues.map((e) => [e]).toList();
    return deleteAllByIndexSync(r'pbRecordId', values);
  }

  Future<Id> putByPbRecordId(UserPlan object) {
    return putByIndex(r'pbRecordId', object);
  }

  Id putByPbRecordIdSync(UserPlan object, {bool saveLinks = true}) {
    return putByIndexSync(r'pbRecordId', object, saveLinks: saveLinks);
  }

  Future<List<Id>> putAllByPbRecordId(List<UserPlan> objects) {
    return putAllByIndex(r'pbRecordId', objects);
  }

  List<Id> putAllByPbRecordIdSync(List<UserPlan> objects,
      {bool saveLinks = true}) {
    return putAllByIndexSync(r'pbRecordId', objects, saveLinks: saveLinks);
  }
}

extension UserPlanQueryWhereSort on QueryBuilder<UserPlan, UserPlan, QWhere> {
  QueryBuilder<UserPlan, UserPlan, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }
}

extension UserPlanQueryWhere on QueryBuilder<UserPlan, UserPlan, QWhereClause> {
  QueryBuilder<UserPlan, UserPlan, QAfterWhereClause> idEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(
        lower: id,
        upper: id,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterWhereClause> idNotEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            )
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            );
      } else {
        return query
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            )
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            );
      }
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterWhereClause> idGreaterThan(Id id,
      {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterWhereClause> idLessThan(Id id,
      {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterWhereClause> idBetween(
    Id lowerId,
    Id upperId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(
        lower: lowerId,
        includeLower: includeLower,
        upper: upperId,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterWhereClause> pbRecordIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'pbRecordId',
        value: [null],
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterWhereClause> pbRecordIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'pbRecordId',
        lower: [null],
        includeLower: false,
        upper: [],
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterWhereClause> pbRecordIdEqualTo(
      String? pbRecordId) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'pbRecordId',
        value: [pbRecordId],
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterWhereClause> pbRecordIdNotEqualTo(
      String? pbRecordId) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'pbRecordId',
              lower: [],
              upper: [pbRecordId],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'pbRecordId',
              lower: [pbRecordId],
              includeLower: false,
              upper: [],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'pbRecordId',
              lower: [pbRecordId],
              includeLower: false,
              upper: [],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'pbRecordId',
              lower: [],
              upper: [pbRecordId],
              includeUpper: false,
            ));
      }
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterWhereClause> queryKeywordEqualTo(
      String queryKeyword) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'queryKeyword',
        value: [queryKeyword],
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterWhereClause> queryKeywordNotEqualTo(
      String queryKeyword) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'queryKeyword',
              lower: [],
              upper: [queryKeyword],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'queryKeyword',
              lower: [queryKeyword],
              includeLower: false,
              upper: [],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'queryKeyword',
              lower: [queryKeyword],
              includeLower: false,
              upper: [],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'queryKeyword',
              lower: [],
              upper: [queryKeyword],
              includeUpper: false,
            ));
      }
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterWhereClause> placeSignatureMd5EqualTo(
      String placeSignatureMd5) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'placeSignatureMd5',
        value: [placeSignatureMd5],
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterWhereClause>
      placeSignatureMd5NotEqualTo(String placeSignatureMd5) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'placeSignatureMd5',
              lower: [],
              upper: [placeSignatureMd5],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'placeSignatureMd5',
              lower: [placeSignatureMd5],
              includeLower: false,
              upper: [],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'placeSignatureMd5',
              lower: [placeSignatureMd5],
              includeLower: false,
              upper: [],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'placeSignatureMd5',
              lower: [],
              upper: [placeSignatureMd5],
              includeUpper: false,
            ));
      }
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterWhereClause> travelModeEqualTo(
      String travelMode) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'travelMode',
        value: [travelMode],
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterWhereClause> travelModeNotEqualTo(
      String travelMode) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'travelMode',
              lower: [],
              upper: [travelMode],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'travelMode',
              lower: [travelMode],
              includeLower: false,
              upper: [],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'travelMode',
              lower: [travelMode],
              includeLower: false,
              upper: [],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'travelMode',
              lower: [],
              upper: [travelMode],
              includeUpper: false,
            ));
      }
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterWhereClause> visibilityEqualTo(
      String visibility) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'visibility',
        value: [visibility],
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterWhereClause> visibilityNotEqualTo(
      String visibility) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'visibility',
              lower: [],
              upper: [visibility],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'visibility',
              lower: [visibility],
              includeLower: false,
              upper: [],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'visibility',
              lower: [visibility],
              includeLower: false,
              upper: [],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'visibility',
              lower: [],
              upper: [visibility],
              includeUpper: false,
            ));
      }
    });
  }
}

extension UserPlanQueryFilter
    on QueryBuilder<UserPlan, UserPlan, QFilterCondition> {
  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      coverImagePathIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'coverImagePath',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      coverImagePathIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'coverImagePath',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> coverImagePathEqualTo(
    String? value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'coverImagePath',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      coverImagePathGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'coverImagePath',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      coverImagePathLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'coverImagePath',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> coverImagePathBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'coverImagePath',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      coverImagePathStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'coverImagePath',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      coverImagePathEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'coverImagePath',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      coverImagePathContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'coverImagePath',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> coverImagePathMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'coverImagePath',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      coverImagePathIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'coverImagePath',
        value: '',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      coverImagePathIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'coverImagePath',
        value: '',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> createdAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'createdAt',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> createdAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'createdAt',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> createdAtEqualTo(
      DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'createdAt',
        value: value,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> createdAtGreaterThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'createdAt',
        value: value,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> createdAtLessThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'createdAt',
        value: value,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> createdAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'createdAt',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      dailyItinerariesJsonEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'dailyItinerariesJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      dailyItinerariesJsonGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'dailyItinerariesJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      dailyItinerariesJsonLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'dailyItinerariesJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      dailyItinerariesJsonBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'dailyItinerariesJson',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      dailyItinerariesJsonStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'dailyItinerariesJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      dailyItinerariesJsonEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'dailyItinerariesJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      dailyItinerariesJsonContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'dailyItinerariesJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      dailyItinerariesJsonMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'dailyItinerariesJson',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      dailyItinerariesJsonIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'dailyItinerariesJson',
        value: '',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      dailyItinerariesJsonIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'dailyItinerariesJson',
        value: '',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> endDateIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'endDate',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> endDateIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'endDate',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> endDateEqualTo(
      DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'endDate',
        value: value,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> endDateGreaterThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'endDate',
        value: value,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> endDateLessThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'endDate',
        value: value,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> endDateBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'endDate',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> idEqualTo(Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> idGreaterThan(
    Id value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> idLessThan(
    Id value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> idBetween(
    Id lower,
    Id upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'id',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> isSyncedEqualTo(
      bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'isSynced',
        value: value,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> locationsJsonEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'locationsJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      locationsJsonGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'locationsJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> locationsJsonLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'locationsJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> locationsJsonBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'locationsJson',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      locationsJsonStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'locationsJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> locationsJsonEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'locationsJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> locationsJsonContains(
      String value,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'locationsJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> locationsJsonMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'locationsJson',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      locationsJsonIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'locationsJson',
        value: '',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      locationsJsonIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'locationsJson',
        value: '',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> pbRecordIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'pbRecordId',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      pbRecordIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'pbRecordId',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> pbRecordIdEqualTo(
    String? value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'pbRecordId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> pbRecordIdGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'pbRecordId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> pbRecordIdLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'pbRecordId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> pbRecordIdBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'pbRecordId',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> pbRecordIdStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'pbRecordId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> pbRecordIdEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'pbRecordId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> pbRecordIdContains(
      String value,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'pbRecordId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> pbRecordIdMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'pbRecordId',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> pbRecordIdIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'pbRecordId',
        value: '',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      pbRecordIdIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'pbRecordId',
        value: '',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      placeSignatureMd5EqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'placeSignatureMd5',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      placeSignatureMd5GreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'placeSignatureMd5',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      placeSignatureMd5LessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'placeSignatureMd5',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      placeSignatureMd5Between(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'placeSignatureMd5',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      placeSignatureMd5StartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'placeSignatureMd5',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      placeSignatureMd5EndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'placeSignatureMd5',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      placeSignatureMd5Contains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'placeSignatureMd5',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      placeSignatureMd5Matches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'placeSignatureMd5',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      placeSignatureMd5IsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'placeSignatureMd5',
        value: '',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      placeSignatureMd5IsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'placeSignatureMd5',
        value: '',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> queryKeywordEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'queryKeyword',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      queryKeywordGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'queryKeyword',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> queryKeywordLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'queryKeyword',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> queryKeywordBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'queryKeyword',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      queryKeywordStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'queryKeyword',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> queryKeywordEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'queryKeyword',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> queryKeywordContains(
      String value,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'queryKeyword',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> queryKeywordMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'queryKeyword',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      queryKeywordIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'queryKeyword',
        value: '',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      queryKeywordIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'queryKeyword',
        value: '',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> routesJsonEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'routesJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> routesJsonGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'routesJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> routesJsonLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'routesJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> routesJsonBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'routesJson',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> routesJsonStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'routesJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> routesJsonEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'routesJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> routesJsonContains(
      String value,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'routesJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> routesJsonMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'routesJson',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> routesJsonIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'routesJson',
        value: '',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      routesJsonIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'routesJson',
        value: '',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> shareTokenIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'shareToken',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      shareTokenIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'shareToken',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> shareTokenEqualTo(
    String? value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'shareToken',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> shareTokenGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'shareToken',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> shareTokenLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'shareToken',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> shareTokenBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'shareToken',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> shareTokenStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'shareToken',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> shareTokenEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'shareToken',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> shareTokenContains(
      String value,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'shareToken',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> shareTokenMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'shareToken',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> shareTokenIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'shareToken',
        value: '',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      shareTokenIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'shareToken',
        value: '',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> sharedWithJsonEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'sharedWithJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      sharedWithJsonGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'sharedWithJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      sharedWithJsonLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'sharedWithJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> sharedWithJsonBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'sharedWithJson',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      sharedWithJsonStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'sharedWithJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      sharedWithJsonEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'sharedWithJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      sharedWithJsonContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'sharedWithJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> sharedWithJsonMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'sharedWithJson',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      sharedWithJsonIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'sharedWithJson',
        value: '',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      sharedWithJsonIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'sharedWithJson',
        value: '',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> startDateIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'startDate',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> startDateIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'startDate',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> startDateEqualTo(
      DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'startDate',
        value: value,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> startDateGreaterThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'startDate',
        value: value,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> startDateLessThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'startDate',
        value: value,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> startDateBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'startDate',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> tagsIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'tags',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> tagsIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'tags',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> tagsEqualTo(
    String? value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'tags',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> tagsGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'tags',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> tagsLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'tags',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> tagsBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'tags',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> tagsStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'tags',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> tagsEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'tags',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> tagsContains(
      String value,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'tags',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> tagsMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'tags',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> tagsIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'tags',
        value: '',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> tagsIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'tags',
        value: '',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> titleEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'title',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> titleGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'title',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> titleLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'title',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> titleBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'title',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> titleStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'title',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> titleEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'title',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> titleContains(
      String value,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'title',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> titleMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'title',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> titleIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'title',
        value: '',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> titleIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'title',
        value: '',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> travelModeEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'travelMode',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> travelModeGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'travelMode',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> travelModeLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'travelMode',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> travelModeBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'travelMode',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> travelModeStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'travelMode',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> travelModeEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'travelMode',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> travelModeContains(
      String value,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'travelMode',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> travelModeMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'travelMode',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> travelModeIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'travelMode',
        value: '',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      travelModeIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'travelMode',
        value: '',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> updatedAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'updatedAt',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> updatedAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'updatedAt',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> updatedAtEqualTo(
      DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'updatedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> updatedAtGreaterThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'updatedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> updatedAtLessThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'updatedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> updatedAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'updatedAt',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> userIdEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'userId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> userIdGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'userId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> userIdLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'userId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> userIdBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'userId',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> userIdStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'userId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> userIdEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'userId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> userIdContains(
      String value,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'userId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> userIdMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'userId',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> userIdIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'userId',
        value: '',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> userIdIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'userId',
        value: '',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> visibilityEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'visibility',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> visibilityGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'visibility',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> visibilityLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'visibility',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> visibilityBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'visibility',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> visibilityStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'visibility',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> visibilityEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'visibility',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> visibilityContains(
      String value,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'visibility',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> visibilityMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'visibility',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition> visibilityIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'visibility',
        value: '',
      ));
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterFilterCondition>
      visibilityIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'visibility',
        value: '',
      ));
    });
  }
}

extension UserPlanQueryObject
    on QueryBuilder<UserPlan, UserPlan, QFilterCondition> {}

extension UserPlanQueryLinks
    on QueryBuilder<UserPlan, UserPlan, QFilterCondition> {}

extension UserPlanQuerySortBy on QueryBuilder<UserPlan, UserPlan, QSortBy> {
  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByCoverImagePath() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'coverImagePath', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByCoverImagePathDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'coverImagePath', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'createdAt', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByCreatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'createdAt', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByDailyItinerariesJson() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'dailyItinerariesJson', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy>
      sortByDailyItinerariesJsonDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'dailyItinerariesJson', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByEndDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'endDate', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByEndDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'endDate', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByIsSynced() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isSynced', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByIsSyncedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isSynced', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByLocationsJson() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'locationsJson', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByLocationsJsonDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'locationsJson', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByPbRecordId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'pbRecordId', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByPbRecordIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'pbRecordId', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByPlaceSignatureMd5() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'placeSignatureMd5', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByPlaceSignatureMd5Desc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'placeSignatureMd5', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByQueryKeyword() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'queryKeyword', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByQueryKeywordDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'queryKeyword', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByRoutesJson() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'routesJson', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByRoutesJsonDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'routesJson', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByShareToken() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'shareToken', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByShareTokenDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'shareToken', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortBySharedWithJson() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sharedWithJson', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortBySharedWithJsonDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sharedWithJson', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByStartDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'startDate', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByStartDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'startDate', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByTags() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'tags', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByTagsDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'tags', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByTitle() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'title', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByTitleDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'title', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByTravelMode() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'travelMode', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByTravelModeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'travelMode', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByUserId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userId', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByUserIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userId', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByVisibility() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'visibility', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> sortByVisibilityDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'visibility', Sort.desc);
    });
  }
}

extension UserPlanQuerySortThenBy
    on QueryBuilder<UserPlan, UserPlan, QSortThenBy> {
  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByCoverImagePath() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'coverImagePath', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByCoverImagePathDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'coverImagePath', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'createdAt', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByCreatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'createdAt', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByDailyItinerariesJson() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'dailyItinerariesJson', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy>
      thenByDailyItinerariesJsonDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'dailyItinerariesJson', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByEndDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'endDate', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByEndDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'endDate', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByIsSynced() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isSynced', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByIsSyncedDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'isSynced', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByLocationsJson() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'locationsJson', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByLocationsJsonDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'locationsJson', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByPbRecordId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'pbRecordId', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByPbRecordIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'pbRecordId', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByPlaceSignatureMd5() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'placeSignatureMd5', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByPlaceSignatureMd5Desc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'placeSignatureMd5', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByQueryKeyword() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'queryKeyword', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByQueryKeywordDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'queryKeyword', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByRoutesJson() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'routesJson', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByRoutesJsonDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'routesJson', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByShareToken() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'shareToken', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByShareTokenDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'shareToken', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenBySharedWithJson() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sharedWithJson', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenBySharedWithJsonDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'sharedWithJson', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByStartDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'startDate', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByStartDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'startDate', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByTags() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'tags', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByTagsDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'tags', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByTitle() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'title', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByTitleDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'title', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByTravelMode() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'travelMode', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByTravelModeDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'travelMode', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'updatedAt', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByUserId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userId', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByUserIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userId', Sort.desc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByVisibility() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'visibility', Sort.asc);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QAfterSortBy> thenByVisibilityDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'visibility', Sort.desc);
    });
  }
}

extension UserPlanQueryWhereDistinct
    on QueryBuilder<UserPlan, UserPlan, QDistinct> {
  QueryBuilder<UserPlan, UserPlan, QDistinct> distinctByCoverImagePath(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'coverImagePath',
          caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QDistinct> distinctByCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'createdAt');
    });
  }

  QueryBuilder<UserPlan, UserPlan, QDistinct> distinctByDailyItinerariesJson(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'dailyItinerariesJson',
          caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QDistinct> distinctByEndDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'endDate');
    });
  }

  QueryBuilder<UserPlan, UserPlan, QDistinct> distinctByIsSynced() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'isSynced');
    });
  }

  QueryBuilder<UserPlan, UserPlan, QDistinct> distinctByLocationsJson(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'locationsJson',
          caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QDistinct> distinctByPbRecordId(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'pbRecordId', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QDistinct> distinctByPlaceSignatureMd5(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'placeSignatureMd5',
          caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QDistinct> distinctByQueryKeyword(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'queryKeyword', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QDistinct> distinctByRoutesJson(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'routesJson', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QDistinct> distinctByShareToken(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'shareToken', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QDistinct> distinctBySharedWithJson(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'sharedWithJson',
          caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QDistinct> distinctByStartDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'startDate');
    });
  }

  QueryBuilder<UserPlan, UserPlan, QDistinct> distinctByTags(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'tags', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QDistinct> distinctByTitle(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'title', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QDistinct> distinctByTravelMode(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'travelMode', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QDistinct> distinctByUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'updatedAt');
    });
  }

  QueryBuilder<UserPlan, UserPlan, QDistinct> distinctByUserId(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'userId', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<UserPlan, UserPlan, QDistinct> distinctByVisibility(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'visibility', caseSensitive: caseSensitive);
    });
  }
}

extension UserPlanQueryProperty
    on QueryBuilder<UserPlan, UserPlan, QQueryProperty> {
  QueryBuilder<UserPlan, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<UserPlan, String?, QQueryOperations> coverImagePathProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'coverImagePath');
    });
  }

  QueryBuilder<UserPlan, DateTime?, QQueryOperations> createdAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'createdAt');
    });
  }

  QueryBuilder<UserPlan, String, QQueryOperations>
      dailyItinerariesJsonProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'dailyItinerariesJson');
    });
  }

  QueryBuilder<UserPlan, DateTime?, QQueryOperations> endDateProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'endDate');
    });
  }

  QueryBuilder<UserPlan, bool, QQueryOperations> isSyncedProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'isSynced');
    });
  }

  QueryBuilder<UserPlan, String, QQueryOperations> locationsJsonProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'locationsJson');
    });
  }

  QueryBuilder<UserPlan, String?, QQueryOperations> pbRecordIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'pbRecordId');
    });
  }

  QueryBuilder<UserPlan, String, QQueryOperations> placeSignatureMd5Property() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'placeSignatureMd5');
    });
  }

  QueryBuilder<UserPlan, String, QQueryOperations> queryKeywordProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'queryKeyword');
    });
  }

  QueryBuilder<UserPlan, String, QQueryOperations> routesJsonProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'routesJson');
    });
  }

  QueryBuilder<UserPlan, String?, QQueryOperations> shareTokenProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'shareToken');
    });
  }

  QueryBuilder<UserPlan, String, QQueryOperations> sharedWithJsonProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'sharedWithJson');
    });
  }

  QueryBuilder<UserPlan, DateTime?, QQueryOperations> startDateProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'startDate');
    });
  }

  QueryBuilder<UserPlan, String?, QQueryOperations> tagsProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'tags');
    });
  }

  QueryBuilder<UserPlan, String, QQueryOperations> titleProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'title');
    });
  }

  QueryBuilder<UserPlan, String, QQueryOperations> travelModeProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'travelMode');
    });
  }

  QueryBuilder<UserPlan, DateTime?, QQueryOperations> updatedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'updatedAt');
    });
  }

  QueryBuilder<UserPlan, String, QQueryOperations> userIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'userId');
    });
  }

  QueryBuilder<UserPlan, String, QQueryOperations> visibilityProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'visibility');
    });
  }
}
