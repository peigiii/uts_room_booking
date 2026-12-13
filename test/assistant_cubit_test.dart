import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uts_room_booking/data/models/booking.dart';
import 'package:uts_room_booking/data/models/room_model.dart';
import 'package:uts_room_booking/data/repositories/assistant_repository.dart';
import 'package:uts_room_booking/data/repositories/booking_repository.dart';
import 'package:uts_room_booking/data/repositories/room_repository.dart';
import 'package:uts_room_booking/features/assistant/bloc/assistant_cubit.dart';
import 'package:uts_room_booking/features/assistant/models/room_request.dart';

class _Rooms extends Mock implements RoomRepository {}

class _Bookings extends Mock implements BookingRepository {}

class _Ai extends Mock implements AssistantRepository {}

RoomModel room(String id, int capacity, {List<String> facilities = const ['Projector'], bool active = true}) =>
    RoomModel(
      id: id,
      name: 'Room $id',
      buildingId: 'b1',
      building: 'Computing',
      type: 'Classroom',
      capacity: capacity,
      facilities: facilities,
      isActive: active,
    );

void main() {
  setUpAll(() {
    registerFallbackValue(const RoomFilter());
    registerFallbackValue(const RoomRequest());
    registerFallbackValue(DateTime.utc(2026));
  });
  late _Rooms rooms;
  late _Bookings bookings;
  late AssistantCubit cubit;
  final now = DateTime.utc(2026, 11, 30, 4);
  const request = RoomRequest(
    date: '2026-12-01',
    startMinute: 840,
    endMinute: 960,
    attendees: 8,
    facilities: ['Projector'],
  );

  setUp(() {
    rooms = _Rooms();
    bookings = _Bookings();
    when(() => bookings.getRules())
        .thenAnswer((_) async => const BookingRules(maxHours: 3, maxDaysAhead: 30, maxActive: 3));
    when(() => rooms.listRooms(any())).thenAnswer(
      (_) async => [
        room('large', 40),
        room('small', 8),
        room('busy', 12),
        room('missing', 12, facilities: []),
        room('inactive', 8, active: false),
        room('tiny', 4),
      ],
    );
    when(() => rooms.getAvailableRoomIds(any(), any()))
        .thenAnswer((_) async => {'large', 'small', 'missing', 'inactive', 'tiny'});
    cubit = AssistantCubit(const BasicAssistantRepository(), rooms, bookings, clock: () => now);
  });
  tearDown(() => cubit.close());

  test('real lookup excludes busy/inactive/small/unequipped rooms and sorts by size', () async {
    await cubit.send('明天下午2点到4点，8个人，要投影仪');
    expect(cubit.state.rooms.map((r) => r.id), ['small', 'large']);
    expect(cubit.state.usingAi, isFalse);
    verify(() => rooms.getAvailableRoomIds(DateTime.utc(2026, 12, 1, 6), DateTime.utc(2026, 12, 1, 8))).called(1);
    verifyNever(
      () => bookings.createBooking(
        roomId: any(named: 'roomId'),
        start: any(named: 'start'),
        end: any(named: 'end'),
        purpose: any(named: 'purpose'),
        attendees: any(named: 'attendees'),
      ),
    );
  });

  test('incomplete request asks before doing any live lookup', () async {
    await cubit.send('明天8个人');
    expect(cubit.state.messages.last.text, contains('What start and end time'));
    verifyNever(() => rooms.getAvailableRoomIds(any(), any()));
    await cubit.send('下午2点到4点');
    expect(cubit.state.rooms, isNotEmpty);
  });

  test('changing attendees refreshes matches and keeps time', () async {
    await cubit.applyRequest(request);
    await cubit.send('改成10个人');
    expect(cubit.state.request.attendees, 10);
    expect(cubit.state.rooms.map((r) => r.id), ['large']);
  });

  test('past, too far and too long requests cannot search', () async {
    for (final value in [
      request.copyWith(date: '2026-11-29'),
      request.copyWith(date: '2027-01-20'),
      request.copyWith(endMinute: 1200),
    ]) {
      await cubit.applyRequest(value);
      expect(cubit.state.rooms, isEmpty);
    }
    verifyNever(() => rooms.getAvailableRoomIds(any(), any()));
  });

  test('no matches does not silently drop equipment', () async {
    await cubit.applyRequest(request.copyWith(facilities: ['Whiteboard']));
    expect(cubit.state.rooms, isEmpty);
    expect(cubit.state.messages.last.text, contains('No rooms match'));
  });

  test('AI success and quota fallback are distinguished honestly', () async {
    final ai = _Ai();
    var calls = 0;
    when(() => ai.interpret(any(), any(), recentMessages: any(named: 'recentMessages'))).thenAnswer((_) async {
      calls++;
      if (calls == 1) return const RequestInterpretation(request);
      throw const AssistantUnavailable('quota');
    });
    final cloud = AssistantCubit(ai, rooms, bookings, clock: () => now);
    addTearDown(cloud.close);
    await cloud.send('a natural language request');
    expect(cloud.state.usingAi, isTrue);
    await cloud.send('改成10个人');
    expect(cloud.state.usingAi, isFalse);
    expect(cloud.state.notice, 'quota');
    expect(cloud.state.request.attendees, 10);
    await cloud.send('改成12个人');
    expect(calls, 2);
  });

  test('authentication failure does not fall back to a search', () async {
    final ai = _Ai();
    when(() => ai.interpret(any(), any(), recentMessages: any(named: 'recentMessages')))
        .thenThrow(const AssistantUnavailable('authentication'));
    final cloud = AssistantCubit(ai, rooms, bookings, clock: () => now);
    addTearDown(cloud.close);
    await cloud.send('tomorrow 14:00-16:00 8 people');
    expect(cloud.state.phase, AssistantPhase.error);
    verifyNever(() => rooms.getAvailableRoomIds(any(), any()));
  });

  test('empty provider question cannot leave an incomplete request thinking forever', () async {
    final ai = _Ai();
    when(() => ai.interpret(any(), any(), recentMessages: any(named: 'recentMessages'))).thenAnswer(
      (_) async => const RequestInterpretation(RoomRequest(date: '2026-12-01', attendees: 8), question: ' '),
    );
    final cloud = AssistantCubit(ai, rooms, bookings, clock: () => now);
    addTearDown(cloud.close);
    await cloud.send('tomorrow eight people');
    expect(cloud.state.phase, AssistantPhase.ready);
    expect(cloud.state.messages.last.text, contains('start and end'));
    verifyNever(() => rooms.getAvailableRoomIds(any(), any()));
  });

  test('network failure removes old recommendations and allows retry', () async {
    await cubit.applyRequest(request);
    when(() => rooms.getAvailableRoomIds(any(), any())).thenThrow(Exception('offline'));
    await cubit.refresh();
    expect(cubit.state.phase, AssistantPhase.error);
    expect(cubit.state.rooms, isEmpty);
    expect(cubit.state.request, request);
  });

  test('reset ignores an in-flight provider response', () async {
    final ai = _Ai();
    final pending = Completer<RequestInterpretation>();
    when(() => ai.interpret(any(), any(), recentMessages: any(named: 'recentMessages')))
        .thenAnswer((_) => pending.future);
    final cloud = AssistantCubit(ai, rooms, bookings, clock: () => now);
    addTearDown(cloud.close);
    final sending = cloud.send('find a room');
    cloud.reset();
    pending.complete(const RequestInterpretation(request));
    await sending;
    expect(cloud.state.request, const RoomRequest());
    expect(cloud.state.messages, isEmpty);
    verifyNever(() => rooms.getAvailableRoomIds(any(), any()));
  });

  test('unrecognized follow-up does not search using obsolete details', () async {
    await cubit.applyRequest(request);
    await cubit.send('please move this to some other day');
    expect(cubit.state.rooms, isEmpty);
    expect(cubit.state.messages.last.text, contains('could not understand'));
  });

  test('cloud context is bounded and reset removes previous conversation', () async {
    final ai = _Ai();
    final histories = <List<String>>[];
    when(() => ai.interpret(any(), any(), recentMessages: any(named: 'recentMessages'))).thenAnswer((invocation) async {
      histories.add(List<String>.from(invocation.namedArguments[#recentMessages] as List));
      return const RequestInterpretation(RoomRequest(), question: 'Which date?');
    });
    final cloud = AssistantCubit(ai, rooms, bookings, clock: () => now);
    addTearDown(cloud.close);
    for (var i = 0; i < 7; i++) {
      await cloud.send('$i${'x' * 650}');
    }
    expect(histories.last.length, 4);
    expect(histories.last.every((text) => text.length <= 600), isTrue);
    cloud.reset();
    await cloud.send('a fresh request');
    expect(histories.last, isEmpty);
  });
}
