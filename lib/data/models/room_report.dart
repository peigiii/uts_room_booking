import 'package:equatable/equatable.dart';

class RoomReport extends Equatable {
  const RoomReport({
    required this.id,
    required this.userId,
    required this.roomId,
    required this.roomName,
    required this.description,
    required this.status,
    required this.createdAt,
    this.imagePath,
    this.imageUrl,
  });
  final String id, userId, roomId, roomName, description, status;
  final DateTime createdAt;
  final String? imagePath, imageUrl;
  factory RoomReport.fromJson(Map<String, dynamic> row) {
    final room = row['rooms'] as Map<String, dynamic>?;
    return RoomReport(
      id: row['id'] as String,
      userId: row['user_id'] as String,
      roomId: row['room_id'] as String,
      roomName: (room?['name'] as String?) ?? (row['room_name'] as String?) ?? row['room_id'] as String,
      description: row['description'] as String,
      status: row['status'] as String,
      createdAt: DateTime.parse(row['created_at'] as String),
      imagePath: row['image_path'] as String?,
      imageUrl: row['image_url'] as String?,
    );
  }
  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'room_id': roomId,
    'room_name': roomName,
    'description': description,
    'status': status,
    'created_at': createdAt.toUtc().toIso8601String(),
    'image_path': imagePath,
    'image_url': imageUrl,
  };
  @override
  List<Object?> get props => [id, userId, roomId, roomName, description, status, createdAt, imagePath, imageUrl];
}
