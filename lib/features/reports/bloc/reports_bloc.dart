import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/room_report.dart';
import '../../../data/repositories/report_image_source.dart';
import '../../../data/repositories/report_repository.dart';
import '../../../data/repositories/room_repository.dart';

abstract class ReportsEvent extends Equatable {
  const ReportsEvent();
  @override
  List<Object?> get props => [];
}

class ReportsStarted extends ReportsEvent {
  const ReportsStarted({this.initialRoomId});
  final String? initialRoomId;
  @override
  List<Object?> get props => [initialRoomId];
}

class ReportRoomChanged extends ReportsEvent {
  const ReportRoomChanged(this.roomId);
  final String? roomId;
  @override
  List<Object?> get props => [roomId];
}

class ReportCategoryChanged extends ReportsEvent {
  const ReportCategoryChanged(this.category);
  final String? category;
  @override
  List<Object?> get props => [category];
}

class ReportImagePicked extends ReportsEvent {
  const ReportImagePicked(this.camera);
  final bool camera;
  @override
  List<Object?> get props => [camera];
}

class ReportImageRemoved extends ReportsEvent {
  const ReportImageRemoved();
}

class ReportSubmitted extends ReportsEvent {
  const ReportSubmitted(this.description);
  final String description;
  @override
  List<Object?> get props => [description];
}

class ReportUploadRetried extends ReportsEvent {
  const ReportUploadRetried(this.reportId);
  final String reportId;
  @override
  List<Object?> get props => [reportId];
}

class ReportsState extends Equatable {
  const ReportsState({
    this.reports = const [],
    this.rooms = const [],
    this.selectedRoomId,
    this.category,
    this.image,
    this.pendingUploads = const {},
    this.loading = true,
    this.submitting = false,
    this.message,
    this.error,
  });
  final List<RoomReport> reports;
  final List<({String id, String name})> rooms;
  final String? selectedRoomId, category;
  final ReportImage? image;
  final Map<String, ReportImage> pendingUploads;
  final bool loading, submitting;
  final String? message, error;
  ReportsState copyWith({
    List<RoomReport>? reports,
    List<({String id, String name})>? rooms,
    String? selectedRoomId,
    bool clearRoom = false,
    String? category,
    bool clearCategory = false,
    ReportImage? image,
    bool clearImage = false,
    Map<String, ReportImage>? pendingUploads,
    bool? loading,
    bool? submitting,
    String? message,
    bool clearMessage = false,
    String? error,
    bool clearError = false,
  }) => ReportsState(
    reports: reports ?? this.reports,
    rooms: rooms ?? this.rooms,
    selectedRoomId: clearRoom ? null : selectedRoomId ?? this.selectedRoomId,
    category: clearCategory ? null : category ?? this.category,
    image: clearImage ? null : image ?? this.image,
    pendingUploads: pendingUploads ?? this.pendingUploads,
    loading: loading ?? this.loading,
    submitting: submitting ?? this.submitting,
    message: clearMessage ? null : message ?? this.message,
    error: clearError ? null : error ?? this.error,
  );
  @override
  List<Object?> get props => [
    reports,
    rooms,
    selectedRoomId,
    category,
    image?.path,
    pendingUploads.keys.toList(),
    loading,
    submitting,
    message,
    error,
  ];
}

class ReportsBloc extends Bloc<ReportsEvent, ReportsState> {
  ReportsBloc(this.repository, this.roomsRepository, this.imageSource) : super(const ReportsState()) {
    on<ReportsStarted>(_start);
    on<ReportRoomChanged>((e, emit) {
      if (!state.submitting) {
        emit(
          state.copyWith(selectedRoomId: e.roomId, clearRoom: e.roomId == null, clearMessage: true, clearError: true),
        );
      }
    });
    on<ReportCategoryChanged>((e, emit) {
      if (!state.submitting) {
        emit(
          state.copyWith(category: e.category, clearCategory: e.category == null, clearMessage: true, clearError: true),
        );
      }
    });
    on<ReportImagePicked>(_pick);
    on<ReportImageRemoved>((e, emit) {
      if (!state.submitting) {
        ++_imageVersion;
        emit(state.copyWith(clearImage: true, clearError: true, clearMessage: true));
      }
    });
    on<ReportSubmitted>(_submit);
    on<ReportUploadRetried>(_retry);
  }
  final ReportRepository repository;
  final RoomRepository roomsRepository;
  final ReportImageSource imageSource;
  int _imageVersion = 0;
  int _readVersion = 0;
  final Set<String> _retrying = {};
  Future<void> _start(ReportsStarted e, Emitter<ReportsState> emit) async {
    if (state.submitting) return;
    final version = ++_readVersion;
    emit(state.copyWith(loading: true, clearError: true, clearMessage: true));
    try {
      final reports = await repository.listMyReports();
      final rooms = await roomsRepository.listRooms(const RoomFilter());
      if (version != _readVersion) return;
      emit(
        state.copyWith(
          reports: reports,
          rooms: rooms.map((r) => (id: r.id, name: r.name)).toList(),
          selectedRoomId: rooms.any((room) => room.id == e.initialRoomId) ? e.initialRoomId : null,
          loading: false,
        ),
      );
    } catch (err) {
      if (version != _readVersion) return;
      emit(state.copyWith(loading: false, error: err.toString()));
    }
  }

  Future<void> _pick(ReportImagePicked e, Emitter<ReportsState> emit) async {
    if (state.submitting) return;
    final version = ++_imageVersion;
    try {
      final image = await imageSource.pick(camera: e.camera);
      if (image != null && version == _imageVersion && !state.submitting) {
        emit(state.copyWith(image: image, clearError: true, clearMessage: true));
      }
    } catch (err) {
      if (version == _imageVersion && !state.submitting) {
        emit(state.copyWith(error: err.toString(), clearMessage: true));
      }
    }
  }

  String _uuid() {
    final r = Random.secure();
    final b = List<int>.generate(16, (_) => r.nextInt(256));
    b[6] = (b[6] & 15) | 64;
    b[8] = (b[8] & 63) | 128;
    final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }

  Future<void> _submit(ReportSubmitted e, Emitter<ReportsState> emit) async {
    if (state.submitting) return;
    final d = e.description.trim();
    if (state.selectedRoomId == null || state.category == null || d.length < 10 || d.length > 500) {
      emit(
        state.copyWith(
          error: 'Check the required fields and description length (10–500 characters).',
          clearMessage: true,
        ),
      );
      return;
    }
    ++_imageVersion;
    ++_readVersion;
    final image = state.image;
    emit(state.copyWith(submitting: true, loading: false, clearError: true, clearMessage: true));
    try {
      final id = _uuid();
      final description = 'Category: ${state.category}\n\n$d';
      var report = await repository.createReport(reportId: id, roomId: state.selectedRoomId!, description: description);
      final pending = {...state.pendingUploads};
      if (image != null) {
        pending[id] = image;
        try {
          report = await repository.uploadImage(id, image);
          pending.remove(id);
        } catch (err) {
          emit(
            state.copyWith(
              reports: [report, ...state.reports],
              pendingUploads: pending,
              submitting: false,
              error: 'Report saved, but image upload failed. Tap Retry Upload. $err',
              clearRoom: true,
              clearCategory: true,
              clearImage: true,
            ),
          );
          return;
        }
      }
      emit(
        state.copyWith(
          reports: [report, ...state.reports],
          pendingUploads: pending,
          submitting: false,
          clearRoom: true,
          clearCategory: true,
          clearImage: true,
          message: 'Room problem reported successfully.',
        ),
      );
    } catch (err) {
      emit(state.copyWith(submitting: false, error: err.toString()));
    }
  }

  Future<void> _retry(ReportUploadRetried e, Emitter<ReportsState> emit) async {
    final image = state.pendingUploads[e.reportId];
    if (image == null || !_retrying.add(e.reportId)) return;
    try {
      final report = await repository.uploadImage(e.reportId, image);
      final pending = {...state.pendingUploads}..remove(e.reportId);
      emit(
        state.copyWith(
          reports: [
            for (final r in state.reports)
              if (r.id == report.id) report else r,
          ],
          pendingUploads: pending,
          message: 'Photo uploaded successfully.',
          clearError: true,
        ),
      );
    } catch (err) {
      emit(state.copyWith(error: 'Photo upload failed. Tap Retry Upload. $err', clearMessage: true));
    } finally {
      _retrying.remove(e.reportId);
    }
  }
}
