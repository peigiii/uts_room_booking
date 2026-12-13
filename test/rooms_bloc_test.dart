import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uts_room_booking/data/models/room_model.dart';
import 'package:uts_room_booking/data/repositories/room_repository.dart';
import 'package:uts_room_booking/features/rooms/bloc/rooms_bloc.dart';

class MockRoomRepository extends Mock implements RoomRepository {}

const room = RoomModel(
  id: 'R001',
  name: 'Lecture Hall',
  buildingId: 'building-1',
  building: 'Block A',
  type: 'Lecture Hall',
  capacity: 100,
  facilities: ['Projector'],
  isActive: true,
);

void main() {
  late MockRoomRepository repository;
  setUp(() {
    repository = MockRoomRepository();
    registerFallbackValue(const RoomFilter());
  });

  blocTest<RoomsBloc, RoomsState>(
    'loads filtered rooms',
    setUp: () => when(() => repository.listRooms(any())).thenAnswer((_) async => [room]),
    build: () => RoomsBloc(repository),
    act: (bloc) => bloc.add(const RoomsRequested(RoomFilter(search: 'lecture', minCapacity: 40))),
    expect: () => [
      const RoomsState(RoomsStatus.loading),
      const RoomsState(RoomsStatus.loaded, rooms: [room]),
    ],
    verify: (_) {
      final filter = verify(() => repository.listRooms(captureAny())).captured.single as RoomFilter;
      expect(filter.search, 'lecture');
      expect(filter.minCapacity, 40);
    },
  );

  blocTest<RoomsBloc, RoomsState>(
    'reports empty results',
    setUp: () => when(() => repository.listRooms(any())).thenAnswer((_) async => []),
    build: () => RoomsBloc(repository),
    act: (bloc) => bloc.add(const RoomsRequested(RoomFilter())),
    expect: () => [const RoomsState(RoomsStatus.loading), const RoomsState(RoomsStatus.empty)],
  );

  blocTest<RoomsBloc, RoomsState>(
    'retries after a repository failure',
    setUp: () {
      var calls = 0;
      when(() => repository.listRooms(any())).thenAnswer((_) async {
        if (calls++ == 0) throw Exception('network');
        return [room];
      });
    },
    build: () => RoomsBloc(repository),
    act: (bloc) async {
      bloc.add(const RoomsRequested(RoomFilter(type: 'Lecture Hall')));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      bloc.add(const RoomsRetryRequested());
    },
    expect: () => [
      const RoomsState(RoomsStatus.loading),
      const RoomsState(RoomsStatus.error, message: 'Unable to load rooms. Check your connection and try again.'),
      const RoomsState(RoomsStatus.loading),
      const RoomsState(RoomsStatus.loaded, rooms: [room]),
    ],
    verify: (_) =>
        expect((verify(() => repository.listRooms(captureAny())).captured.last as RoomFilter).type, 'Lecture Hall'),
  );
}
