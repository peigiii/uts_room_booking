import '../models/room_report.dart';

class ReportImage {
  const ReportImage({required this.path, required this.name, required this.contentType});
  final String path, name, contentType;
}

abstract class ReportRepository {
  Future<RoomReport> createReport({
    required String roomId,
    required String category,
    required String description,
    String? imagePath,
    String? reportId,
  });
  Future<List<RoomReport>> listMyReports();
  Future<RoomReport?> getReport(String id);
  Future<RoomReport> uploadImage(String reportId, ReportImage image);
}
