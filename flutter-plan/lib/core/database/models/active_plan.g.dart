// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'active_plan.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetActivePlanCollection on Isar {
  IsarCollection<ActivePlan> get activePlans => this.collection();
}

const ActivePlanSchema = CollectionSchema(
  name: r'ActivePlan',
  id: 7656825124476260844,
  properties: {
    r'activatedAt': PropertySchema(
      id: 0,
      name: r'activatedAt',
      type: IsarType.dateTime,
    ),
    r'currentDay': PropertySchema(
      id: 1,
      name: r'currentDay',
      type: IsarType.long,
    ),
    r'endDate': PropertySchema(
      id: 2,
      name: r'endDate',
      type: IsarType.dateTime,
    ),
    r'notificationBaseId': PropertySchema(
      id: 3,
      name: r'notificationBaseId',
      type: IsarType.long,
    ),
    r'notificationsEnabled': PropertySchema(
      id: 4,
      name: r'notificationsEnabled',
      type: IsarType.bool,
    ),
    r'pbRecordId': PropertySchema(
      id: 5,
      name: r'pbRecordId',
      type: IsarType.string,
    ),
    r'planTitle': PropertySchema(
      id: 6,
      name: r'planTitle',
      type: IsarType.string,
    ),
    r'reminderHour': PropertySchema(
      id: 7,
      name: r'reminderHour',
      type: IsarType.long,
    ),
    r'reminderMinute': PropertySchema(
      id: 8,
      name: r'reminderMinute',
      type: IsarType.long,
    ),
    r'startDate': PropertySchema(
      id: 9,
      name: r'startDate',
      type: IsarType.dateTime,
    ),
    r'userPlanId': PropertySchema(
      id: 10,
      name: r'userPlanId',
      type: IsarType.long,
    )
  },
  estimateSize: _activePlanEstimateSize,
  serialize: _activePlanSerialize,
  deserialize: _activePlanDeserialize,
  deserializeProp: _activePlanDeserializeProp,
  idName: r'id',
  indexes: {
    r'userPlanId': IndexSchema(
      id: -869825273228809561,
      name: r'userPlanId',
      unique: true,
      replace: true,
      properties: [
        IndexPropertySchema(
          name: r'userPlanId',
          type: IndexType.value,
          caseSensitive: false,
        )
      ],
    )
  },
  links: {},
  embeddedSchemas: {},
  getId: _activePlanGetId,
  getLinks: _activePlanGetLinks,
  attach: _activePlanAttach,
  version: '3.1.0+1',
);

int _activePlanEstimateSize(
  ActivePlan object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  {
    final value = object.pbRecordId;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  bytesCount += 3 + object.planTitle.length * 3;
  return bytesCount;
}

void _activePlanSerialize(
  ActivePlan object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeDateTime(offsets[0], object.activatedAt);
  writer.writeLong(offsets[1], object.currentDay);
  writer.writeDateTime(offsets[2], object.endDate);
  writer.writeLong(offsets[3], object.notificationBaseId);
  writer.writeBool(offsets[4], object.notificationsEnabled);
  writer.writeString(offsets[5], object.pbRecordId);
  writer.writeString(offsets[6], object.planTitle);
  writer.writeLong(offsets[7], object.reminderHour);
  writer.writeLong(offsets[8], object.reminderMinute);
  writer.writeDateTime(offsets[9], object.startDate);
  writer.writeLong(offsets[10], object.userPlanId);
}

ActivePlan _activePlanDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = ActivePlan();
  object.activatedAt = reader.readDateTime(offsets[0]);
  object.currentDay = reader.readLong(offsets[1]);
  object.endDate = reader.readDateTime(offsets[2]);
  object.id = id;
  object.notificationsEnabled = reader.readBool(offsets[4]);
  object.pbRecordId = reader.readStringOrNull(offsets[5]);
  object.planTitle = reader.readString(offsets[6]);
  object.reminderHour = reader.readLong(offsets[7]);
  object.reminderMinute = reader.readLong(offsets[8]);
  object.startDate = reader.readDateTime(offsets[9]);
  object.userPlanId = reader.readLong(offsets[10]);
  return object;
}

P _activePlanDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readDateTime(offset)) as P;
    case 1:
      return (reader.readLong(offset)) as P;
    case 2:
      return (reader.readDateTime(offset)) as P;
    case 3:
      return (reader.readLong(offset)) as P;
    case 4:
      return (reader.readBool(offset)) as P;
    case 5:
      return (reader.readStringOrNull(offset)) as P;
    case 6:
      return (reader.readString(offset)) as P;
    case 7:
      return (reader.readLong(offset)) as P;
    case 8:
      return (reader.readLong(offset)) as P;
    case 9:
      return (reader.readDateTime(offset)) as P;
    case 10:
      return (reader.readLong(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _activePlanGetId(ActivePlan object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _activePlanGetLinks(ActivePlan object) {
  return [];
}

void _activePlanAttach(IsarCollection<dynamic> col, Id id, ActivePlan object) {
  object.id = id;
}

extension ActivePlanByIndex on IsarCollection<ActivePlan> {
  Future<ActivePlan?> getByUserPlanId(int userPlanId) {
    return getByIndex(r'userPlanId', [userPlanId]);
  }

  ActivePlan? getByUserPlanIdSync(int userPlanId) {
    return getByIndexSync(r'userPlanId', [userPlanId]);
  }

  Future<bool> deleteByUserPlanId(int userPlanId) {
    return deleteByIndex(r'userPlanId', [userPlanId]);
  }

  bool deleteByUserPlanIdSync(int userPlanId) {
    return deleteByIndexSync(r'userPlanId', [userPlanId]);
  }

  Future<List<ActivePlan?>> getAllByUserPlanId(List<int> userPlanIdValues) {
    final values = userPlanIdValues.map((e) => [e]).toList();
    return getAllByIndex(r'userPlanId', values);
  }

  List<ActivePlan?> getAllByUserPlanIdSync(List<int> userPlanIdValues) {
    final values = userPlanIdValues.map((e) => [e]).toList();
    return getAllByIndexSync(r'userPlanId', values);
  }

  Future<int> deleteAllByUserPlanId(List<int> userPlanIdValues) {
    final values = userPlanIdValues.map((e) => [e]).toList();
    return deleteAllByIndex(r'userPlanId', values);
  }

  int deleteAllByUserPlanIdSync(List<int> userPlanIdValues) {
    final values = userPlanIdValues.map((e) => [e]).toList();
    return deleteAllByIndexSync(r'userPlanId', values);
  }

  Future<Id> putByUserPlanId(ActivePlan object) {
    return putByIndex(r'userPlanId', object);
  }

  Id putByUserPlanIdSync(ActivePlan object, {bool saveLinks = true}) {
    return putByIndexSync(r'userPlanId', object, saveLinks: saveLinks);
  }

  Future<List<Id>> putAllByUserPlanId(List<ActivePlan> objects) {
    return putAllByIndex(r'userPlanId', objects);
  }

  List<Id> putAllByUserPlanIdSync(List<ActivePlan> objects,
      {bool saveLinks = true}) {
    return putAllByIndexSync(r'userPlanId', objects, saveLinks: saveLinks);
  }
}

extension ActivePlanQueryWhereSort
    on QueryBuilder<ActivePlan, ActivePlan, QWhere> {
  QueryBuilder<ActivePlan, ActivePlan, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterWhere> anyUserPlanId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'userPlanId'),
      );
    });
  }
}

extension ActivePlanQueryWhere
    on QueryBuilder<ActivePlan, ActivePlan, QWhereClause> {
  QueryBuilder<ActivePlan, ActivePlan, QAfterWhereClause> idEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(
        lower: id,
        upper: id,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterWhereClause> idNotEqualTo(Id id) {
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

  QueryBuilder<ActivePlan, ActivePlan, QAfterWhereClause> idGreaterThan(Id id,
      {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterWhereClause> idLessThan(Id id,
      {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterWhereClause> idBetween(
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

  QueryBuilder<ActivePlan, ActivePlan, QAfterWhereClause> userPlanIdEqualTo(
      int userPlanId) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'userPlanId',
        value: [userPlanId],
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterWhereClause> userPlanIdNotEqualTo(
      int userPlanId) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'userPlanId',
              lower: [],
              upper: [userPlanId],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'userPlanId',
              lower: [userPlanId],
              includeLower: false,
              upper: [],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'userPlanId',
              lower: [userPlanId],
              includeLower: false,
              upper: [],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'userPlanId',
              lower: [],
              upper: [userPlanId],
              includeUpper: false,
            ));
      }
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterWhereClause> userPlanIdGreaterThan(
    int userPlanId, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'userPlanId',
        lower: [userPlanId],
        includeLower: include,
        upper: [],
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterWhereClause> userPlanIdLessThan(
    int userPlanId, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'userPlanId',
        lower: [],
        upper: [userPlanId],
        includeUpper: include,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterWhereClause> userPlanIdBetween(
    int lowerUserPlanId,
    int upperUserPlanId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'userPlanId',
        lower: [lowerUserPlanId],
        includeLower: includeLower,
        upper: [upperUserPlanId],
        includeUpper: includeUpper,
      ));
    });
  }
}

extension ActivePlanQueryFilter
    on QueryBuilder<ActivePlan, ActivePlan, QFilterCondition> {
  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      activatedAtEqualTo(DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'activatedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      activatedAtGreaterThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'activatedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      activatedAtLessThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'activatedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      activatedAtBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'activatedAt',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition> currentDayEqualTo(
      int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'currentDay',
        value: value,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      currentDayGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'currentDay',
        value: value,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      currentDayLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'currentDay',
        value: value,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition> currentDayBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'currentDay',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition> endDateEqualTo(
      DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'endDate',
        value: value,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      endDateGreaterThan(
    DateTime value, {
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

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition> endDateLessThan(
    DateTime value, {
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

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition> endDateBetween(
    DateTime lower,
    DateTime upper, {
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

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition> idEqualTo(
      Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition> idGreaterThan(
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

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition> idLessThan(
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

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition> idBetween(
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

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      notificationBaseIdEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'notificationBaseId',
        value: value,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      notificationBaseIdGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'notificationBaseId',
        value: value,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      notificationBaseIdLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'notificationBaseId',
        value: value,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      notificationBaseIdBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'notificationBaseId',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      notificationsEnabledEqualTo(bool value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'notificationsEnabled',
        value: value,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      pbRecordIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'pbRecordId',
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      pbRecordIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'pbRecordId',
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition> pbRecordIdEqualTo(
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

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      pbRecordIdGreaterThan(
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

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      pbRecordIdLessThan(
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

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition> pbRecordIdBetween(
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

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      pbRecordIdStartsWith(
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

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      pbRecordIdEndsWith(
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

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      pbRecordIdContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'pbRecordId',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition> pbRecordIdMatches(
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

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      pbRecordIdIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'pbRecordId',
        value: '',
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      pbRecordIdIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'pbRecordId',
        value: '',
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition> planTitleEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'planTitle',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      planTitleGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'planTitle',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition> planTitleLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'planTitle',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition> planTitleBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'planTitle',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      planTitleStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'planTitle',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition> planTitleEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'planTitle',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition> planTitleContains(
      String value,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'planTitle',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition> planTitleMatches(
      String pattern,
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'planTitle',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      planTitleIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'planTitle',
        value: '',
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      planTitleIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'planTitle',
        value: '',
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      reminderHourEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'reminderHour',
        value: value,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      reminderHourGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'reminderHour',
        value: value,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      reminderHourLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'reminderHour',
        value: value,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      reminderHourBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'reminderHour',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      reminderMinuteEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'reminderMinute',
        value: value,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      reminderMinuteGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'reminderMinute',
        value: value,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      reminderMinuteLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'reminderMinute',
        value: value,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      reminderMinuteBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'reminderMinute',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition> startDateEqualTo(
      DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'startDate',
        value: value,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      startDateGreaterThan(
    DateTime value, {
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

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition> startDateLessThan(
    DateTime value, {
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

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition> startDateBetween(
    DateTime lower,
    DateTime upper, {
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

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition> userPlanIdEqualTo(
      int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'userPlanId',
        value: value,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      userPlanIdGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'userPlanId',
        value: value,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition>
      userPlanIdLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'userPlanId',
        value: value,
      ));
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterFilterCondition> userPlanIdBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'userPlanId',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }
}

extension ActivePlanQueryObject
    on QueryBuilder<ActivePlan, ActivePlan, QFilterCondition> {}

extension ActivePlanQueryLinks
    on QueryBuilder<ActivePlan, ActivePlan, QFilterCondition> {}

extension ActivePlanQuerySortBy
    on QueryBuilder<ActivePlan, ActivePlan, QSortBy> {
  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> sortByActivatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'activatedAt', Sort.asc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> sortByActivatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'activatedAt', Sort.desc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> sortByCurrentDay() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'currentDay', Sort.asc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> sortByCurrentDayDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'currentDay', Sort.desc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> sortByEndDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'endDate', Sort.asc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> sortByEndDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'endDate', Sort.desc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy>
      sortByNotificationBaseId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notificationBaseId', Sort.asc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy>
      sortByNotificationBaseIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notificationBaseId', Sort.desc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy>
      sortByNotificationsEnabled() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notificationsEnabled', Sort.asc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy>
      sortByNotificationsEnabledDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notificationsEnabled', Sort.desc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> sortByPbRecordId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'pbRecordId', Sort.asc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> sortByPbRecordIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'pbRecordId', Sort.desc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> sortByPlanTitle() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'planTitle', Sort.asc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> sortByPlanTitleDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'planTitle', Sort.desc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> sortByReminderHour() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'reminderHour', Sort.asc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> sortByReminderHourDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'reminderHour', Sort.desc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> sortByReminderMinute() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'reminderMinute', Sort.asc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy>
      sortByReminderMinuteDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'reminderMinute', Sort.desc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> sortByStartDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'startDate', Sort.asc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> sortByStartDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'startDate', Sort.desc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> sortByUserPlanId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userPlanId', Sort.asc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> sortByUserPlanIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userPlanId', Sort.desc);
    });
  }
}

extension ActivePlanQuerySortThenBy
    on QueryBuilder<ActivePlan, ActivePlan, QSortThenBy> {
  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> thenByActivatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'activatedAt', Sort.asc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> thenByActivatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'activatedAt', Sort.desc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> thenByCurrentDay() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'currentDay', Sort.asc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> thenByCurrentDayDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'currentDay', Sort.desc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> thenByEndDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'endDate', Sort.asc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> thenByEndDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'endDate', Sort.desc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy>
      thenByNotificationBaseId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notificationBaseId', Sort.asc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy>
      thenByNotificationBaseIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notificationBaseId', Sort.desc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy>
      thenByNotificationsEnabled() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notificationsEnabled', Sort.asc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy>
      thenByNotificationsEnabledDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'notificationsEnabled', Sort.desc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> thenByPbRecordId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'pbRecordId', Sort.asc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> thenByPbRecordIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'pbRecordId', Sort.desc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> thenByPlanTitle() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'planTitle', Sort.asc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> thenByPlanTitleDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'planTitle', Sort.desc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> thenByReminderHour() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'reminderHour', Sort.asc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> thenByReminderHourDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'reminderHour', Sort.desc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> thenByReminderMinute() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'reminderMinute', Sort.asc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy>
      thenByReminderMinuteDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'reminderMinute', Sort.desc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> thenByStartDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'startDate', Sort.asc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> thenByStartDateDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'startDate', Sort.desc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> thenByUserPlanId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userPlanId', Sort.asc);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QAfterSortBy> thenByUserPlanIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userPlanId', Sort.desc);
    });
  }
}

extension ActivePlanQueryWhereDistinct
    on QueryBuilder<ActivePlan, ActivePlan, QDistinct> {
  QueryBuilder<ActivePlan, ActivePlan, QDistinct> distinctByActivatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'activatedAt');
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QDistinct> distinctByCurrentDay() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'currentDay');
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QDistinct> distinctByEndDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'endDate');
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QDistinct>
      distinctByNotificationBaseId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'notificationBaseId');
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QDistinct>
      distinctByNotificationsEnabled() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'notificationsEnabled');
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QDistinct> distinctByPbRecordId(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'pbRecordId', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QDistinct> distinctByPlanTitle(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'planTitle', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QDistinct> distinctByReminderHour() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'reminderHour');
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QDistinct> distinctByReminderMinute() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'reminderMinute');
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QDistinct> distinctByStartDate() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'startDate');
    });
  }

  QueryBuilder<ActivePlan, ActivePlan, QDistinct> distinctByUserPlanId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'userPlanId');
    });
  }
}

extension ActivePlanQueryProperty
    on QueryBuilder<ActivePlan, ActivePlan, QQueryProperty> {
  QueryBuilder<ActivePlan, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<ActivePlan, DateTime, QQueryOperations> activatedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'activatedAt');
    });
  }

  QueryBuilder<ActivePlan, int, QQueryOperations> currentDayProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'currentDay');
    });
  }

  QueryBuilder<ActivePlan, DateTime, QQueryOperations> endDateProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'endDate');
    });
  }

  QueryBuilder<ActivePlan, int, QQueryOperations> notificationBaseIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'notificationBaseId');
    });
  }

  QueryBuilder<ActivePlan, bool, QQueryOperations>
      notificationsEnabledProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'notificationsEnabled');
    });
  }

  QueryBuilder<ActivePlan, String?, QQueryOperations> pbRecordIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'pbRecordId');
    });
  }

  QueryBuilder<ActivePlan, String, QQueryOperations> planTitleProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'planTitle');
    });
  }

  QueryBuilder<ActivePlan, int, QQueryOperations> reminderHourProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'reminderHour');
    });
  }

  QueryBuilder<ActivePlan, int, QQueryOperations> reminderMinuteProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'reminderMinute');
    });
  }

  QueryBuilder<ActivePlan, DateTime, QQueryOperations> startDateProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'startDate');
    });
  }

  QueryBuilder<ActivePlan, int, QQueryOperations> userPlanIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'userPlanId');
    });
  }
}
