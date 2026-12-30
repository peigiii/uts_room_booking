import 'dart:io';
import 'dart:async';
import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/booking.dart';
import 'booking_repository.dart';

class BookingFailure implements Exception {
  const BookingFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

class SupabaseBookingRepository implements BookingRepository {
  SupabaseBookingRepository(this._client);
  final SupabaseClient _client;
  static const _columns =
      'id,user_id,room_id,start_time,end_time,purpose,attendees,status,admin_note,qr_token,created_at,rooms(name,buildings(name)),booking_documents(id,booking_id,file_path,file_name,size),check_ins(checked_in_at,checked_out_at)';
  String get _userId => _client.auth.currentUser?.id ?? (throw const BookingFailure('Please sign in again.'));

  @override
  Stream<List<Booking>> watchMyBookings() {
    final userId = _userId;
    late RealtimeChannel channel;
    Timer? timer;
    int refreshVersion = 0;
    bool cancelled = false;
    final controller = StreamController<List<Booking>>();
    Future<void> refresh() async {
      if (cancelled || _client.auth.currentUser?.id != userId) return;
      final version = ++refreshVersion;
      try {
        final rows = await listMyBookings();
        if (!cancelled && !controller.isClosed && version == refreshVersion && _client.auth.currentUser?.id == userId) {
          controller.add(rows);
        }
      } catch (e, s) {
        if (!cancelled && !controller.isClosed && version == refreshVersion) controller.addError(e, s);
      }
    }

    controller.onListen = () {
      refresh();
      channel = _client.channel('booking-watch-$userId-${DateTime.now().microsecondsSinceEpoch}')
        ..onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'bookings',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'user_id', value: userId),
          callback: (_) => refresh(),
        )
        ..onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'check_ins',
          callback: (_) => refresh(),
        )
        ..onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'check_ins',
          callback: (_) => refresh(),
        )
        ..subscribe();
      timer = Timer.periodic(const Duration(seconds: 20), (_) => refresh());
    };
    controller.onCancel = () {
      cancelled = true;
      timer?.cancel();
      _client.removeChannel(channel);
    };
    return controller.stream;
  }

  Future<T> _guard<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on PostgrestException catch (e) {
      final text = e.message.toLowerCase();
      if (text.contains('room block')) {
        throw const BookingFailure('This room is unavailable for maintenance at that time.');
      }
      if (text.contains('timetable class')) {
        throw const BookingFailure('This room has a scheduled timetable class. Choose another slot.');
      }
      if (text.contains('timetable coverage')) {
        throw const BookingFailure('Timetable data is unavailable for this date. Choose a covered, non-holiday date.');
      }
      if (e.code == '23P01') {
        throw const BookingFailure('This room is already booked for that time. Choose another slot.');
      }
      if (text.contains('maximum') ||
          text.contains('limit') ||
          text.contains('capacity') ||
          text.contains('future') ||
          text.contains('active booking') ||
          text.contains('rule')) {
        throw BookingFailure(e.message);
      }
      if (e.code == '42501') {
        throw const BookingFailure('Your account cannot perform this booking action.');
      }
      throw const BookingFailure('Unable to save booking. Please try again.');
    } on StorageException catch (e) {
      throw BookingFailure('Document upload failed: ${e.message}');
    }
  }

  @override
  Future<BookingRules> getRules() async {
    try {
      return await _loadRules();
    } on PostgrestException catch (e) {
      if (e.code == '42501') {
        throw const BookingFailure(
          'Booking rules are blocked by RLS. Ask an administrator to grant active authenticated users SELECT on booking_rules.',
        );
      }
      throw const BookingFailure('Unable to load booking rules. Please try again.');
    }
  }

  Future<BookingRules> _loadRules() async {
    final rows = await _client.from('booking_rules').select('key,value');
    final values = {for (final row in rows) row['key'] as String: row['value']};
    num number(String key) {
      final value = values[key];
      if (value is num) return value;
      throw const BookingFailure('Booking rules are unavailable. Contact an administrator.');
    }

    return BookingRules(
      maxHours: number('max_hours_per_booking').toDouble(),
      maxDaysAhead: number('max_days_ahead').toInt(),
      maxActive: number('max_active_bookings').toInt(),
    );
  }

  @override
  Future<Booking> createBooking({
    required String roomId,
    required DateTime start,
    required DateTime end,
    required String purpose,
    required int attendees,
  }) => _guard(() async {
    final row = await _client
        .from('bookings')
        .insert({
          'user_id': _userId,
          'room_id': roomId,
          'start_time': start.toUtc().toIso8601String(),
          'end_time': end.toUtc().toIso8601String(),
          'purpose': purpose,
          'attendees': attendees,
        })
        .select(_columns)
        .single();
    return Booking.fromJson(row);
  });

  @override
  Future<List<Booking>> listMyBookings() => _guard(() async {
    final rows = await _client
        .from('bookings')
        .select(_columns)
        .eq('user_id', _userId)
        .order('start_time', ascending: false);
    return rows.map(Booking.fromJson).toList();
  });

  @override
  Future<Booking?> getBooking(String id) => _guard(() async {
    final row = await _client.from('bookings').select(_columns).eq('id', id).eq('user_id', _userId).maybeSingle();
    return row == null ? null : Booking.fromJson(row);
  });

  @override
  Future<void> cancel(String id) => _guard(() async {
    final booking = await getBooking(id);
    if (booking == null || !booking.canCancel) {
      throw const BookingFailure('Only future pending or approved bookings can be cancelled.');
    }
    final updated = await _client
        .from('bookings')
        .update({'status': 'cancelled'})
        .eq('id', id)
        .eq('user_id', _userId)
        .select('id')
        .maybeSingle();
    if (updated == null) throw const BookingFailure('Cancellation was not saved. Refresh the booking and try again.');
  });

  @override
  Future<List<Booking>> history() async => (await listMyBookings())
      .where((b) => {'completed', 'cancelled', 'rejected'}.contains(b.status) || b.end.isBefore(DateTime.now()))
      .toList();

  Future<Booking> _check(String id, bool checkout) => _guard(() async {
    final booking = await getBooking(id);
    if (booking == null) throw const BookingFailure('Booking not found.');
    final now = DateTime.now();
    if (booking.status != 'approved') {
      throw const BookingFailure('Only approved bookings can be checked in.');
    }
    if (checkout) {
      if (booking.checkedInAt == null || booking.checkedOutAt != null) {
        throw const BookingFailure('This booking is not checked in or has already been checked out.');
      }
      if (!booking.canCheckOutAt(now)) {
        throw const BookingFailure('Checkout is available after check-in and until 30 minutes after the booking ends.');
      }
      final updated = await _client
          .from('check_ins')
          .update({'checked_out_at': now.toUtc().toIso8601String()})
          .eq('booking_id', id)
          .isFilter('checked_out_at', null)
          .select('booking_id')
          .maybeSingle();
      if (updated == null) {
        throw const BookingFailure('This booking was already checked out.');
      }
    } else {
      if (booking.checkedInAt != null) {
        throw const BookingFailure('This booking has already been checked in.');
      }
      if (!booking.canCheckInAt(now)) {
        throw const BookingFailure('Check-in is available from 30 minutes before the booking until it ends.');
      }
      await _client.from('check_ins').insert({'booking_id': id});
    }
    return (await getBooking(id))!;
  });
  @override
  Future<Booking> checkIn(String id) => _check(id, false);
  @override
  Future<Booking> checkOut(String id) => _check(id, true);

  @override
  Future<BookingDocument> uploadDocument(Booking booking, BookingFile file) => _guard(() async {
    final extension = file.name.split('.').last.toLowerCase();
    if (!{'pdf', 'doc', 'docx'}.contains(extension) || file.size < 1 || file.size > 20 * 1024 * 1024) {
      throw const BookingFailure('Use a PDF or Word file under 20 MB.');
    }
    if (booking.documents.length >= 3) {
      throw const BookingFailure('Maximum 3 documents allowed.');
    }
    final safeName = file.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final unique = List.generate(16, (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    final path = '${booking.userId}/${booking.id}/${unique}_$safeName';
    final mime = {
      'pdf': 'application/pdf',
      'doc': 'application/msword',
      'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    }[extension]!;
    await _client.storage
        .from('booking-documents')
        .upload(path, File(file.path), fileOptions: FileOptions(contentType: mime));
    try {
      final row = await _client
          .from('booking_documents')
          .insert({'booking_id': booking.id, 'file_path': path, 'file_name': file.name, 'size': file.size})
          .select('id,booking_id,file_path,file_name,size')
          .single();
      return BookingDocument.fromJson(row);
    } catch (_) {
      await _client.storage.from('booking-documents').remove([path]);
      rethrow;
    }
  });

  @override
  Future<String> documentUrl(BookingDocument document) =>
      _guard(() => _client.storage.from('booking-documents').createSignedUrl(document.filePath, 300));
}
