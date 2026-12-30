import 'package:equatable/equatable.dart';

import '../../core/campus_time.dart';

class BookingDocument extends Equatable {
  const BookingDocument({
    required this.id,
    required this.bookingId,
    required this.filePath,
    required this.fileName,
    required this.size,
  });
  final String id, bookingId, filePath, fileName;
  final int size;
  factory BookingDocument.fromJson(Map<String, dynamic> json) => BookingDocument(
    id: json['id'] as String,
    bookingId: json['booking_id'] as String,
    filePath: json['file_path'] as String,
    fileName: json['file_name'] as String,
    size: (json['size'] as num).toInt(),
  );
  @override
  List<Object?> get props => [id, bookingId, filePath, fileName, size];
}

class Booking extends Equatable {
  const Booking({
    required this.id,
    required this.userId,
    required this.roomId,
    required this.roomName,
    required this.building,
    required this.start,
    required this.end,
    required this.purpose,
    required this.attendees,
    required this.status,
    required this.qrToken,
    required this.createdAt,
    this.adminNote,
    this.checkedInAt,
    this.checkedOutAt,
    this.documents = const [],
  });
  final String id, userId, roomId, roomName, building, purpose, status, qrToken;
  final int attendees;
  final DateTime start, end, createdAt;
  final DateTime? checkedInAt, checkedOutAt;
  final String? adminNote;
  final List<BookingDocument> documents;
  Booking withStatus(String value) => Booking(
    id: id,
    userId: userId,
    roomId: roomId,
    roomName: roomName,
    building: building,
    start: start,
    end: end,
    purpose: purpose,
    attendees: attendees,
    status: value,
    qrToken: qrToken,
    createdAt: createdAt,
    adminNote: adminNote,
    checkedInAt: checkedInAt,
    checkedOutAt: checkedOutAt,
    documents: documents,
  );
  String get displayStatus {
    if (status != 'approved') return status;
    if (checkedOutAt != null) return 'completed';
    if (checkedInAt != null) return 'checked_in';
    return status;
  }

  bool get canCancel => (status == 'pending' || status == 'approved') && start.isAfter(DateTime.now());
  bool isActiveAt(DateTime now) =>
      {'pending', 'approved'}.contains(status) &&
      checkedOutAt == null &&
      (!end.isBefore(now) || (checkedInAt != null && canCheckOutAt(now)));
  bool canCheckInAt(DateTime now) =>
      status == 'approved' &&
      checkedInAt == null &&
      checkedOutAt == null &&
      !now.isBefore(start.subtract(const Duration(minutes: 30))) &&
      !now.isAfter(end);
  bool canCheckOutAt(DateTime now) =>
      status == 'approved' &&
      checkedInAt != null &&
      checkedOutAt == null &&
      // checkedInAt uses server time. A slower phone clock could otherwise
      // disable checkout just after check-in. The server checks the timestamp order.
      !now.isAfter(end.add(const Duration(minutes: 30)));
  String actionGuidanceAt(DateTime now) {
    if (status == 'cancelled') return 'This booking is cancelled. You can make a new request from Rooms.';
    if (status == 'rejected') {
      return 'This request was declined. Review the admin note before choosing another room or time.';
    }
    if (checkedOutAt != null || status == 'completed') return 'You have checked out. This booking is complete.';
    if (status == 'pending') {
      return end.isBefore(now)
          ? 'This booking time has passed without approval. It cannot be used to check in.'
          : 'Awaiting admin approval. This request does not yet confirm your room. We will notify you when it is reviewed.';
    }
    if (checkedInAt != null) {
      return canCheckOutAt(now)
          ? 'You are checked in. Check out when you leave the room.'
          : 'The check-out window has ended. Contact the administrator if you still need help.';
    }
    if (now.isAfter(end)) return 'This booking time has ended. Check-in is no longer available.';
    if (canCheckInAt(now)) return 'Check-in is open. Show your QR at the room or use Check in below.';
    final opens = start.subtract(const Duration(minutes: 30));
    final time = '${opens.hour.toString().padLeft(2, '0')}:${opens.minute.toString().padLeft(2, '0')}';
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return 'Check-in opens at $time on ${opens.day} ${months[opens.month - 1]} ${opens.year} (30 minutes before your booking).';
  }

  factory Booking.fromJson(Map<String, dynamic> json) {
    final room = json['rooms'] as Map<String, dynamic>? ?? const {};
    final building = room['buildings'] as Map<String, dynamic>? ?? const {};
    final checkIn = json['check_ins'] as Map<String, dynamic>?;
    return Booking(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      roomId: json['room_id'] as String,
      roomName: room['name'] as String? ?? '',
      building: building['name'] as String? ?? '',
      start: campusTime(DateTime.parse(json['start_time'] as String)),
      end: campusTime(DateTime.parse(json['end_time'] as String)),
      purpose: json['purpose'] as String,
      attendees: (json['attendees'] as num).toInt(),
      status: json['status'] as String,
      qrToken: json['qr_token'] as String,
      createdAt: campusTime(DateTime.parse(json['created_at'] as String)),
      adminNote: json['admin_note'] as String?,
      checkedInAt: checkIn?['checked_in_at'] == null
          ? null
          : campusTime(DateTime.parse(checkIn!['checked_in_at'] as String)),
      checkedOutAt: checkIn?['checked_out_at'] == null
          ? null
          : campusTime(DateTime.parse(checkIn!['checked_out_at'] as String)),
      documents: (json['booking_documents'] as List<dynamic>? ?? [])
          .map((e) => BookingDocument.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
  @override
  List<Object?> get props => [
    id,
    userId,
    roomId,
    roomName,
    building,
    start,
    end,
    purpose,
    attendees,
    status,
    qrToken,
    createdAt,
    adminNote,
    checkedInAt,
    checkedOutAt,
    documents,
  ];
}

class BookingRules extends Equatable {
  const BookingRules({required this.maxHours, required this.maxDaysAhead, required this.maxActive});
  final double maxHours;
  final int maxDaysAhead, maxActive;
  String? validate({required DateTime start, required DateTime end, required int activeCount, DateTime? now}) {
    final current = now ?? DateTime.now();
    if (!start.isAfter(current) || !end.isAfter(start)) {
      return 'Choose a future date and time.';
    }
    if (end.difference(start).inMinutes > maxHours * 60) {
      return 'Bookings are limited to $maxHours hours.';
    }
    if (start.isAfter(current.add(Duration(days: maxDaysAhead)))) {
      return 'Bookings can be made at most $maxDaysAhead days ahead.';
    }
    if (activeCount >= maxActive) {
      return 'You already have the maximum of $maxActive active bookings.';
    }
    return null;
  }

  @override
  List<Object?> get props => [maxHours, maxDaysAhead, maxActive];
}
