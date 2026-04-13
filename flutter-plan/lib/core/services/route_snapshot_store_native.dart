import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

class RouteSnapshotStore {
  RouteSnapshotStore._();

  static final RouteSnapshotStore instance = RouteSnapshotStore._();

  Future<Uint8List?> load(String? path) async {
    final normalized = path?.trim();
    if (normalized == null || normalized.isEmpty) return null;
    final file = File(normalized);
    if (!await file.exists()) return null;
    return file.readAsBytes();
  }

  Future<String?> save({
    required int planId,
    required String planTitle,
    required Uint8List bytes,
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final snapshotDir = Directory('${dir.path}/plan_snapshots');
    if (!await snapshotDir.exists()) {
      await snapshotDir.create(recursive: true);
    }
    final file = File(
      '${snapshotDir.path}/plan_${planId}_${_sanitizeFileName(planTitle)}.png',
    );
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  String _sanitizeFileName(String input) {
    final normalized = input.trim().replaceAll(RegExp(r'\s+'), '_');
    final safe =
        normalized.replaceAll(RegExp(r'[^A-Za-z0-9_\-\u4e00-\u9fa5]'), '');
    if (safe.isEmpty) return 'snapshot';
    return safe.length <= 24 ? safe : safe.substring(0, 24);
  }
}
