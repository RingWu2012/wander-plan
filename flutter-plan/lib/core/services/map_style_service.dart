import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_env.dart';
import 'pmtiles_cache_service.dart';

const _kLightStyleAsset = 'assets/styles/light_style.json';
const _kDarkStyleAsset = 'assets/styles/dark_style.json';
const _kDefaultGlyphsTemplate =
    'http://100.90.143.70:8081/font/{fontstack}/{range}.pbf';
const _kCjkRegularFont = 'KlokanTech Noto Sans CJK Regular';
const _kCjkBoldFont = 'KlokanTech Noto Sans CJK Bold';

/// 地图样式服务
///
/// 加载 assets 中的 style JSON，并注入运行时配置（host、glyphs、pmtiles source）。
class MapStyleService {
  MapStyleService._();
  static final MapStyleService instance = MapStyleService._();

  String? _cachedLightStyle;
  String? _cachedDarkStyle;
  String? _cachedVectorSourceUrl;

  String get _resolvedHost => AppEnv.mapBaseHost.trim().isEmpty
      ? '100.90.143.70'
      : AppEnv.mapBaseHost.trim();

  String get _resolvedGlyphsUrl =>
      _kDefaultGlyphsTemplate.replaceAll('100.90.143.70', _resolvedHost);

  String get _resolvedLabelLanguage {
    final lang = AppEnv.mapLabelLanguage.trim().toLowerCase();
    if (lang == 'en' || lang == 'local' || lang == 'zh') return lang;
    return 'zh';
  }

  String _buildLabelFieldToken() {
    switch (_resolvedLabelLanguage) {
      case 'en':
        return '{name:en}';
      case 'local':
        return '{name}';
      default:
        return '{name:zh}';
    }
  }

  List<dynamic> _normalizeFilter(List<dynamic> filter) {
    if (filter.isEmpty) return filter;

    final op = filter.first;

    // 兼容 iOS 上 NSPredicate 对 expression function 的限制：
    // ["==", ["get", "class"], "town"] -> ["==", "class", "town"]
    if (op == '==' && filter.length == 3) {
      final left = filter[1];
      if (left is List &&
          left.length == 2 &&
          left[0] == 'get' &&
          left[1] is String) {
        return ['==', left[1], filter[2]];
      }
    }

    // ["match", ["get", "class"], ["a","b"], true, false]
    // -> ["in", "class", "a", "b"]
    if (op == 'match' && filter.length == 5) {
      final input = filter[1];
      final candidates = filter[2];
      final onTrue = filter[3];
      final onFalse = filter[4];

      if (input is List &&
          input.length == 2 &&
          input[0] == 'get' &&
          input[1] is String &&
          candidates is List &&
          onTrue == true &&
          onFalse == false) {
        if (candidates.isEmpty) {
          // Avoid generating invalid "in" expression with missing values.
          // match(x, [], true, false) is always false.
          return ['==', 1, 0];
        }
        return ['in', input[1], ...List<dynamic>.from(candidates)];
      }
    }

    return filter;
  }

  void _normalizeStyleForIOS(Map<String, dynamic> style) {
    final layers = style['layers'];
    if (layers is! List) return;

    for (final layer in layers) {
      if (layer is! Map) continue;
      final filter = layer['filter'];
      if (filter is List) {
        layer['filter'] = _normalizeFilter(List<dynamic>.from(filter));
      }
    }
  }

  bool _isNameTokenField(String value) {
    final text = value.trim();
    return text == '{name}' ||
        text == '{name:zh}' ||
        text == '{name_zh}' ||
        text == '{name:en}' ||
        text == '{name_en}';
  }

  void _injectLocalizedLabelFields(Map<String, dynamic> style) {
    final layers = style['layers'];
    if (layers is! List) return;

    final token = _buildLabelFieldToken();
    for (final layer in layers) {
      if (layer is! Map) continue;
      final layout = layer['layout'];
      if (layout is! Map) continue;
      final textField = layout['text-field'];
      if (textField is String && _isNameTokenField(textField)) {
        // iOS compatibility: avoid complex NSExpression functions in text-field.
        layout['text-field'] = token;
      }
    }
  }

  void _injectCjkTextFonts(Map<String, dynamic> style) {
    final layers = style['layers'];
    if (layers is! List) return;

    for (final layer in layers) {
      if (layer is! Map) continue;
      final layout = layer['layout'];
      if (layout is! Map) continue;
      final textFont = layout['text-font'];
      if (textFont is! List || textFont.isEmpty) continue;

      final first = textFont.first;
      if (first is! String) continue;
      final lower = first.toLowerCase();
      layout['text-font'] = <dynamic>[
        lower.contains('bold') ? _kCjkBoldFont : _kCjkRegularFont,
      ];
    }
  }

  void _injectVectorSourceUrl(
    Map<String, dynamic> style,
    String sourceUrl,
  ) {
    final sources = style['sources'];
    if (sources is! Map<String, dynamic>) return;

    for (final entry in sources.entries) {
      final src = entry.value;
      if (src is! Map<String, dynamic>) continue;
      if (src['type'] != 'vector') continue;

      // 所有 vector source 统一走可访问的 PMTiles 源，避免再依赖
      // openmaptiles:2323 这类单独的远程瓦片服务。
      src['type'] = 'vector';
      src['url'] = sourceUrl;
      src.remove('tiles');
    }
  }

  /// 将 style JSON 中硬编码地址替换为当前配置，补齐 glyphs，
  /// 并注入 PMTiles source URL。
  Future<String> _applyRuntimeConfig(
    String raw, {
    required String sourceUrl,
  }) async {
    final replaced = raw.replaceAll('100.90.143.70', _resolvedHost);
    try {
      final parsed = jsonDecode(replaced);
      if (parsed is! Map<String, dynamic>) return replaced;

      // Always enforce runtime glyph endpoint to avoid stale/broken style glyphs.
      parsed['glyphs'] = _resolvedGlyphsUrl;

      _injectVectorSourceUrl(parsed, sourceUrl);
      _injectLocalizedLabelFields(parsed);
      _injectCjkTextFonts(parsed);
      _normalizeStyleForIOS(parsed);

      return jsonEncode(parsed);
    } catch (_) {
      return replaced;
    }
  }

  /// 返回 style JSON 字符串，[isDark] 决定明亮或暗黑主题。
  Future<String> getStyle({required bool isDark}) async {
    final sourceUrl = await PmtilesCacheService.instance.getSourceUrl();
    final sourceChanged = _cachedVectorSourceUrl != sourceUrl;

    if (sourceChanged) {
      _cachedLightStyle = null;
      _cachedDarkStyle = null;
      _cachedVectorSourceUrl = sourceUrl;
    }

    if (isDark) {
      if (_cachedDarkStyle != null) return _cachedDarkStyle!;
      _cachedDarkStyle = await _applyRuntimeConfig(
        await rootBundle.loadString(_kDarkStyleAsset),
        sourceUrl: sourceUrl,
      );
      return _cachedDarkStyle!;
    }

    if (_cachedLightStyle != null) return _cachedLightStyle!;
    _cachedLightStyle = await _applyRuntimeConfig(
      await rootBundle.loadString(_kLightStyleAsset),
      sourceUrl: sourceUrl,
    );
    return _cachedLightStyle!;
  }

  /// 清除缓存（主题热更新时调用）。
  void invalidate() {
    _cachedLightStyle = null;
    _cachedDarkStyle = null;
    _cachedVectorSourceUrl = null;
  }
}

// ── Riverpod Providers ───────────────────────────────────────

final mapStyleServiceProvider = Provider<MapStyleService>(
  (_) => MapStyleService.instance,
);

/// 解析后的 map style JSON 字符串（含 pmtiles source 注入）
///
/// 依赖 [mapStyleDarknessProvider]，主题切换时自动重新计算。
final mapStyleStringProvider =
    FutureProvider.family<String, bool>((ref, isDark) async {
  final service = ref.read(mapStyleServiceProvider);
  return service.getStyle(isDark: isDark);
});
