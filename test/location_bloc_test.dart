import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uts_room_booking/features/location/location_bloc.dart';
import 'package:uts_room_booking/features/location/location_service.dart';

class MockLocationService extends Mock implements LocationService {}

const fallback = CampusPosition(2.3, 111.8);

void main() {
  late MockLocationService service;
  setUp(() => service = MockLocationService());

  blocTest<LocationBloc, LocationState>(
    'uses GPS when granted',
    setUp: () {
      when(() => service.requestAccess()).thenAnswer((_) async => LocationPermissionState.granted);
      when(() => service.currentPosition()).thenAnswer((_) async => const CampusPosition(2.4, 111.9));
    },
    build: () => LocationBloc(service, fallback),
    act: (bloc) => bloc.add(const LocationRequested()),
    expect: () => [
      const LocationState(LocationStatus.loading),
      isA<LocationState>()
          .having((s) => s.status, 'status', LocationStatus.ready)
          .having((s) => s.position!.latitude, 'latitude', 2.4),
    ],
  );

  for (final permission in [
    LocationPermissionState.denied,
    LocationPermissionState.permanentlyDenied,
    LocationPermissionState.serviceDisabled,
  ]) {
    blocTest<LocationBloc, LocationState>(
      'falls back for $permission',
      setUp: () => when(() => service.requestAccess()).thenAnswer((_) async => permission),
      build: () => LocationBloc(service, fallback),
      act: (bloc) => bloc.add(const LocationRequested()),
      expect: () => [
        const LocationState(LocationStatus.loading),
        isA<LocationState>()
            .having((s) => s.status, 'status', LocationStatus.fallback)
            .having((s) => s.position!.latitude, 'fallback latitude', fallback.latitude)
            .having(
              (s) => s.permanentlyDenied,
              'settings flag',
              permission == LocationPermissionState.permanentlyDenied,
            ),
      ],
    );
  }

  blocTest<LocationBloc, LocationState>(
    'falls back on GPS timeout or error',
    setUp: () {
      when(() => service.requestAccess()).thenAnswer((_) async => LocationPermissionState.granted);
      when(() => service.currentPosition()).thenThrow(Exception('GPS unavailable'));
    },
    build: () => LocationBloc(service, fallback),
    act: (bloc) => bloc.add(const LocationRequested()),
    expect: () => [
      const LocationState(LocationStatus.loading),
      isA<LocationState>().having((s) => s.status, 'status', LocationStatus.fallback),
    ],
  );
}
