import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/booking.dart';
import '../../../data/models/app_notification.dart';
import '../../../data/repositories/booking_repository.dart';
import '../../../data/repositories/notification_repository.dart';

enum DashboardPhase { loading, ready, error }

class DashboardState extends Equatable {
  const DashboardState({this.phase = DashboardPhase.loading, this.bookings = const [], this.unreadCount = 0});
  final DashboardPhase phase;
  final List<Booking> bookings;
  final int unreadCount;
  List<Booking> get upcoming =>
      bookings.where((b) => {'pending', 'approved'}.contains(b.status) && b.start.isAfter(DateTime.now())).toList()
        ..sort((a, b) => a.start.compareTo(b.start));
  int get pendingCount => bookings.where((b) => b.status == 'pending' && b.end.isAfter(DateTime.now())).length;
  int get approvedCount => bookings.where((b) => b.status == 'approved' && b.end.isAfter(DateTime.now())).length;
  int get upcomingCount => upcoming.length;
  List<Booking> activeAt(DateTime now) =>
      bookings.where((b) => b.isActiveAt(now)).toList()..sort((a, b) => a.start.compareTo(b.start));
  Booking? nextActionAt(DateTime now) {
    int priority(Booking b) => b.canCheckOutAt(now)
        ? 0
        : b.canCheckInAt(now)
        ? 1
        : b.status == 'approved'
        ? 2
        : 3;
    final active = activeAt(now)
      ..sort((a, b) {
        final difference = priority(a).compareTo(priority(b));
        return difference == 0 ? a.start.compareTo(b.start) : difference;
      });
    return active.isEmpty ? null : active.first;
  }

  @override
  List<Object?> get props => [phase, bookings, unreadCount];
}

sealed class DashboardEvent {
  const DashboardEvent();
}

class DashboardStarted extends DashboardEvent {
  const DashboardStarted();
}

class DashboardRetry extends DashboardEvent {
  const DashboardRetry();
}

class _BookingsReceived extends DashboardEvent {
  const _BookingsReceived(this.items);
  final List<Booking> items;
}

class _NotificationsReceived extends DashboardEvent {
  const _NotificationsReceived(this.items);
  final List<AppNotification> items;
}

class _DashboardFailed extends DashboardEvent {
  const _DashboardFailed();
}

class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  DashboardBloc(this.bookingRepository, this.notificationRepository) : super(const DashboardState()) {
    on<DashboardStarted>((event, emit) => _start(emit));
    on<DashboardRetry>((event, emit) => _start(emit));
    on<_BookingsReceived>((event, emit) {
      _bookingsLoaded = true;
      emit(DashboardState(phase: _ready, bookings: event.items, unreadCount: state.unreadCount));
    });
    on<_NotificationsReceived>((event, emit) {
      _notificationsLoaded = true;
      emit(
        DashboardState(
          phase: _ready,
          bookings: state.bookings,
          unreadCount: event.items.where((n) => !n.isRead).length,
        ),
      );
    });
    on<_DashboardFailed>(
      (event, emit) =>
          emit(DashboardState(phase: DashboardPhase.error, bookings: state.bookings, unreadCount: state.unreadCount)),
    );
  }
  final BookingRepository bookingRepository;
  final NotificationRepository notificationRepository;
  bool _bookingsLoaded = false, _notificationsLoaded = false;
  DashboardPhase get _ready => _bookingsLoaded && _notificationsLoaded ? DashboardPhase.ready : DashboardPhase.loading;
  StreamSubscription<List<Booking>>? _bookingsSub;
  StreamSubscription<List<AppNotification>>? _notificationsSub;
  Future<void> _start(Emitter<DashboardState> emit) async {
    await _bookingsSub?.cancel();
    await _notificationsSub?.cancel();
    _bookingsLoaded = false;
    _notificationsLoaded = false;
    emit(const DashboardState());
    _bookingsSub = bookingRepository.watchMyBookings().listen(
      (items) => add(_BookingsReceived(items)),
      onError: (Object _) => add(const _DashboardFailed()),
    );
    _notificationsSub = notificationRepository.watchMyNotifications().listen(
      (items) => add(_NotificationsReceived(items)),
      onError: (Object _) => add(const _DashboardFailed()),
    );
  }

  @override
  Future<void> close() async {
    await _bookingsSub?.cancel();
    await _notificationsSub?.cancel();
    await super.close();
  }
}
