import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uts_room_booking/data/cache/app_cache.dart';
import 'package:uts_room_booking/data/cache/cache_context.dart';
import 'package:uts_room_booking/data/cache/cached_repositories.dart';
import 'package:uts_room_booking/data/models/room_report.dart';
import 'package:uts_room_booking/data/repositories/report_repository.dart';
import 'package:uts_room_booking/features/connectivity/connectivity_cubit.dart';

class ReportsFake implements ReportRepository {
  List<RoomReport> rows = [];
  @override
  Future<List<RoomReport>> listMyReports() async => rows;
  @override
  Future<RoomReport?> getReport(String id) async => rows.where((r) => r.id == id).firstOrNull;
  @override
  Future<RoomReport> createReport({
    required String roomId,
    required String category,
    required String description,
    String? imagePath,
    String? reportId,
  }) async => throw UnimplementedError();
  @override
  Future<RoomReport> uploadImage(String id, ReportImage image) async => throw UnimplementedError();
}

void main() {
  sqfliteFfiInit();
  late Directory dir;
  late AppCache cache;
  late ConnectivityCubit connectivity;
  late CacheContext context;
  var online = true;
  const user = 'report-user';
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('report-cache');
    cache = AppCache(factory: databaseFactoryFfi, databasePath: '${dir.path}/cache.db');
    connectivity = ConnectivityCubit(
      probe: () async => online,
      changes: const Stream<List<ConnectivityResult>>.empty(),
    );
    await connectivity.check();
    context = CacheContext(cache, connectivity, () => user);
  });
  tearDown(() async {
    await context.close();
    await connectivity.close();
    await cache.close();
    await dir.delete(recursive: true);
  });
  test('category is shown for both new reports and older prefixed descriptions', () {
    RoomReport report(String description, String? category) => RoomReport(
      id: 'id',
      userId: user,
      roomId: 'R001',
      roomName: 'Lecture Hall',
      category: category,
      description: description,
      status: 'open',
      createdAt: DateTime.utc(2026),
    );
    final current = report('Broken light fixture', 'Lighting');
    expect((current.displayCategory, current.displayDescription), ('Lighting', 'Broken light fixture'));
    final legacy = report('Category: Lighting\n\nBroken light fixture', 'General');
    expect((legacy.displayCategory, legacy.displayDescription), ('Lighting', 'Broken light fixture'));
  });
  test('my reports are cached for offline viewing and cleared on logout', () async {
    final item = RoomReport(
      id: 'id1',
      userId: user,
      roomId: 'R001',
      roomName: 'Lecture Hall',
      category: 'Lighting',
      description: 'Broken light fixture',
      status: 'in_progress',
      createdAt: DateTime.utc(2026),
    );
    final remote = ReportsFake()..rows = [item];
    final repository = CachedReportRepository(remote, context);
    expect((await repository.listMyReports()).single.status, 'in_progress');
    online = false;
    await connectivity.check();
    remote.rows = [];
    expect((await repository.listMyReports()).single.roomName, 'Lecture Hall');
    expect((await repository.listMyReports()).single.category, 'Lighting');
    await context.clear();
    expect(await cache.read('reports', user), isEmpty);
  });
}
