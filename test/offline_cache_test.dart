import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uts_room_booking/data/cache/app_cache.dart';
import 'package:uts_room_booking/data/cache/cache_context.dart';
import 'package:uts_room_booking/data/cache/cached_repositories.dart';
import 'package:uts_room_booking/data/models/app_notification.dart';
import 'package:uts_room_booking/data/models/booking.dart';
import 'package:uts_room_booking/data/models/room_model.dart';
import 'package:uts_room_booking/data/repositories/auth_repository.dart';
import 'package:uts_room_booking/data/repositories/booking_repository.dart';
import 'package:uts_room_booking/data/repositories/notification_repository.dart';
import 'package:uts_room_booking/data/repositories/room_repository.dart';
import 'package:uts_room_booking/features/connectivity/connectivity_cubit.dart';

class FakeRooms implements RoomRepository {
  @override
  Future<Map<String, List<(int, int)>>> getRoomsBusyToday(List<String> roomIds) async {
    if (fail) throw Exception('network');
    return {for (final id in roomIds) id: []};
  }

  List<RoomModel> items = [];
  bool fail = false;
  @override
  Future<List<RoomModel>> listRooms(RoomFilter filter) async {
    if (fail) throw Exception('network');
    return items;
  }

  @override
  Future<RoomModel?> getRoom(String id) async => items.first;
  @override
  Future<List<BusySlot>> getBusySlots(String id, DateTime from, DateTime to) async => [];
  @override
  Future<Set<String>> getAvailableRoomIds(DateTime from, DateTime to) async => {};
}

class FakeBookings implements BookingRepository {
  List<Booking> items = [];
  @override
  Future<List<Booking>> listMyBookings() async => items;
  @override
  Stream<List<Booking>> watchMyBookings() => Stream.value(items);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeNotifications implements NotificationRepository {
  List<AppNotification> items = [];
  @override
  Future<List<AppNotification>> listMyNotifications() async => items;
  @override
  Stream<List<AppNotification>> watchMyNotifications() => Stream.value(items);
  @override
  Stream<AppNotification> get newNotifications => const Stream.empty();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeAuth implements AuthRepository {
  UserProfile? profile;
  bool loggedOut = false;
  @override
  Future<UserProfile?> loadProfile() async => profile;
  @override
  Future<void> logout() async {
    loggedOut = true;
  }

  @override
  Stream<void> get authChanges => const Stream.empty();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  sqfliteFfiInit();
  late Directory dir;
  late AppCache cache;
  late ConnectivityCubit connectivity;
  late CacheContext context;
  var reachable = true;
  var user = 'user-a';
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('uts-cache-test');
    cache = AppCache(factory: databaseFactoryFfi, databasePath: '${dir.path}/cache.db');
    reachable = true;
    user = 'user-a';
    connectivity = ConnectivityCubit(
      probe: () async => reachable,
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

  test('database inserts, reads, replaces and clears user snapshots', () async {
    await cache.replace('rooms', user, [
      {'id': 'R1', 'name': 'one'},
    ]);
    expect((await cache.read('rooms', user)).single['name'], 'one');
    await cache.replace('rooms', user, [
      {'id': 'R2', 'name': 'two'},
    ]);
    expect((await cache.read('rooms', user)).single['id'], 'R2');
    expect(await cache.lastSynced(user), isNotNull);
    await cache.clear();
    expect(await cache.read('rooms', user), isEmpty);
  });

  test('version one database migrates without losing rooms', () async {
    final old = await databaseFactoryFfi.openDatabase(
      '${dir.path}/old.db',
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          for (final kind in AppCache.kinds) {
            await db.execute(
              'CREATE TABLE $kind (user_id TEXT NOT NULL, item_id TEXT NOT NULL, payload TEXT NOT NULL, PRIMARY KEY (user_id, item_id))',
            );
          }
          await db.insert('rooms', {'user_id': user, 'item_id': 'R1', 'payload': '{"id":"R1"}'});
        },
      ),
    );
    await old.close();
    final migrated = AppCache(factory: databaseFactoryFfi, databasePath: '${dir.path}/old.db');
    expect((await migrated.read('rooms', user)).single['id'], 'R1');
    await migrated.ensureUser(user);
    await migrated.close();
  });

  test('room cache returns saved data offline, refreshes online and marks stale on failure', () async {
    final remote = FakeRooms();
    final first = RoomModel(
      id: 'R1',
      name: 'First',
      buildingId: 'B1',
      building: 'Main',
      type: 'lecture',
      capacity: 10,
      facilities: const ['WiFi'],
      isActive: true,
      latitude: 1.2,
    );
    remote.items = [first];
    final repo = CachedRoomRepository(remote, context);
    expect((await repo.listRooms(const RoomFilter())).single, first);
    reachable = false;
    await connectivity.check();
    remote.items = [];
    expect((await repo.getRoom('R1'))?.facilities, ['WiFi']);
    expect(() => repo.getAvailableRoomIds(DateTime.now(), DateTime.now()), throwsA(isA<NeedsInternetException>()));
    reachable = true;
    await connectivity.check();
    remote.fail = true;
    expect((await repo.listRooms(const RoomFilter())).single.id, 'R1');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(context.stale, true);
  });

  test('cached rooms emit old snapshot then replace it with fresh server data', () async {
    final remote = FakeRooms();
    final oldRoom = RoomModel(
      id: 'R1',
      name: 'Old',
      buildingId: 'B',
      building: 'Main',
      type: 'lecture',
      capacity: 10,
      facilities: const [],
      isActive: true,
    );
    final newRoom = RoomModel(
      id: 'R1',
      name: 'New',
      buildingId: 'B',
      building: 'Main',
      type: 'lecture',
      capacity: 10,
      facilities: const [],
      isActive: true,
    );
    remote.items = [oldRoom];
    final repo = CachedRoomRepository(remote, context);
    await repo.listRooms(const RoomFilter());
    remote.items = [newRoom];
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect((await repo.listRooms(const RoomFilter())).single.name, 'Old');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect((await repo.listRooms(const RoomFilter())).single.name, 'Old');
    reachable = false;
    await connectivity.check();
    reachable = true;
    await connectivity.check();
    await repo.listRooms(const RoomFilter());
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect((await repo.listRooms(const RoomFilter())).single.name, 'New');
  });

  test('bookings, notifications and profile remain readable offline; writes are blocked', () async {
    final booking = Booking(
      id: 'one',
      userId: user,
      roomId: 'R1',
      roomName: 'Room',
      building: 'Main',
      start: DateTime.now(),
      end: DateTime.now().add(const Duration(hours: 1)),
      purpose: 'Study',
      attendees: 2,
      status: 'approved',
      qrToken: 'qr',
      createdAt: DateTime.now(),
      documents: const [BookingDocument(id: 'd', bookingId: 'one', filePath: 'path', fileName: 'doc.pdf', size: 4)],
    );
    final notification = AppNotification(
      id: 'n',
      userId: user,
      title: 'Approved',
      body: 'Done',
      type: 'booking_status',
      createdAt: DateTime.now(),
      isRead: false,
    );
    final profile = UserProfile(
      id: user,
      email: 'a@b.com',
      fullName: 'A',
      studentStaffId: '123',
      role: 'student',
      isActive: true,
    );
    final bookingRemote = FakeBookings()..items = [booking];
    final notificationRemote = FakeNotifications()..items = [notification];
    final authRemote = FakeAuth()..profile = profile;
    final bookings = CachedBookingRepository(bookingRemote, context);
    final notifications = CachedNotificationRepository(notificationRemote, context);
    final auth = CachedAuthRepository(authRemote, context);
    await bookings.listMyBookings();
    await notifications.listMyNotifications();
    await auth.loadProfile();
    reachable = false;
    await connectivity.check();
    expect((await bookings.getBooking('one'))?.documents.single.fileName, 'doc.pdf');
    expect((await bookings.getBooking('one'))?.qrToken, 'qr');
    expect(await notifications.unreadCount(), 1);
    expect((await auth.loadProfile())?.fullName, 'A');
    await expectLater(notifications.markRead('n'), throwsA(isA<OfflineActionException>()));
    await expectLater(bookings.cancel('one'), throwsA(isA<OfflineActionException>()));
    await auth.logout();
    expect(await cache.read('bookings', user), isEmpty);
    expect(authRemote.loggedOut, true);
  });

  test('different signed-in user clears persisted cache', () async {
    await cache.ensureUser(user);
    await cache.replace('rooms', user, [
      {'id': 'R1'},
    ]);
    user = 'user-b';
    await context.owner();
    expect(await cache.read('rooms', 'user-a'), isEmpty);
  });

  test('connectivity cubit checks reachability and responds to network changes', () async {
    final changes = StreamController<List<ConnectivityResult>>();
    var up = true;
    final cubit = ConnectivityCubit(probe: () async => up, changes: changes.stream);
    await cubit.check();
    expect(cubit.state, Reachability.online);
    up = false;
    changes.add([ConnectivityResult.wifi]);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(cubit.state, Reachability.offline);
    await cubit.close();
    await changes.close();
  });
  test('losing network immediately overrides an in-flight successful probe', () async {
    final changes = StreamController<List<ConnectivityResult>>(sync: true);
    final probe = Completer<bool>();
    final cubit = ConnectivityCubit(probe: () => probe.future, changes: changes.stream);
    changes.add([ConnectivityResult.none]);
    expect(cubit.state, Reachability.offline);
    probe.complete(true);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state, Reachability.offline);
    await cubit.close();
    await changes.close();
  });

  test('reachability is rechecked even when Wi-Fi does not change', () async {
    var reachable = true;
    final cubit = ConnectivityCubit(
      probe: () async => reachable,
      changes: const Stream.empty(),
      pollInterval: const Duration(milliseconds: 20),
    );
    await cubit.check();
    expect(cubit.state, Reachability.online);
    reachable = false;
    await cubit.stream.firstWhere((state) => state == Reachability.offline).timeout(const Duration(seconds: 1));
    expect(cubit.state, Reachability.offline);
    await cubit.close();
  });
}
