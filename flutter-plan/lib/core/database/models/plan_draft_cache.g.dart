// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'plan_draft_cache.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetPlanDraftCacheCollection on Isar {
  IsarCollection<PlanDraftCache> get planDraftCaches => this.collection();
}

const PlanDraftCacheSchema = CollectionSchema(
  name: r'PlanDraftCache',
  id: -5669236717410295180,
  properties: {
    r'cachedAt': PropertySchema(
      id: 0,
      name: r'cachedAt',
      type: IsarType.dateTime,
    ),
    r'days': PropertySchema(
      id: 1,
      name: r'days',
      type: IsarType.long,
    ),
    r'placeNames': PropertySchema(
      id: 2,
      name: r'placeNames',
      type: IsarType.string,
    ),
    r'placeNamesHash': PropertySchema(
      id: 3,
      name: r'placeNamesHash',
      type: IsarType.string,
    ),
    r'vroomResponseJson': PropertySchema(
      id: 4,
      name: r'vroomResponseJson',
      type: IsarType.string,
    )
  },
  estimateSize: _planDraftCacheEstimateSize,
  serialize: _planDraftCacheSerialize,
  deserialize: _planDraftCacheDeserialize,
  deserializeProp: _planDraftCacheDeserializeProp,
  idName: r'id',
  indexes: {
    r'placeNamesHash': IndexSchema(
      id: 4338965084868182870,
      name: r'placeNamesHash',
      unique: true,
      replace: true,
      properties: [
        IndexPropertySchema(
          name: r'placeNamesHash',
          type: IndexType.hash,
          caseSensitive: true,
        )
      ],
    )
  },
  links: {},
  embeddedSchemas: {},
  getId: _planDraftCacheGetId,
  getLinks: _planDraftCacheGetLinks,
  attach: _planDraftCacheAttach,
  version: '3.1.0+1',
);

int _planDraftCacheEstimateSize(
  PlanDraftCache object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.placeNames.length * 3;
  bytesCount += 3 + object.placeNamesHash.length * 3;
  bytesCount += 3 + object.vroomResponseJson.length * 3;
  return bytesCount;
}

void _planDraftCacheSerialize(
  PlanDraftCache object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeDateTime(offsets[0], object.cachedAt);
  writer.writeLong(offsets[1], object.days);
  writer.writeString(offsets[2], object.placeNames);
  writer.writeString(offsets[3], object.placeNamesHash);
  writer.writeString(offsets[4], object.vroomResponseJson);
}

PlanDraftCache _planDraftCacheDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = PlanDraftCache();
  object.cachedAt = reader.readDateTime(offsets[0]);
  object.days = reader.readLong(offsets[1]);
  object.id = id;
  object.placeNames = reader.readString(offsets[2]);
  object.placeNamesHash = reader.readString(offsets[3]);
  object.vroomResponseJson = reader.readString(offsets[4]);
  return object;
}

P _planDraftCacheDeserializeProp<P>(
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
      return (reader.readString(offset)) as P;
    case 3:
      return (reader.readString(offset)) as P;
    case 4:
      return (reader.readString(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _planDraftCacheGetId(PlanDraftCache object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _planDraftCacheGetLinks(PlanDraftCache object) {
  return [];
}

void _planDraftCacheAttach(
    IsarCollection<dynamic> col, Id id, PlanDraftCache object) {
  object.id = id;
}

extension PlanDraftCacheByIndex on IsarCollection<PlanDraftCache> {
  Future<PlanDraftCache?> getByPlaceNamesHash(String placeNamesHash) {
    return getByIndex(r'placeNamesHash', [placeNamesHash]);
  }

  PlanDraftCache? getByPlaceNamesHashSync(String placeNamesHash) {
    return getByIndexSync(r'placeNamesHash', [placeNamesHash]);
  }

  Future<bool> deleteByPlaceNamesHash(String placeNamesHash) {
    return deleteByIndex(r'placeNamesHash', [placeNamesHash]);
  }

  bool deleteByPlaceNamesHashSync(String placeNamesHash) {
    return deleteByIndexSync(r'placeNamesHash', [placeNamesHash]);
  }

  Future<List<PlanDraftCache?>> getAllByPlaceNamesHash(
      List<String> placeNamesHashValues) {
    final values = placeNamesHashValues.map((e) => [e]).toList();
    return getAllByIndex(r'placeNamesHash', values);
  }

  List<PlanDraftCache?> getAllByPlaceNamesHashSync(
      List<String> placeNamesHashValues) {
    final values = placeNamesHashValues.map((e) => [e]).toList();
    return getAllByIndexSync(r'placeNamesHash', values);
  }

  Future<int> deleteAllByPlaceNamesHash(List<String> placeNamesHashValues) {
    final values = placeNamesHashValues.map((e) => [e]).toList();
    return deleteAllByIndex(r'placeNamesHash', values);
  }

  int deleteAllByPlaceNamesHashSync(List<String> placeNamesHashValues) {
    final values = placeNamesHashValues.map((e) => [e]).toList();
    return deleteAllByIndexSync(r'placeNamesHash', values);
  }

  Future<Id> putByPlaceNamesHash(PlanDraftCache object) {
    return putByIndex(r'placeNamesHash', object);
  }

  Id putByPlaceNamesHashSync(PlanDraftCache object, {bool saveLinks = true}) {
    return putByIndexSync(r'placeNamesHash', object, saveLinks: saveLinks);
  }

  Future<List<Id>> putAllByPlaceNamesHash(List<PlanDraftCache> objects) {
    return putAllByIndex(r'placeNamesHash', objects);
  }

  List<Id> putAllByPlaceNamesHashSync(List<PlanDraftCache> objects,
      {bool saveLinks = true}) {
    return putAllByIndexSync(r'placeNamesHash', objects, saveLinks: saveLinks);
  }
}

extension PlanDraftCacheQueryWhereSort
    on QueryBuilder<PlanDraftCache, PlanDraftCache, QWhere> {
  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }
}

extension PlanDraftCacheQueryWhere
    on QueryBuilder<PlanDraftCache, PlanDraftCache, QWhereClause> {
  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterWhereClause> idEqualTo(
      Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(
        lower: id,
        upper: id,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterWhereClause> idNotEqualTo(
      Id id) {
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

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterWhereClause> idGreaterThan(
      Id id,
      {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterWhereClause> idLessThan(
      Id id,
      {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterWhereClause> idBetween(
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

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterWhereClause>
      placeNamesHashEqualTo(String placeNamesHash) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'placeNamesHash',
        value: [placeNamesHash],
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterWhereClause>
      placeNamesHashNotEqualTo(String placeNamesHash) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'placeNamesHash',
              lower: [],
              upper: [placeNamesHash],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'placeNamesHash',
              lower: [placeNamesHash],
              includeLower: false,
              upper: [],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'placeNamesHash',
              lower: [placeNamesHash],
              includeLower: false,
              upper: [],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'placeNamesHash',
              lower: [],
              upper: [placeNamesHash],
              includeUpper: false,
            ));
      }
    });
  }
}

extension PlanDraftCacheQueryFilter
    on QueryBuilder<PlanDraftCache, PlanDraftCache, QFilterCondition> {
  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      cachedAtEqualTo(DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'cachedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      cachedAtGreaterThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'cachedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      cachedAtLessThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'cachedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      cachedAtBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'cachedAt',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      daysEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'days',
        value: value,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      daysGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'days',
        value: value,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      daysLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'days',
        value: value,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      daysBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'days',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition> idEqualTo(
      Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      idGreaterThan(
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

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      idLessThan(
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

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition> idBetween(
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

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      placeNamesEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'placeNames',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      placeNamesGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'placeNames',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      placeNamesLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'placeNames',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      placeNamesBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'placeNames',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      placeNamesStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'placeNames',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      placeNamesEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'placeNames',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      placeNamesContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'placeNames',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      placeNamesMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'placeNames',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      placeNamesIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'placeNames',
        value: '',
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      placeNamesIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'placeNames',
        value: '',
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      placeNamesHashEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'placeNamesHash',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      placeNamesHashGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'placeNamesHash',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      placeNamesHashLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'placeNamesHash',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      placeNamesHashBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'placeNamesHash',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      placeNamesHashStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'placeNamesHash',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      placeNamesHashEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'placeNamesHash',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      placeNamesHashContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'placeNamesHash',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      placeNamesHashMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'placeNamesHash',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      placeNamesHashIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'placeNamesHash',
        value: '',
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      placeNamesHashIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'placeNamesHash',
        value: '',
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      vroomResponseJsonEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'vroomResponseJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      vroomResponseJsonGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'vroomResponseJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      vroomResponseJsonLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'vroomResponseJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      vroomResponseJsonBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'vroomResponseJson',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      vroomResponseJsonStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'vroomResponseJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      vroomResponseJsonEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'vroomResponseJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      vroomResponseJsonContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'vroomResponseJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      vroomResponseJsonMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'vroomResponseJson',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      vroomResponseJsonIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'vroomResponseJson',
        value: '',
      ));
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterFilterCondition>
      vroomResponseJsonIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'vroomResponseJson',
        value: '',
      ));
    });
  }
}

extension PlanDraftCacheQueryObject
    on QueryBuilder<PlanDraftCache, PlanDraftCache, QFilterCondition> {}

extension PlanDraftCacheQueryLinks
    on QueryBuilder<PlanDraftCache, PlanDraftCache, QFilterCondition> {}

extension PlanDraftCacheQuerySortBy
    on QueryBuilder<PlanDraftCache, PlanDraftCache, QSortBy> {
  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterSortBy> sortByCachedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cachedAt', Sort.asc);
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterSortBy>
      sortByCachedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cachedAt', Sort.desc);
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterSortBy> sortByDays() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'days', Sort.asc);
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterSortBy> sortByDaysDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'days', Sort.desc);
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterSortBy>
      sortByPlaceNames() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'placeNames', Sort.asc);
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterSortBy>
      sortByPlaceNamesDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'placeNames', Sort.desc);
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterSortBy>
      sortByPlaceNamesHash() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'placeNamesHash', Sort.asc);
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterSortBy>
      sortByPlaceNamesHashDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'placeNamesHash', Sort.desc);
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterSortBy>
      sortByVroomResponseJson() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'vroomResponseJson', Sort.asc);
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterSortBy>
      sortByVroomResponseJsonDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'vroomResponseJson', Sort.desc);
    });
  }
}

extension PlanDraftCacheQuerySortThenBy
    on QueryBuilder<PlanDraftCache, PlanDraftCache, QSortThenBy> {
  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterSortBy> thenByCachedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cachedAt', Sort.asc);
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterSortBy>
      thenByCachedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cachedAt', Sort.desc);
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterSortBy> thenByDays() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'days', Sort.asc);
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterSortBy> thenByDaysDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'days', Sort.desc);
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterSortBy> thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterSortBy> thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterSortBy>
      thenByPlaceNames() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'placeNames', Sort.asc);
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterSortBy>
      thenByPlaceNamesDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'placeNames', Sort.desc);
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterSortBy>
      thenByPlaceNamesHash() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'placeNamesHash', Sort.asc);
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterSortBy>
      thenByPlaceNamesHashDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'placeNamesHash', Sort.desc);
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterSortBy>
      thenByVroomResponseJson() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'vroomResponseJson', Sort.asc);
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QAfterSortBy>
      thenByVroomResponseJsonDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'vroomResponseJson', Sort.desc);
    });
  }
}

extension PlanDraftCacheQueryWhereDistinct
    on QueryBuilder<PlanDraftCache, PlanDraftCache, QDistinct> {
  QueryBuilder<PlanDraftCache, PlanDraftCache, QDistinct> distinctByCachedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'cachedAt');
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QDistinct> distinctByDays() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'days');
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QDistinct> distinctByPlaceNames(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'placeNames', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QDistinct>
      distinctByPlaceNamesHash({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'placeNamesHash',
          caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<PlanDraftCache, PlanDraftCache, QDistinct>
      distinctByVroomResponseJson({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'vroomResponseJson',
          caseSensitive: caseSensitive);
    });
  }
}

extension PlanDraftCacheQueryProperty
    on QueryBuilder<PlanDraftCache, PlanDraftCache, QQueryProperty> {
  QueryBuilder<PlanDraftCache, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<PlanDraftCache, DateTime, QQueryOperations> cachedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'cachedAt');
    });
  }

  QueryBuilder<PlanDraftCache, int, QQueryOperations> daysProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'days');
    });
  }

  QueryBuilder<PlanDraftCache, String, QQueryOperations> placeNamesProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'placeNames');
    });
  }

  QueryBuilder<PlanDraftCache, String, QQueryOperations>
      placeNamesHashProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'placeNamesHash');
    });
  }

  QueryBuilder<PlanDraftCache, String, QQueryOperations>
      vroomResponseJsonProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'vroomResponseJson');
    });
  }
}
