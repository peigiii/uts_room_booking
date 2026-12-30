import 'package:bloc_test/bloc_test.dart';

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uts_room_booking/data/models/room_report.dart';
import 'package:uts_room_booking/data/models/room_model.dart';
import 'package:uts_room_booking/data/repositories/report_image_source.dart';
import 'package:uts_room_booking/data/repositories/report_repository.dart';
import 'package:uts_room_booking/data/repositories/room_repository.dart';
import 'package:uts_room_booking/features/reports/bloc/reports_bloc.dart';

class MockReportRepository extends Mock implements ReportRepository {}

class MockRoomRepository extends Mock implements RoomRepository {}

class MockImageSource extends Mock implements ReportImageSource {}

const testRoom = RoomModel(
  id: 'R001',
  name: 'Lecture Hall',
  buildingId: 'b',
  building: 'Block A',
  type: 'lecture',
  capacity: 20,
  facilities: [],
  isActive: true,
);
final testReport = RoomReport(
  id: '00000000-0000-4000-8000-000000000001',
  userId: 'u',
  roomId: 'R001',
  roomName: 'Lecture Hall',
  description: 'Broken projector',
  status: 'open',
  createdAt: DateTime.utc(2026),
);
void main() {
  setUpAll(() {
    registerFallbackValue(const RoomFilter());
    registerFallbackValue(const ReportImage(path: '', name: '', contentType: ''));
  });
  late MockReportRepository reports;
  late MockRoomRepository rooms;
  late MockImageSource image;
  setUp(() => {reports = MockReportRepository(), rooms = MockRoomRepository(), image = MockImageSource()});
  blocTest<ReportsBloc, ReportsState>(
    'editing a new report clears the previous success message',
    build: () => ReportsBloc(reports, rooms, image),
    seed: () => const ReportsState(loading: false, message: 'Room problem reported successfully.'),
    act: (bloc) => bloc.add(const ReportCategoryChanged('Other')),
    expect: () => [isA<ReportsState>().having((s) => s.message, 'stale success cleared', isNull)],
  );
  blocTest<ReportsBloc, ReportsState>(
    'invalid next report clears stale success without reporting a new success',
    build: () => ReportsBloc(reports, rooms, image),
    seed: () => const ReportsState(loading: false, message: 'Room problem reported successfully.'),
    act: (bloc) => bloc.add(const ReportSubmitted('A new issue needs attention')),
    expect: () => [
      isA<ReportsState>()
          .having((s) => s.message, 'no stale success', isNull)
          .having((s) => s.error, 'validation error', isNotNull),
    ],
  );
  test('rapid submit only writes one report', () async {
    final saved = Completer<RoomReport>();
    when(
      () => reports.createReport(
        reportId: any(named: 'reportId'),
        roomId: any(named: 'roomId'),
        category: any(named: 'category'),
        description: any(named: 'description'),
      ),
    ).thenAnswer((_) => saved.future);
    final bloc = ReportsBloc(reports, rooms, image);
    bloc.add(const ReportRoomChanged('R001'));
    bloc.add(const ReportCategoryChanged('Other'));
    await Future<void>.delayed(Duration.zero);
    bloc.add(const ReportSubmitted('This is broken'));
    bloc.add(const ReportSubmitted('This is broken'));
    await Future<void>.delayed(Duration.zero);
    verify(
      () => reports.createReport(
        reportId: any(named: 'reportId'),
        roomId: any(named: 'roomId'),
        category: any(named: 'category'),
        description: any(named: 'description'),
      ),
    ).called(1);
    saved.complete(testReport);
    await bloc.close();
  });
  test('removing a photo discards an older picker result', () async {
    final picked = Completer<ReportImage?>();
    when(() => image.pick(camera: false)).thenAnswer((_) => picked.future);
    final bloc = ReportsBloc(reports, rooms, image);
    bloc.add(const ReportImagePicked(false));
    await Future<void>.delayed(Duration.zero);
    bloc.add(const ReportImageRemoved());
    await Future<void>.delayed(Duration.zero);
    picked.complete(const ReportImage(path: '/old.jpg', name: 'old.jpg', contentType: 'image/jpeg'));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.image, isNull);
    await bloc.close();
  });
  blocTest<ReportsBloc, ReportsState>(
    'loads reports and available rooms',
    build: () {
      when(() => reports.listMyReports()).thenAnswer((_) async => [testReport]);
      when(() => rooms.listRooms(any())).thenAnswer((_) async => [testRoom]);
      return ReportsBloc(reports, rooms, image);
    },
    act: (b) => b.add(const ReportsStarted()),
    expect: () => [
      const ReportsState(),
      isA<ReportsState>().having((s) => s.loading, 'loading', false).having((s) => s.reports, 'reports', [testReport]),
    ],
  );
  blocTest<ReportsBloc, ReportsState>(
    'preselects a valid room when reporting from its details',
    build: () {
      when(() => reports.listMyReports()).thenAnswer((_) async => []);
      when(() => rooms.listRooms(any())).thenAnswer((_) async => [testRoom]);
      return ReportsBloc(reports, rooms, image);
    },
    act: (bloc) => bloc.add(const ReportsStarted(initialRoomId: 'R001')),
    expect: () => [
      const ReportsState(),
      isA<ReportsState>()
          .having((s) => s.selectedRoomId, 'selected room', 'R001')
          .having((s) => s.loading, 'loading', false),
    ],
  );
  blocTest<ReportsBloc, ReportsState>(
    'creates a report using repository without uploading when no photo is chosen',
    build: () {
      when(
        () => reports.createReport(
          reportId: any(named: 'reportId'),
          roomId: 'R001',
          category: 'Other',
          description: 'This is broken',
        ),
      ).thenAnswer((_) async => testReport);
      return ReportsBloc(reports, rooms, image);
    },
    seed: () => const ReportsState(selectedRoomId: 'R001', category: 'Other'),
    act: (b) => b.add(const ReportSubmitted('This is broken')),
    expect: () => [
      isA<ReportsState>().having((s) => s.submitting, 'submitting', true),
      isA<ReportsState>()
          .having((s) => s.submitting, 'submitting', false)
          .having((s) => s.reports.first, 'created', testReport)
          .having((s) => s.message, 'message', 'Room problem reported successfully.'),
    ],
  );
  blocTest<ReportsBloc, ReportsState>(
    'rejects invalid description before repository write',
    build: () => ReportsBloc(reports, rooms, image),
    seed: () => const ReportsState(selectedRoomId: 'R001', category: 'Other'),
    act: (b) => b.add(const ReportSubmitted('short')),
    expect: () => [isA<ReportsState>().having((s) => s.error, 'validation', contains('10–500'))],
    verify: (_) => verifyNever(
      () => reports.createReport(
        reportId: any(named: 'reportId'),
        roomId: any(named: 'roomId'),
        category: any(named: 'category'),
        description: any(named: 'description'),
      ),
    ),
  );

  blocTest<ReportsBloc, ReportsState>(
    'retains an inserted report on image failure and retry uploads without a duplicate',
    build: () {
      var createdId = '';
      when(
        () => reports.createReport(
          reportId: any(named: 'reportId'),
          roomId: 'R001',
          category: any(named: 'category'),
          description: any(named: 'description'),
        ),
      ).thenAnswer((invocation) async {
        final id = invocation.namedArguments[#reportId] as String;
        createdId = id;
        return RoomReport(
          id: id,
          userId: 'u',
          roomId: 'R001',
          roomName: 'Lecture Hall',
          description: 'Category: Other\\n\\nThis is broken',
          status: 'open',
          createdAt: DateTime.utc(2026),
        );
      });
      var attempts = 0;
      when(() => reports.uploadImage(any(), any())).thenAnswer((_) async {
        if (attempts++ == 0) throw Exception('network');
        return RoomReport(
          id: createdId,
          userId: 'u',
          roomId: 'R001',
          roomName: 'Lecture Hall',
          description: 'Category: Other\\n\\nThis is broken',
          status: 'open',
          createdAt: DateTime.utc(2026),
          imagePath: 'u/$createdId/photo.jpg',
        );
      });
      return ReportsBloc(reports, rooms, image);
    },
    seed: () => ReportsState(
      selectedRoomId: 'R001',
      category: 'Other',
      image: const ReportImage(path: '/photo.jpg', name: 'photo.jpg', contentType: 'image/jpeg'),
    ),
    act: (bloc) async {
      bloc.add(const ReportSubmitted('This is broken'));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      final id = bloc.state.pendingUploads.keys.single;
      bloc.add(ReportUploadRetried(id));
      await Future<void>.delayed(const Duration(milliseconds: 10));
    },
    expect: () => [
      isA<ReportsState>().having((s) => s.submitting, 'submitting', true),
      isA<ReportsState>()
          .having((s) => s.reports.length, 'retained report', 1)
          .having((s) => s.pendingUploads.length, 'pending upload', 1)
          .having((s) => s.error, 'retry offered', contains('Retry Upload')),
      isA<ReportsState>()
          .having((s) => s.reports.length, 'no duplicate', 1)
          .having((s) => s.pendingUploads, 'upload completed', isEmpty)
          .having((s) => s.error, 'error cleared', isNull),
    ],
    verify: (_) {
      verify(() => reports.uploadImage(any(), any())).called(2);
      verify(
        () => reports.createReport(
          reportId: any(named: 'reportId'),
          roomId: 'R001',
          category: any(named: 'category'),
          description: any(named: 'description'),
        ),
      ).called(1);
    },
  );
}
