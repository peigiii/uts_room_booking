import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uts_room_booking/data/repositories/auth_repository.dart';
import 'package:uts_room_booking/features/authentication/bloc/auth_bloc.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

const profile = UserProfile(
  id: 'user-1',
  email: 'student@example.com',
  fullName: 'Test Student',
  studentStaffId: 'S001',
  role: 'student',
  isActive: true,
);

void main() {
  late MockAuthRepository repository;
  late StreamController<void> changes;
  setUp(() {
    repository = MockAuthRepository();
    changes = StreamController<void>.broadcast();
    when(() => repository.authChanges).thenAnswer((_) => changes.stream);
  });
  tearDown(() => changes.close());

  blocTest<AuthBloc, AuthState>(
    'login succeeds and loads database profile',
    setUp: () {
      when(() => repository.login('student@example.com', 'password')).thenAnswer((_) async {});
      when(() => repository.loadProfile()).thenAnswer((_) async => profile);
    },
    build: () => AuthBloc(repository),
    act: (bloc) => bloc.add(const AuthLoginRequested('student@example.com', 'password')),
    expect: () => [const AuthState(AuthStatus.loading), const AuthState(AuthStatus.authenticated, profile: profile)],
  );
  blocTest<AuthBloc, AuthState>(
    'wrong password gives friendly failure',
    setUp: () =>
        when(() => repository.login('student@example.com', 'wrong'))
            .thenThrow(const AuthFailure('Incorrect email or password.')),
    build: () => AuthBloc(repository),
    act: (bloc) => bloc.add(const AuthLoginRequested('student@example.com', 'wrong')),
    expect: () => [
      const AuthState(AuthStatus.loading),
      const AuthState(AuthStatus.failure, message: 'Incorrect email or password.'),
    ],
  );
  blocTest<AuthBloc, AuthState>(
    'logout clears authenticated profile',
    setUp: () => when(() => repository.logout()).thenAnswer((_) async {}),
    build: () => AuthBloc(repository),
    seed: () => const AuthState(AuthStatus.authenticated, profile: profile),
    act: (bloc) => bloc.add(const AuthLogoutRequested()),
    expect: () => [const AuthState(AuthStatus.loading, profile: profile), const AuthState(AuthStatus.unauthenticated)],
    verify: (_) => verify(() => repository.logout()).called(1),
  );
  blocTest<AuthBloc, AuthState>(
    'restores persisted session',
    setUp: () => when(() => repository.loadProfile()).thenAnswer((_) async => profile),
    build: () => AuthBloc(repository),
    act: (bloc) => bloc.add(const AuthCheckRequested()),
    expect: () => [const AuthState(AuthStatus.authenticated, profile: profile)],
  );
  blocTest<AuthBloc, AuthState>(
    'session sign-out removes profile',
    setUp: () => when(() => repository.loadProfile()).thenAnswer((_) async => null),
    build: () => AuthBloc(repository),
    seed: () => const AuthState(AuthStatus.authenticated, profile: profile),
    act: (_) => changes.add(null),
    expect: () => [const AuthState(AuthStatus.unauthenticated)],
  );
  blocTest<AuthBloc, AuthState>(
    'admin signs out and retains Web Admin message after callback',
    setUp: () {
      var signedOut = false;
      when(() => repository.loadProfile()).thenAnswer(
        (_) async => signedOut
            ? null
            : const UserProfile(
                id: 'admin',
                email: 'admin@example.com',
                fullName: 'Admin',
                studentStaffId: '',
                role: 'admin',
                isActive: true,
              ),
      );
      when(() => repository.logout()).thenAnswer((_) async {
        signedOut = true;
        changes.add(null);
      });
    },
    build: () => AuthBloc(repository),
    act: (bloc) => bloc.add(const AuthCheckRequested()),
    expect: () => [const AuthState(AuthStatus.failure, message: 'Please use the Web Admin')],
    verify: (_) => verify(() => repository.logout()).called(1),
  );
  blocTest<AuthBloc, AuthState>(
    'registration passes all trigger metadata through repository',
    setUp: () {
      when(
        () => repository.register(
          email: 'student@example.com',
          password: 'password',
          fullName: 'Test Student',
          studentStaffId: 'S001',
          role: 'student',
        ),
      ).thenAnswer((_) async {});
      when(() => repository.loadProfile()).thenAnswer((_) async => null);
    },
    build: () => AuthBloc(repository),
    act: (bloc) => bloc.add(
      const AuthRegisterRequested(
        email: 'student@example.com',
        password: 'password',
        fullName: 'Test Student',
        studentStaffId: 'S001',
        role: 'student',
      ),
    ),
    expect: () => [
      const AuthState(AuthStatus.loading),
      const AuthState(
        AuthStatus.unauthenticated,
        message: 'Account created. Check your email to confirm your account before logging in.',
      ),
    ],
    verify: (_) => verify(
      () => repository.register(
        email: 'student@example.com',
        password: 'password',
        fullName: 'Test Student',
        studentStaffId: 'S001',
        role: 'student',
      ),
    ).called(1),
  );
}
