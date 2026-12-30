import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/room_report.dart';
import 'report_repository.dart';

class ReportFailure implements Exception {
  const ReportFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

class SupabaseReportRepository implements ReportRepository {
  SupabaseReportRepository(this.client);
  final SupabaseClient client;
  String get userId => client.auth.currentUser?.id ?? (throw const ReportFailure('Please sign in again.'));
  static const _selection = 'id,user_id,room_id,category,description,image_path,status,created_at,rooms(name)';
  Future<RoomReport> _withImageUrl(Map<String, dynamic> row) async {
    final report = RoomReport.fromJson(row);
    if (report.imagePath == null) return report;
    try {
      final url = await client.storage.from('report-images').createSignedUrl(report.imagePath!, 3600);
      return RoomReport(
        id: report.id,
        userId: report.userId,
        roomId: report.roomId,
        roomName: report.roomName,
        category: report.category,
        description: report.description,
        status: report.status,
        createdAt: report.createdAt,
        imagePath: report.imagePath,
        imageUrl: url,
      );
    } catch (_) {
      return report;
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
    try {
      final row = await client
          .from('room_reports')
          .insert({
            'id': reportId,
            'user_id': userId,
            'room_id': roomId,
            'category': category,
            'description': description,
            'image_path': imagePath,
          })
          .select(_selection)
          .single();
      return await _withImageUrl(row);
    } on PostgrestException catch (e) {
      throw ReportFailure(e.message);
    }
  }

  @override
  Future<List<RoomReport>> listMyReports() async {
    final rows = await client
        .from('room_reports')
        .select(_selection)
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    return Future.wait(rows.map(_withImageUrl));
  }

  @override
  Future<RoomReport?> getReport(String id) async {
    final row = await client.from('room_reports').select(_selection).eq('user_id', userId).eq('id', id).maybeSingle();
    return row == null ? null : _withImageUrl(row);
  }

  @override
  Future<RoomReport> uploadImage(String reportId, ReportImage image) async {
    final ext = image.name.split('.').last.toLowerCase();
    final path = '$userId/$reportId/$reportId.$ext';
    await client.storage
        .from('report-images')
        .upload(path, File(image.path), fileOptions: FileOptions(contentType: image.contentType));
    try {
      final row = await client
          .from('room_reports')
          .update({'image_path': path})
          .eq('id', reportId)
          .eq('user_id', userId)
          .select(_selection)
          .single();
      return await _withImageUrl(row);
    } catch (_) {
      final current = await getReport(reportId);
      if (current?.imagePath == path) return current!;
      await client.storage.from('report-images').remove([path]);
      rethrow;
    }
  }
}
