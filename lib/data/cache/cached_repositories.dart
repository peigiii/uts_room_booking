import '../models/app_notification.dart';
import '../models/booking.dart';
import '../models/room_model.dart';
import '../models/room_report.dart';
import '../repositories/report_repository.dart';
import '../repositories/auth_repository.dart';
import '../repositories/booking_repository.dart';
import '../repositories/notification_repository.dart';
import '../repositories/room_repository.dart';
import '../../features/connectivity/connectivity_cubit.dart';
import 'cache_context.dart';
import 'cache_json.dart';

class CachedRoomRepository implements RoomRepository {
  CachedRoomRepository(this.remote, this.context);
  final RoomRepository remote;
  final CacheContext context;
  @override
  Future<Map<String, List<(int, int)>>> getRoomsBusyToday(List<String> roomIds) {
    context.requireAvailability();
    return remote.getRoomsBusyToday(roomIds);
  }

  Future<List<RoomModel>> _all() =>
      context.list('rooms', () => remote.listRooms(const RoomFilter()), RoomModel.fromJson, roomJson);
  @override
  Future<List<RoomModel>> listRooms(RoomFilter filter) async {
    final rooms = await _all();
    final search = filter.search.trim().toLowerCase();
    return rooms
        .where(
          (r) =>
              (search.isEmpty ||
                  r.name.toLowerCase().contains(search) ||
                  r.building.toLowerCase().contains(search) ||
                  r.facilities.any((f) => f.toLowerCase().contains(search))) &&
              (filter.building == null || r.building == filter.building) &&
              (filter.type == null || r.type == filter.type) &&
              (filter.minCapacity == null || r.capacity >= filter.minCapacity!) &&
              filter.facilities.every(r.facilities.contains) &&
              (filter.facility == null || r.facilities.contains(filter.facility)),
        )
        .toList();
  }

  @override
  Future<RoomModel?> getRoom(String id) async {
    final rooms = await _all();
    for (final room in rooms) {
      if (room.id == id) return room;
    }
    return null;
  }

  @override
  Future<List<BusySlot>> getBusySlots(String roomId, DateTime from, DateTime to) {
    final key = '$roomId:${from.toUtc().toIso8601String()}:${to.toUtc().toIso8601String()}';
    return _busySnapshot(key, roomId, from, to);
  }

  Future<List<BusySlot>> _busySnapshot(String key, String roomId, DateTime from, DateTime to) async {
    final owner = await context.owner();
    final saved = await context.cache.read('timetable_busy', owner);
    if (!context.online) {
      final matches = saved.where((row) => row['id'] == key);
      if (matches.isEmpty) throw const NeedsInternetException();
      return (matches.first['slots'] as List)
          .map((s) => BusySlot.fromJson(Map<String, dynamic>.from(s as Map)))
          .toList();
    }
    final slots = await remote.getBusySlots(roomId, from, to);
    if (context.userId() != owner) return slots;
    await context.cache.replace('timetable_busy', owner, [
      ...saved.where((row) => row['id'] != key),
      {
        'id': key,
        'slots': slots
            .map(
              (s) => {'start_time': s.start.toIso8601String(), 'end_time': s.end.toIso8601String(), 'source': s.source},
            )
            .toList(),
      },
    ]);
    return slots;
  }

  @override
  Future<Set<String>> getAvailableRoomIds(DateTime from, DateTime to) {
    context.requireAvailability();
    return remote.getAvailableRoomIds(from, to);
  }
}

class CachedBookingRepository implements BookingRepository {
  CachedBookingRepository(this.remote, this.context);
  final BookingRepository remote;
  final CacheContext context;
  @override
  Future<List<Booking>> listMyBookings() =>
      context.list('bookings', remote.listMyBookings, Booking.fromJson, bookingJson);
  @override
  Future<Booking?> getBooking(String id) async {
    for (final b in await listMyBookings()) {
      if (b.id == id) return b;
    }
    return null;
  }

  @override
  Future<List<Booking>> history() async => (await listMyBookings())
      .where((b) => {'completed', 'cancelled', 'rejected'}.contains(b.status) || b.end.isBefore(DateTime.now()))
      .toList();
  @override
  Stream<List<Booking>> watchMyBookings() =>
      context.watch('bookings', listMyBookings, remote.watchMyBookings, bookingJson);
  @override
  Future<BookingRules> getRules() {
    context.requireOnline();
    return remote.getRules();
  }

  @override
  Future<Booking> createBooking({
    required String roomId,
    required DateTime start,
    required DateTime end,
    required String purpose,
    required int attendees,
  }) async {
    context.requireOnline();
    final result = await remote.createBooking(
      roomId: roomId,
      start: start,
      end: end,
      purpose: purpose,
      attendees: attendees,
    );
    await _refresh();
    return result;
  }

  Future<void> _refresh() async {
    try {
      final id = await context.owner();
      await context.cache.replace('bookings', id, (await remote.listMyBookings()).map(bookingJson).toList());
      context.updates.add('bookings');
    } catch (_) {
      context.markStale('bookings');
    }
  }

  @override
  Future<void> cancel(String id) async {
    context.requireOnline();
    await remote.cancel(id);
    await _refresh();
  }

  @override
  Future<Booking> checkIn(String id) async {
    context.requireOnline();
    final b = await remote.checkIn(id);
    await _refresh();
    return b;
  }

  @override
  Future<Booking> checkOut(String id) async {
    context.requireOnline();
    final b = await remote.checkOut(id);
    await _refresh();
    return b;
  }

  @override
  Future<BookingDocument> uploadDocument(Booking booking, BookingFile file) async {
    context.requireOnline();
    final d = await remote.uploadDocument(booking, file);
    await _refresh();
    return d;
  }

  @override
  Future<String> documentUrl(BookingDocument document) {
    context.requireOnline();
    return remote.documentUrl(document);
  }
}

class CachedNotificationRepository implements NotificationRepository {
  CachedNotificationRepository(this.remote, this.context);
  final NotificationRepository remote;
  final CacheContext context;
  @override
  Future<List<AppNotification>> listMyNotifications() =>
      context.list('notifications', remote.listMyNotifications, AppNotification.fromJson, notificationJson);
  @override
  Future<int> unreadCount() async => (await listMyNotifications()).where((n) => !n.isRead).length;
  @override
  Stream<List<AppNotification>> watchMyNotifications() =>
      context.watch('notifications', listMyNotifications, remote.watchMyNotifications, notificationJson);
  Future<void> _refresh() async {
    try {
      final id = await context.owner();
      await context.cache.replace(
        'notifications',
        id,
        (await remote.listMyNotifications()).map(notificationJson).toList(),
      );
      context.updates.add('notifications');
    } catch (_) {
      context.markStale('notifications');
    }
  }

  @override
  Future<void> markRead(String id) async {
    context.requireOnline();
    await remote.markRead(id);
    await _refresh();
  }

  @override
  Future<void> markAllRead() async {
    context.requireOnline();
    await remote.markAllRead();
    await _refresh();
  }
}

class CachedAuthRepository implements AuthRepository {
  CachedAuthRepository(this.remote, this.context);
  final AuthRepository remote;
  final CacheContext context;
  @override
  Stream<void> get authChanges =>
      // asyncMap forwards errors without ending the session stream.
      // Later sign-in and sign-out events must still reach subscribers.
      remote.authChanges.asyncMap((_) async {
        if (context.userId() == null) await context.clear();
      });

  @override
  Future<UserProfile?> loadProfile() async {
    final id = context.userId();
    if (id == null) return null;
    if (context.connectivity.state == Reachability.checking) {
      await context.connectivity.check();
    }
    final rows = await context.list(
      'profiles',
      () async {
        final p = await remote.loadProfile();
        return p == null ? <UserProfile>[] : [p];
      },
      profileFromJson,
      profileJson,
    );
    return rows.isEmpty ? null : rows.first;
  }

  @override
  Future<void> login(String email, String password) => remote.login(email, password);
  @override
  Future<void> register({
    required String email,
    required String password,
    required String fullName,
    required String studentStaffId,
    required String role,
  }) =>
      remote.register(email: email, password: password, fullName: fullName, studentStaffId: studentStaffId, role: role);
  @override
  Future<void> logout() async {
    try {
      await remote.logout();
    } finally {
      await context.clear();
    }
  }

  @override
  Future<void> updateProfile({required String fullName, required String studentStaffId}) async {
    context.requireOnline();
    await remote.updateProfile(fullName: fullName, studentStaffId: studentStaffId);
    try {
      final id = await context.owner();
      final saved = await context.cache.read('profiles', id);
      if (saved.isNotEmpty) {
        await context.cache.replace('profiles', id, [
          {...saved.first, 'full_name': fullName, 'student_staff_id': studentStaffId},
        ]);
        context.updates.add('profiles');
      }
    } catch (_) {
      context.markStale('profiles');
    }
  }
}

class CachedReportRepository implements ReportRepository {
  CachedReportRepository(this.remote, this.context);
  final ReportRepository remote;
  final CacheContext context;
  @override
  Future<List<RoomReport>> listMyReports() =>
      context.list('reports', remote.listMyReports, RoomReport.fromJson, (r) => r.toJson());
  @override
  Future<RoomReport?> getReport(String id) async {
    for (final r in await listMyReports()) {
      if (r.id == id) return r;
    }
    return null;
  }

  Future<void> _refresh() async {
    try {
      final id = await context.owner();
      await context.cache.replace('reports', id, (await remote.listMyReports()).map((r) => r.toJson()).toList());
      context.updates.add('reports');
    } catch (_) {
      context.markStale('reports');
    }
  }

  @override
  Future<RoomReport> createReport({
    required String roomId,
    required String category,
    required String description,
    String? imagePath,
    String? reportId,
  }) async {
    context.requireOnline();
    final r = await remote.createReport(
      roomId: roomId,
      category: category,
      description: description,
      imagePath: imagePath,
      reportId: reportId,
    );
    await _refresh();
    return r;
  }

  @override
  Future<RoomReport> uploadImage(String reportId, ReportImage image) async {
    context.requireOnline();
    final r = await remote.uploadImage(reportId, image);
    await _refresh();
    return r;
  }
}
