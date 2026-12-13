import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/app_notification.dart';
import '../../../data/repositories/notification_repository.dart';

enum NotificationsPhase { loading, ready, error }

class NotificationsState extends Equatable {
  const NotificationsState({
    this.phase = NotificationsPhase.loading,
    this.items = const [],
    this.busy = false,
    this.message,
  });
  final NotificationsPhase phase;
  final List<AppNotification> items;
  final bool busy;
  final String? message;
  int get unreadCount => items.where((n) => !n.isRead).length;
  @override
  List<Object?> get props => [phase, items, busy, message];
}

sealed class NotificationsEvent {
  const NotificationsEvent();
}

class NotificationsStarted extends NotificationsEvent {
  const NotificationsStarted();
}

class NotificationsRetry extends NotificationsEvent {
  const NotificationsRetry();
}

class NotificationMarkRead extends NotificationsEvent {
  const NotificationMarkRead(this.id);
  final String id;
}

class NotificationsMarkAllRead extends NotificationsEvent {
  const NotificationsMarkAllRead();
}

class _NotificationsReceived extends NotificationsEvent {
  const _NotificationsReceived(this.items);
  final List<AppNotification> items;
}

class _NotificationsFailed extends NotificationsEvent {
  const _NotificationsFailed();
}

class NotificationsBloc extends Bloc<NotificationsEvent, NotificationsState> {
  NotificationsBloc(this.repository) : super(const NotificationsState()) {
    on<NotificationsStarted>((event, emit) => _start(emit));
    on<NotificationsRetry>((event, emit) async {
      emit(const NotificationsState());
      try {
        add(_NotificationsReceived(await repository.listMyNotifications()));
      } catch (_) {
        add(const _NotificationsFailed());
      }
    });
    on<_NotificationsReceived>(
      (event, emit) => emit(NotificationsState(phase: NotificationsPhase.ready, items: event.items, busy: _writing)),
    );
    on<_NotificationsFailed>(
      (event, emit) => emit(NotificationsState(phase: NotificationsPhase.error, items: state.items)),
    );
    on<NotificationMarkRead>((event, emit) async {
      if (_writing) return;
      _writing = true;
      emit(NotificationsState(phase: state.phase, items: state.items, busy: true));
      try {
        await repository.markRead(event.id);
        emit(
          NotificationsState(
            phase: NotificationsPhase.ready,
            items: state.items.map((n) => n.id == event.id ? n.read() : n).toList(),
            message: 'Notification marked as read.',
          ),
        );
      } catch (e) {
        emit(
          NotificationsState(
            phase: state.phase,
            items: state.items,
            message: e.toString().contains('Needs internet') ? e.toString() : 'Unable to update notification.',
          ),
        );
      } finally {
        _writing = false;
      }
    });
    on<NotificationsMarkAllRead>((event, emit) async {
      if (_writing) return;
      _writing = true;
      final existingIds = state.items.map((item) => item.id).toSet();
      emit(NotificationsState(phase: state.phase, items: state.items, busy: true));
      try {
        await repository.markAllRead();
        emit(
          NotificationsState(
            phase: NotificationsPhase.ready,
            items: state.items.map((n) => existingIds.contains(n.id) ? n.read() : n).toList(),
            message: 'All notifications marked as read.',
          ),
        );
      } catch (e) {
        emit(
          NotificationsState(
            phase: state.phase,
            items: state.items,
            message: e.toString().contains('Needs internet') ? e.toString() : 'Unable to update notifications.',
          ),
        );
      } finally {
        _writing = false;
      }
    });
  }
  final NotificationRepository repository;
  bool _writing = false;
  StreamSubscription<List<AppNotification>>? _subscription;
  Future<void> _start(Emitter<NotificationsState> emit) async {
    await _subscription?.cancel();
    emit(const NotificationsState());
    _subscription = repository.watchMyNotifications().listen(
      (items) => add(_NotificationsReceived(items)),
      onError: (Object _) => add(const _NotificationsFailed()),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await super.close();
  }
}
