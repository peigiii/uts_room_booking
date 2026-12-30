import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uts_room_booking/data/repositories/report_repository.dart';
import 'package:uts_room_booking/data/repositories/room_repository.dart';
import 'package:uts_room_booking/data/repositories/report_image_source.dart';
import 'package:uts_room_booking/features/reports/screens/report_room_problem_screen.dart';

import 'reports_bloc_test.dart' as fixture;

void main() {
  testWidgets('report draft survives back and a previous success does not erase the next description', (tester) async {
    registerFallbackValue(const RoomFilter());
    final reports = fixture.MockReportRepository();
    final rooms = fixture.MockRoomRepository();
    final images = fixture.MockImageSource();
    when(() => reports.listMyReports()).thenAnswer((_) async => []);
    when(() => rooms.listRooms(any())).thenAnswer((_) async => [fixture.testRoom]);
    when(
      () => reports.createReport(
        reportId: any(named: 'reportId'),
        roomId: any(named: 'roomId'),
        category: any(named: 'category'),
        description: any(named: 'description'),
      ),
    ).thenAnswer((_) async => fixture.testReport);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<ReportRepository>.value(value: reports),
          RepositoryProvider<RoomRepository>.value(value: rooms),
          RepositoryProvider<ReportImageSource>.value(value: images),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ReportRoomProblemScreen(initialRoomId: 'R001')),
                ),
                child: const Text('Report'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Report'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Other'));
    await tester.tap(find.text('Other'));
    await tester.enterText(find.byType(TextFormField), 'The projector is broken');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('The projector is broken'), findsOneWidget);
    await tester.tap(find.text('Submit report'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'A new issue needs attention');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Other'));
    await tester.tap(find.text('Other'));
    await tester.pumpAndSettle();
    expect(find.text('A new issue needs attention'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
