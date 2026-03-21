// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'geo_search_cache.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetGeoSearchCacheCollection on Isar {
  IsarCollection<GeoSearchCache> get geoSearchCaches => this.collection();
}

const GeoSearchCacheSchema = CollectionSchema(
  name: r'GeoSearchCache',
  id: -3959765597082040137,
  properties: {
    r'cachedAt': PropertySchema(
      id: 0,
      name: r'cachedAt',
      type: IsarType.dateTime,
    ),
    r'candidateCount': PropertySchema(
      id: 1,
      name: r'candidateCount',
      type: IsarType.long,
    ),
    r'candidatesJson': PropertySchema(
      id: 2,
      name: r'candidatesJson',
      type: IsarType.string,
    ),
    r'keyword': PropertySchema(
      id: 3,
      name: r'keyword',
      type: IsarType.string,
    )
  },
  estimateSize: _geoSearchCacheEstimateSize,
  serialize: _geoSearchCacheSerialize,
  deserialize: _geoSearchCacheDeserialize,
  deserializeProp: _geoSearchCacheDeserializeProp,
  idName: r'id',
  indexes: {
    r'keyword': IndexSchema(
      id: 5840366397742622134,
      name: r'keyword',
      unique: true,
      replace: true,
      properties: [
        IndexPropertySchema(
          name: r'keyword',
          type: IndexType.hash,
          caseSensitive: true,
        )
      ],
    ),
    r'candidateCount': IndexSchema(
      id: 28498245868836527,
      name: r'candidateCount',
      unique: false,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'candidateCount',
          type: IndexType.value,
          caseSensitive: false,
        )
      ],
    )
  },
  links: {},
  embeddedSchemas: {},
  getId: _geoSearchCacheGetId,
  getLinks: _geoSearchCacheGetLinks,
  attach: _geoSearchCacheAttach,
  version: '3.1.0+1',
);

int _geoSearchCacheEstimateSize(
  GeoSearchCache object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.candidatesJson.length * 3;
  bytesCount += 3 + object.keyword.length * 3;
  return bytesCount;
}

void _geoSearchCacheSerialize(
  GeoSearchCache object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeDateTime(offsets[0], object.cachedAt);
  writer.writeLong(offsets[1], object.candidateCount);
  writer.writeString(offsets[2], object.candidatesJson);
  writer.writeString(offsets[3], object.keyword);
}

GeoSearchCache _geoSearchCacheDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = GeoSearchCache();
  object.cachedAt = reader.readDateTime(offsets[0]);
  object.candidateCount = reader.readLong(offsets[1]);
  object.candidatesJson = reader.readString(offsets[2]);
  object.id = id;
  object.keyword = reader.readString(offsets[3]);
  return object;
}

P _geoSearchCacheDeserializeProp<P>(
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
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _geoSearchCacheGetId(GeoSearchCache object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _geoSearchCacheGetLinks(GeoSearchCache object) {
  return [];
}

void _geoSearchCacheAttach(
    IsarCollection<dynamic> col, Id id, GeoSearchCache object) {
  object.id = id;
}

extension GeoSearchCacheByIndex on IsarCollection<GeoSearchCache> {
  Future<GeoSearchCache?> getByKeyword(String keyword) {
    return getByIndex(r'keyword', [keyword]);
  }

  GeoSearchCache? getByKeywordSync(String keyword) {
    return getByIndexSync(r'keyword', [keyword]);
  }

  Future<bool> deleteByKeyword(String keyword) {
    return deleteByIndex(r'keyword', [keyword]);
  }

  bool deleteByKeywordSync(String keyword) {
    return deleteByIndexSync(r'keyword', [keyword]);
  }

  Future<List<GeoSearchCache?>> getAllByKeyword(List<String> keywordValues) {
    final values = keywordValues.map((e) => [e]).toList();
    return getAllByIndex(r'keyword', values);
  }

  List<GeoSearchCache?> getAllByKeywordSync(List<String> keywordValues) {
    final values = keywordValues.map((e) => [e]).toList();
    return getAllByIndexSync(r'keyword', values);
  }

  Future<int> deleteAllByKeyword(List<String> keywordValues) {
    final values = keywordValues.map((e) => [e]).toList();
    return deleteAllByIndex(r'keyword', values);
  }

  int deleteAllByKeywordSync(List<String> keywordValues) {
    final values = keywordValues.map((e) => [e]).toList();
    return deleteAllByIndexSync(r'keyword', values);
  }

  Future<Id> putByKeyword(GeoSearchCache object) {
    return putByIndex(r'keyword', object);
  }

  Id putByKeywordSync(GeoSearchCache object, {bool saveLinks = true}) {
    return putByIndexSync(r'keyword', object, saveLinks: saveLinks);
  }

  Future<List<Id>> putAllByKeyword(List<GeoSearchCache> objects) {
    return putAllByIndex(r'keyword', objects);
  }

  List<Id> putAllByKeywordSync(List<GeoSearchCache> objects,
      {bool saveLinks = true}) {
    return putAllByIndexSync(r'keyword', objects, saveLinks: saveLinks);
  }
}

extension GeoSearchCacheQueryWhereSort
    on QueryBuilder<GeoSearchCache, GeoSearchCache, QWhere> {
  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterWhere>
      anyCandidateCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'candidateCount'),
      );
    });
  }
}

extension GeoSearchCacheQueryWhere
    on QueryBuilder<GeoSearchCache, GeoSearchCache, QWhereClause> {
  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterWhereClause> idEqualTo(
      Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(
        lower: id,
        upper: id,
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterWhereClause> idNotEqualTo(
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

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterWhereClause> idGreaterThan(
      Id id,
      {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterWhereClause> idLessThan(
      Id id,
      {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterWhereClause> idBetween(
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

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterWhereClause>
      keywordEqualTo(String keyword) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'keyword',
        value: [keyword],
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterWhereClause>
      keywordNotEqualTo(String keyword) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'keyword',
              lower: [],
              upper: [keyword],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'keyword',
              lower: [keyword],
              includeLower: false,
              upper: [],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'keyword',
              lower: [keyword],
              includeLower: false,
              upper: [],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'keyword',
              lower: [],
              upper: [keyword],
              includeUpper: false,
            ));
      }
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterWhereClause>
      candidateCountEqualTo(int candidateCount) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'candidateCount',
        value: [candidateCount],
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterWhereClause>
      candidateCountNotEqualTo(int candidateCount) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'candidateCount',
              lower: [],
              upper: [candidateCount],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'candidateCount',
              lower: [candidateCount],
              includeLower: false,
              upper: [],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'candidateCount',
              lower: [candidateCount],
              includeLower: false,
              upper: [],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'candidateCount',
              lower: [],
              upper: [candidateCount],
              includeUpper: false,
            ));
      }
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterWhereClause>
      candidateCountGreaterThan(
    int candidateCount, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'candidateCount',
        lower: [candidateCount],
        includeLower: include,
        upper: [],
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterWhereClause>
      candidateCountLessThan(
    int candidateCount, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'candidateCount',
        lower: [],
        upper: [candidateCount],
        includeUpper: include,
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterWhereClause>
      candidateCountBetween(
    int lowerCandidateCount,
    int upperCandidateCount, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'candidateCount',
        lower: [lowerCandidateCount],
        includeLower: includeLower,
        upper: [upperCandidateCount],
        includeUpper: includeUpper,
      ));
    });
  }
}

extension GeoSearchCacheQueryFilter
    on QueryBuilder<GeoSearchCache, GeoSearchCache, QFilterCondition> {
  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
      cachedAtEqualTo(DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'cachedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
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

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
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

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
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

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
      candidateCountEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'candidateCount',
        value: value,
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
      candidateCountGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'candidateCount',
        value: value,
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
      candidateCountLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'candidateCount',
        value: value,
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
      candidateCountBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'candidateCount',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
      candidatesJsonEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'candidatesJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
      candidatesJsonGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'candidatesJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
      candidatesJsonLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'candidatesJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
      candidatesJsonBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'candidatesJson',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
      candidatesJsonStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'candidatesJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
      candidatesJsonEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'candidatesJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
      candidatesJsonContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'candidatesJson',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
      candidatesJsonMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'candidatesJson',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
      candidatesJsonIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'candidatesJson',
        value: '',
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
      candidatesJsonIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'candidatesJson',
        value: '',
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition> idEqualTo(
      Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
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

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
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

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition> idBetween(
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

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
      keywordEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'keyword',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
      keywordGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'keyword',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
      keywordLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'keyword',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
      keywordBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'keyword',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
      keywordStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'keyword',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
      keywordEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'keyword',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
      keywordContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'keyword',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
      keywordMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'keyword',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
      keywordIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'keyword',
        value: '',
      ));
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterFilterCondition>
      keywordIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'keyword',
        value: '',
      ));
    });
  }
}

extension GeoSearchCacheQueryObject
    on QueryBuilder<GeoSearchCache, GeoSearchCache, QFilterCondition> {}

extension GeoSearchCacheQueryLinks
    on QueryBuilder<GeoSearchCache, GeoSearchCache, QFilterCondition> {}

extension GeoSearchCacheQuerySortBy
    on QueryBuilder<GeoSearchCache, GeoSearchCache, QSortBy> {
  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterSortBy> sortByCachedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cachedAt', Sort.asc);
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterSortBy>
      sortByCachedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cachedAt', Sort.desc);
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterSortBy>
      sortByCandidateCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'candidateCount', Sort.asc);
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterSortBy>
      sortByCandidateCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'candidateCount', Sort.desc);
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterSortBy>
      sortByCandidatesJson() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'candidatesJson', Sort.asc);
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterSortBy>
      sortByCandidatesJsonDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'candidatesJson', Sort.desc);
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterSortBy> sortByKeyword() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'keyword', Sort.asc);
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterSortBy>
      sortByKeywordDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'keyword', Sort.desc);
    });
  }
}

extension GeoSearchCacheQuerySortThenBy
    on QueryBuilder<GeoSearchCache, GeoSearchCache, QSortThenBy> {
  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterSortBy> thenByCachedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cachedAt', Sort.asc);
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterSortBy>
      thenByCachedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'cachedAt', Sort.desc);
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterSortBy>
      thenByCandidateCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'candidateCount', Sort.asc);
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterSortBy>
      thenByCandidateCountDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'candidateCount', Sort.desc);
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterSortBy>
      thenByCandidatesJson() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'candidatesJson', Sort.asc);
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterSortBy>
      thenByCandidatesJsonDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'candidatesJson', Sort.desc);
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterSortBy> thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterSortBy> thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterSortBy> thenByKeyword() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'keyword', Sort.asc);
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QAfterSortBy>
      thenByKeywordDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'keyword', Sort.desc);
    });
  }
}

extension GeoSearchCacheQueryWhereDistinct
    on QueryBuilder<GeoSearchCache, GeoSearchCache, QDistinct> {
  QueryBuilder<GeoSearchCache, GeoSearchCache, QDistinct> distinctByCachedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'cachedAt');
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QDistinct>
      distinctByCandidateCount() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'candidateCount');
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QDistinct>
      distinctByCandidatesJson({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'candidatesJson',
          caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<GeoSearchCache, GeoSearchCache, QDistinct> distinctByKeyword(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'keyword', caseSensitive: caseSensitive);
    });
  }
}

extension GeoSearchCacheQueryProperty
    on QueryBuilder<GeoSearchCache, GeoSearchCache, QQueryProperty> {
  QueryBuilder<GeoSearchCache, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<GeoSearchCache, DateTime, QQueryOperations> cachedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'cachedAt');
    });
  }

  QueryBuilder<GeoSearchCache, int, QQueryOperations> candidateCountProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'candidateCount');
    });
  }

  QueryBuilder<GeoSearchCache, String, QQueryOperations>
      candidatesJsonProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'candidatesJson');
    });
  }

  QueryBuilder<GeoSearchCache, String, QQueryOperations> keywordProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'keyword');
    });
  }
}
