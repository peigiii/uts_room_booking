import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as image_lib;

import 'report_repository.dart';

abstract class ReportImageSource {
  Future<ReportImage?> pick({required bool camera});
}

class ImagePickerReportSource implements ReportImageSource {
  ImagePickerReportSource([ImagePicker? picker]) : _picker = picker ?? ImagePicker();
  final ImagePicker _picker;
  @override
  Future<ReportImage?> pick({required bool camera}) async {
    try {
      final picked = await _picker.pickImage(source: camera ? ImageSource.camera : ImageSource.gallery);
      if (picked == null) {
        return null;
      }
      final extension = picked.name.split('.').last.toLowerCase();
      if (!{'jpg', 'jpeg', 'png', 'webp'}.contains(extension)) {
        throw const ReportImageException('Choose a JPG, PNG, or WebP image.');
      }
      final input = await File(picked.path).readAsBytes();
      if (input.length > 5 * 1024 * 1024) {
        throw const ReportImageException('Image must be 5 MB or smaller.');
      }
      final decoded = image_lib.decodeImage(input);
      if (decoded == null) {
        throw const ReportImageException('This image could not be read. Choose another image.');
      }
      final resized = image_lib.copyResize(
        decoded,
        width: decoded.width > decoded.height ? 1600 : null,
        height: decoded.height >= decoded.width ? 1600 : null,
      );
      final bytes = image_lib.encodeJpg(resized, quality: 80);
      if (bytes.length > 5 * 1024 * 1024) {
        throw const ReportImageException('Compressed image is still over 5 MB. Choose a smaller image.');
      }
      const outputExtension = 'jpg';
      final outputPath =
          '${Directory.systemTemp.path}${Platform.pathSeparator}report_${DateTime.now().microsecondsSinceEpoch}.$outputExtension';
      await File(outputPath).writeAsBytes(bytes, flush: true);
      return ReportImage(
        path: outputPath,
        name: outputPath.split(Platform.pathSeparator).last,
        contentType: 'image/jpeg',
      );
    } on PlatformException catch (e) {
      if (e.code.toLowerCase().contains('permission')) {
        throw const ReportImageException('Camera or photo access was denied. Allow access in Settings and try again.');
      }
      rethrow;
    }
  }
}

class ReportImageException implements Exception {
  const ReportImageException(this.message);
  final String message;
  @override
  String toString() => message;
}
