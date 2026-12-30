import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uts_room_booking/data/models/room_model.dart';
import 'package:uts_room_booking/data/repositories/room_repository.dart';
import 'package:uts_room_booking/features/location/location_service.dart';
import 'package:uts_room_booking/features/rooms/bloc/nearest_rooms_bloc.dart';

class MockRoomRepository extends Mock implements RoomRepository {}

const near = RoomModel(
  id: 'near',
  name: 'Near',
  buildingId: 'b',
  building: 'B',
  type: 'Classroom',
  capacity: 20,
  facilities: [],
  isActive: true,
  latitude: 0.001,
  longitude: 0,
);
const far = RoomModel(
  id: 'far',
  name: 'Far',
  buildingId: 'b',
  building: 'B',
  type: 'Classroom',
  capacity: 20,
  facilities: [],
  isActive: true,
  latitude: 0.01,
  longitude: 0,
);
const missing = RoomModel(
  id: 'missing',
  name: 'Missing',
  buildingId: 'b',
  building: 'B',
  type: 'Classroom',
  capacity: 20,
  facilities: [],
  isActive: true,
);

void main() {
  late MockRoomRepository repository;
  final start = DateTime.utc(2026, 11, 26, 1);
  final end = start.add(const Duration(hours: 1));
  setUp(() {
    repository = MockRoomRepository();
    registerFallbackValue(DateTime.utc(2000));
  });

  blocTest<NearestRoomsBloc, NearestState>(
    'one availability call filters and ranks rooms',
    setUp: () =>
        when(() => repository.getAvailableRoomIds(any(), any())).thenAnswer((_) async => {'near', 'far', 'missing'}),
    build: () => NearestRoomsBloc(repository),
    act: (bloc) => bloc.add(NearestRequested(const [far, missing, near], const CampusPosition(0, 0), start, end)),
    expect: () => [
      const NearestState(NearestStatus.loading),
      const NearestState(NearestStatus.loaded, rooms: [near, far, missing]),
    ],
    verify: (_) => verify(() => repository.getAvailableRoomIds(start, end)).called(1),
  );

  blocTest<NearestRoomsBloc, NearestState>(
    'availability works without location and keeps rooms without coordinates',
    setUp: () => when(() => repository.getAvailableRoomIds(any(), any())).thenAnswer((_) async => {'near', 'missing'}),
    build: () => NearestRoomsBloc(repository),
    act: (bloc) => bloc.add(NearestRequested(const [far, missing, near], null, start, end)),
    expect: () => [
      const NearestState(NearestStatus.loading),
      const NearestState(NearestStatus.loaded, rooms: [missing, near]),
    ],
  );

  blocTest<NearestRoomsBloc, NearestState>(
    'reports RPC failure',
    setUp: () => when(() => repository.getAvailableRoomIds(any(), any())).thenThrow(Exception('offline')),
    build: () => NearestRoomsBloc(repository),
    act: (bloc) => bloc.add(NearestRequested(const [near], const CampusPosition(0, 0), start, end)),
    expect: () => [
      const NearestState(NearestStatus.loading),
      const NearestState(NearestStatus.error, message: 'Unable to check available rooms. Try again.'),
    ],
  );
}
