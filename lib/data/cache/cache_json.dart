import '../models/app_notification.dart';
import '../models/booking.dart';
import '../models/room_model.dart';
import '../repositories/auth_repository.dart';

Map<String, dynamic> roomJson(RoomModel r) => {
  'id': r.id,
  'name': r.name,
  'building_id': r.buildingId,
  'type': r.type,
  'capacity': r.capacity,
  'is_active': r.isActive,
  'floor': r.floor,
  'description': r.description,
  'image_url': r.imageUrl,
  'lat': r.latitude,
  'lng': r.longitude,
  'buildings': {'name': r.building, 'lat': r.buildingLatitude, 'lng': r.buildingLongitude},
  'room_facilities': [
    for (final name in r.facilities)
      {
        'facilities': {'name': name},
      },
  ],
};

Map<String, dynamic> bookingJson(Booking b) => {
  'id': b.id,
  'user_id': b.userId,
  'room_id': b.roomId,
  'rooms': {
    'name': b.roomName,
    'buildings': {'name': b.building},
  },
  'start_time': b.start.toUtc().toIso8601String(),
  'end_time': b.end.toUtc().toIso8601String(),
  'purpose': b.purpose,
  'attendees': b.attendees,
  'status': b.status,
  'qr_token': b.qrToken,
  'created_at': b.createdAt.toUtc().toIso8601String(),
  'admin_note': b.adminNote,
  'check_ins': {
    'checked_in_at': b.checkedInAt?.toUtc().toIso8601String(),
    'checked_out_at': b.checkedOutAt?.toUtc().toIso8601String(),
  },
  'booking_documents': [
    for (final d in b.documents)
      {'id': d.id, 'booking_id': d.bookingId, 'file_path': d.filePath, 'file_name': d.fileName, 'size': d.size},
  ],
};

Map<String, dynamic> notificationJson(AppNotification n) => {
  'booking_id': n.bookingId,
  'id': n.id,
  'user_id': n.userId,
  'title': n.title,
  'body': n.body,
  'type': n.type,
  'is_read': n.isRead,
  'created_at': n.createdAt.toUtc().toIso8601String(),
};

Map<String, dynamic> profileJson(UserProfile p) => {
  'id': p.id,
  'email': p.email,
  'full_name': p.fullName,
  'student_staff_id': p.studentStaffId,
  'role': p.role,
  'is_active': p.isActive,
};

UserProfile profileFromJson(Map<String, dynamic> p) => UserProfile(
  id: p['id'] as String,
  email: p['email'] as String,
  fullName: p['full_name'] as String,
  studentStaffId: p['student_staff_id'] as String,
  role: p['role'] as String,
  isActive: p['is_active'] as bool,
);
