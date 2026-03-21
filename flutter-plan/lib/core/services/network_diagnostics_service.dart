import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/app_env.dart';
import '../config/map_config.dart';

class NetworkDiagnosticsService {
  NetworkDiagnosticsService._();
  static final NetworkDiagnosticsService instance =
      NetworkDiagnosticsService._();

  bool _hasStartedProbe = false;

  void logStartupConfig() {
    debugPrint('[NetworkDiagnostics] API_BASE_URL=${AppEnv.apiBaseUrl}');
    debugPrint('[NetworkDiagnostics] GEO_BASE_URL=${AppEnv.geoSearchBaseUrl}');
    debugPrint(
      '[NetworkDiagnostics] POCKETBASE_BASE_URL=${AppEnv.pocketBaseUrl}',
    );
    debugPrint('[NetworkDiagnostics] MAP_BASE_HOST=${AppEnv.mapBaseHost}');
    debugPrint('[NetworkDiagnostics] PMTILES_HOST=${AppEnv.pmtilesHost}');
    debugPrint(
      '[NetworkDiagnostics] PMTILES_HTTP_URL=${MapConfig.pmtilesHttpUrl}',
    );
  }

  void probeInBackground() {
    if (_hasStartedProbe) return;
    _hasStartedProbe = true;
    unawaited(_runProbes());
  }

  Future<void> _runProbes() async {
    await Future.wait(<Future<void>>[
      _probeGet('api', AppEnv.apiBaseUrl),
      _probeGet('geo', AppEnv.geoSearchBaseUrl),
      _probeGet('pocketbase', AppEnv.pocketBaseUrl),
      _probeHead('pmtiles', MapConfig.pmtilesHttpUrl),
    ]);
  }

  Future<void> _probeGet(String name, String rawUrl) async {
    await _probe(
      name,
      rawUrl,
      request: (client, uri) => client.get(
        uri,
        headers: const <String, String>{
          'Accept': '*/*',
        },
      ).timeout(const Duration(seconds: 6)),
    );
  }

  Future<void> _probeHead(String name, String rawUrl) async {
    await _probe(
      name,
      rawUrl,
      request: (client, uri) => client.head(
        uri,
        headers: const <String, String>{
          'Accept': '*/*',
        },
      ).timeout(const Duration(seconds: 6)),
    );
  }

  Future<void> _probe(
    String name,
    String rawUrl, {
    required Future<http.Response> Function(http.Client client, Uri uri)
        request,
  }) async {
    final client = http.Client();
    try {
      final uri = Uri.parse(rawUrl);
      final response = await request(client, uri);
      debugPrint(
        '[NetworkDiagnostics] probe $name reachable status=${response.statusCode} url=$rawUrl',
      );
    } catch (e) {
      debugPrint(
        '[NetworkDiagnostics] probe $name failed url=$rawUrl error=$e',
      );
    } finally {
      client.close();
    }
  }
}
