import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uts_room_booking/core/campus_time.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uts_room_booking/data/models/room_model.dart';
import 'package:uts_room_booking/data/repositories/room_repository.dart';
import 'package:uts_room_booking/features/rooms/bloc/room_availability_bloc.dart';

class MockRoomRepository extends Mock implements RoomRepository {}

void main() {
  late MockRoomRepository repository;
  final day = DateTime(2026, 11, 25);
  final busy = BusySlot(DateTime(2026, 11, 25, 9, 30), DateTime(2026, 11, 25, 10, 30));

  setUp(() => repository = MockRoomRepository());

  blocTest<RoomAvailabilityBloc, RoomAvailabilityState>(
    'loads busy intervals for the selected local day',
    setUp: () => when(() => repository.getBusySlots(any(), any(), any())).thenAnswer((_) async => [busy]),
    build: () => RoomAvailabilityBloc(repository),
    act: (bloc) => bloc.add(RoomAvailabilityRequested('R001', day)),
    expect: () => [
      const RoomAvailabilityState(AvailabilityStatus.loading),
      RoomAvailabilityState(AvailabilityStatus.loaded, slots: [busy]),
    ],
    verify: (_) =>
        verify(() => repository.getBusySlots('R001', campusDateTime(2026, 11, 25), campusDateTime(2026, 11, 26)))
            .called(1),
  );

  blocTest<RoomAvailabilityBloc, RoomAvailabilityState>(
    'empty intervals are still a loaded day',
    setUp: () => when(() => repository.getBusySlots(any(), any(), any())).thenAnswer((_) async => []),
    build: () => RoomAvailabilityBloc(repository),
    act: (bloc) => bloc.add(RoomAvailabilityRequested('R001', day)),
    expect: () => [
      const RoomAvailabilityState(AvailabilityStatus.loading),
      const RoomAvailabilityState(AvailabilityStatus.loaded),
    ],
  );

  blocTest<RoomAvailabilityBloc, RoomAvailabilityState>(
    'retries the chosen date after a failure',
    setUp: () {
      var calls = 0;
      when(() => repository.getBusySlots(any(), any(), any())).thenAnswer((_) async {
        if (calls++ == 0) throw Exception('network');
        return [busy];
      });
    },
    build: () => RoomAvailabilityBloc(repository),
    act: (bloc) async {
      bloc.add(RoomAvailabilityRequested('R001', day));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      bloc.add(const RoomAvailabilityRetryRequested());
    },
    expect: () => [
      const RoomAvailabilityState(AvailabilityStatus.loading),
      const RoomAvailabilityState(
        AvailabilityStatus.error,
        message: 'Unable to load availability. Check your connection and try again.',
      ),
      const RoomAvailabilityState(AvailabilityStatus.loading),
      RoomAvailabilityState(AvailabilityStatus.loaded, slots: [busy]),
    ],
    verify: (_) => verify(() => repository.getBusySlots('R001', any(), any())).called(2),
  );
}
