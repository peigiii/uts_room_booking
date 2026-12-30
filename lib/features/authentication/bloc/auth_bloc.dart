import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/auth_repository.dart';

enum AuthStatus { checking, authenticated, unauthenticated, loading, failure }

class AuthState extends Equatable {
  const AuthState(this.status, {this.profile, this.message});
  final AuthStatus status;
  final UserProfile? profile;
  final String? message;
  @override
  List<Object?> get props => [status, profile, message];
}

sealed class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

class AuthCheckRequested extends AuthEvent {
  const AuthCheckRequested();
}

class AuthSessionChanged extends AuthEvent {
  const AuthSessionChanged();
}

class AuthLoginRequested extends AuthEvent {
  const AuthLoginRequested(this.email, this.password);
  final String email, password;
  @override
  List<Object?> get props => [email, password];
}

class AuthRegisterRequested extends AuthEvent {
  const AuthRegisterRequested({
    required this.email,
    required this.password,
    required this.fullName,
    required this.studentStaffId,
    required this.role,
  });
  final String email, password, fullName, studentStaffId, role;
  @override
  List<Object?> get props => [email, password, fullName, studentStaffId, role];
}

class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

class AuthProfileUpdated extends AuthEvent {
  const AuthProfileUpdated(this.fullName, this.studentStaffId);
  final String fullName, studentStaffId;
  @override
  List<Object?> get props => [fullName, studentStaffId];
}

class _AuthStreamFailed extends AuthEvent {
  const _AuthStreamFailed();
}

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._repository) : super(const AuthState(AuthStatus.checking)) {
    // Serialize requests and session callbacks so a stale profile cannot undo logout.
    on<AuthEvent>(_handle, transformer: (events, mapper) => events.asyncExpand(mapper));
    _subscription = _repository.authChanges.listen(
      (_) => add(const AuthSessionChanged()),
      onError: (Object error, StackTrace stack) => add(const _AuthStreamFailed()),
    );
  }
  final AuthRepository _repository;
  late final StreamSubscription<void> _subscription;

  Future<void> _resolve(Emitter<AuthState> emit, {bool registration = false, bool sessionChange = false}) async {
    final profile = await _repository.loadProfile();
    if (profile?.role == 'admin' || profile?.isActive == false) {
      await _repository.logout();
      emit(
        AuthState(
          AuthStatus.failure,
          message: profile!.role == 'admin'
              ? 'Please use the Web Admin'
              : 'Your account is inactive. Please contact an administrator.',
        ),
      );
    } else if (profile != null) {
      emit(AuthState(AuthStatus.authenticated, profile: profile));
    } else if (!(sessionChange && state.status == AuthStatus.failure && state.profile == null)) {
      emit(
        AuthState(
          AuthStatus.unauthenticated,
          message: registration ? 'Account created. Check your email to confirm your account before logging in.' : null,
        ),
      );
    }
  }

  Future<void> _handle(AuthEvent event, Emitter<AuthState> emit) async {
    final previousProfile = state.profile;
    try {
      if (event is _AuthStreamFailed) {
        emit(
          AuthState(
            AuthStatus.failure,
            profile: previousProfile,
            message: 'Unable to refresh your session. Check your connection and try again.',
          ),
        );
        return;
      }
      if (event is AuthCheckRequested || event is AuthSessionChanged) {
        await _resolve(emit, sessionChange: event is AuthSessionChanged);
        return;
      }
      emit(AuthState(AuthStatus.loading, profile: previousProfile));
      if (event is AuthLoginRequested) {
        await _repository.login(event.email, event.password);
      } else if (event is AuthRegisterRequested) {
        await _repository.register(
          email: event.email,
          password: event.password,
          fullName: event.fullName,
          studentStaffId: event.studentStaffId,
          role: event.role,
        );
      } else if (event is AuthLogoutRequested) {
        await _repository.logout();
        emit(const AuthState(AuthStatus.unauthenticated));
        return;
      } else if (event is AuthProfileUpdated) {
        await _repository.updateProfile(fullName: event.fullName, studentStaffId: event.studentStaffId);
      }
      await _resolve(emit, registration: event is AuthRegisterRequested);
    } catch (error) {
      emit(
        AuthState(
          AuthStatus.failure,
          profile: previousProfile,
          message: error is AuthFailure
              ? error.message
              : error.toString().contains('Needs internet')
              ? error.toString()
              : 'Unable to complete the request. Check your connection and try again.',
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
