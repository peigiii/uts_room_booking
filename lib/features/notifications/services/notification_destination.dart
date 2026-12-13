import 'dart:convert';

class NotificationDestination {
  const NotificationDestination({required this.bookingId, required this.userId, this.reminderAt});
  final String bookingId, userId;
  final DateTime? reminderAt;

  String encode() => jsonEncode({
    'kind': reminderAt == null ? 'booking-update' : 'booking-reminder',
    'bookingId': bookingId,
    'userId': userId,
    if (reminderAt != null) 'at': reminderAt!.toUtc().toIso8601String(),
  });

  static NotificationDestination? decode(String? payload) {
    if (payload == null) return null;
    try {
      final data = jsonDecode(payload);
      if (data is! Map<String, dynamic> || !{'booking-update', 'booking-reminder'}.contains(data['kind'])) return null;
      final booking = data['bookingId'], owner = data['userId'];
      if (booking is! String || booking.trim().isEmpty || owner is! String || owner.trim().isEmpty) return null;
      final stamp = data['at'];
      final reminder = stamp is String ? DateTime.tryParse(stamp) : null;
      if (data['kind'] == 'booking-reminder' && reminder == null) return null;
      return NotificationDestination(bookingId: booking, userId: owner, reminderAt: reminder);
    } catch (_) {
      return null;
    }
  }

  static bool isReminder(String payload) =>
      payload.startsWith('booking-reminder:') || decode(payload)?.reminderAt != null;

  static String? bookingFor(String? payload, {required String? userId}) {
    final destination = decode(payload);
    return destination != null && destination.userId == userId ? destination.bookingId : null;
  }
}
