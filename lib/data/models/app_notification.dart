import 'package:equatable/equatable.dart';

class AppNotification extends Equatable {
  const AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    required this.createdAt,
    required this.isRead,
    this.bookingId,
  });
  final String id, userId, title, body, type;
  final DateTime createdAt;
  final bool isRead;
  final String? bookingId;

  factory AppNotification.fromJson(Map<String, dynamic> row) => AppNotification(
    id: row['id'] as String,
    userId: row['user_id'] as String,
    title: row['title'] as String,
    body: row['body'] as String,
    type: row['type'] as String,
    createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
    isRead: row['is_read'] as bool,
    bookingId: row['booking_id'] as String?,
  );

  AppNotification read() => AppNotification(
    id: id,
    userId: userId,
    title: title,
    body: body,
    type: type,
    createdAt: createdAt,
    isRead: true,
    bookingId: bookingId,
  );
  @override
  List<Object?> get props => [id, userId, title, body, type, createdAt, isRead, bookingId];
}
