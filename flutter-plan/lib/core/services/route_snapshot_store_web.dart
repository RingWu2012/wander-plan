import 'dart:typed_data';

class RouteSnapshotStore {
  RouteSnapshotStore._();

  static final RouteSnapshotStore instance = RouteSnapshotStore._();

  Future<Uint8List?> load(String? path) async => null;

  Future<String?> save({
    required int planId,
    required String planTitle,
    required Uint8List bytes,
  }) async =>
      null;
}
