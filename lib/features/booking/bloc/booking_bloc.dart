import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/booking.dart';
import '../../../data/repositories/booking_repository.dart';

enum BookingPhase { initial, loading, ready, submitting, uploadedWithErrors, failure }

class BookingState extends Equatable {
  const BookingState({
    this.phase = BookingPhase.initial,
    this.bookings = const [],
    this.current,
    this.message,
    this.rules,
    this.uploadedFileNames = const {},
  });
  final BookingPhase phase;
  final List<Booking> bookings;
  final Booking? current;
  final BookingRules? rules;
  final String? message;
  final Set<String> uploadedFileNames;
  BookingState copyWith({
    BookingPhase? phase,
    List<Booking>? bookings,
    Booking? current,
    BookingRules? rules,
    String? message,
    bool clearCurrent = false,
    Set<String>? uploadedFileNames,
  }) => BookingState(
    phase: phase ?? this.phase,
    bookings: bookings ?? this.bookings,
    current: clearCurrent ? null : current ?? this.current,
    rules: rules ?? this.rules,
    message: message,
    uploadedFileNames: uploadedFileNames ?? this.uploadedFileNames,
  );
  @override
  List<Object?> get props => [phase, bookings, current, rules, message, uploadedFileNames];
}

class BookingCubit extends Cubit<BookingState> {
  BookingCubit(this.repository) : super(const BookingState());
  final BookingRepository repository;
  StreamSubscription<List<Booking>>? _live;
  String? _detailId;
  bool _history = false, _mutating = false;
  bool _creating = false, _uploading = false;
  int _readVersion = 0;

  void watch() {
    _live ??= repository.watchMyBookings().listen(
      (bookings) {
        if (isClosed || _mutating) return;
        final id = _detailId;
        if (id != null) {
          final matching = bookings.where((booking) => booking.id == id).firstOrNull;
          if (matching == null) return;
          ++_readVersion;
          emit(state.copyWith(phase: BookingPhase.ready, current: matching));
        } else {
          ++_readVersion;
          emit(
            state.copyWith(
              phase: BookingPhase.ready,
              bookings: _history ? bookings.where((booking) => !booking.isActiveAt(DateTime.now())).toList() : bookings,
            ),
          );
        }
      },
      onError: (Object _) {
        if (isClosed || _mutating) return;
        emit(
          state.copyWith(
            phase: state.current == null && state.bookings.isEmpty ? BookingPhase.failure : BookingPhase.ready,
            message: 'Unable to refresh bookings. Pull to refresh.',
          ),
        );
      },
    );
  }

  String _message(Object error) => error.toString().replaceFirst('Exception: ', '');

  Future<void> load({bool history = false}) async {
    _history = history;
    _detailId = null;
    final version = ++_readVersion;
    emit(state.copyWith(phase: BookingPhase.loading, clearCurrent: true));
    try {
      final bookings = history ? await repository.history() : await repository.listMyBookings();
      if (isClosed || version != _readVersion) return;
      emit(state.copyWith(phase: BookingPhase.ready, bookings: bookings));
    } catch (e) {
      if (!isClosed && version == _readVersion) emit(state.copyWith(phase: BookingPhase.failure, message: _message(e)));
    }
  }

  Future<void> loadOne(String id) async {
    final changed = _detailId != id;
    _detailId = id;
    final version = ++_readVersion;
    emit(state.copyWith(phase: BookingPhase.loading, clearCurrent: changed));
    try {
      final booking = await repository.getBooking(id);
      if (isClosed || version != _readVersion) return;
      emit(state.copyWith(phase: BookingPhase.ready, current: booking, clearCurrent: booking == null));
    } catch (e) {
      if (!isClosed && version == _readVersion) emit(state.copyWith(phase: BookingPhase.failure, message: _message(e)));
    }
  }

  Future<void> loadRules() async {
    emit(state.copyWith(phase: BookingPhase.loading));
    try {
      emit(
        state.copyWith(
          phase: BookingPhase.ready,
          rules: await repository.getRules(),
          bookings: await repository.listMyBookings(),
        ),
      );
    } catch (e) {
      emit(state.copyWith(phase: BookingPhase.failure, message: _message(e)));
    }
  }

  Future<void> create({
    required String roomId,
    required DateTime start,
    required DateTime end,
    required String purpose,
    required int attendees,
    required List<BookingFile> files,
  }) async {
    if (isClosed || _creating || _uploading || state.current != null) return;
    final rules = state.rules;
    if (rules == null) {
      emit(state.copyWith(phase: BookingPhase.failure, message: 'Booking rules are unavailable.'));
      return;
    }
    final active = state.bookings
        .where((b) => {'pending', 'approved'}.contains(b.status) && b.end.isAfter(DateTime.now()))
        .length;
    final validation = rules.validate(start: start, end: end, activeCount: active);
    if (validation != null) {
      emit(state.copyWith(phase: BookingPhase.failure, message: validation));
      return;
    }
    if (state.bookings.any(
      (b) =>
          b.roomId == roomId &&
          {'pending', 'approved'}.contains(b.status) &&
          b.start.isBefore(end) &&
          b.end.isAfter(start),
    )) {
      emit(state.copyWith(phase: BookingPhase.failure, message: 'You already booked this room for that time.'));
      return;
    }
    _creating = true;
    emit(state.copyWith(phase: BookingPhase.submitting));
    try {
      final booking = await repository.createBooking(
        roomId: roomId,
        start: start,
        end: end,
        purpose: purpose,
        attendees: attendees,
      );
      if (isClosed) return;
      emit(state.copyWith(phase: BookingPhase.ready, current: booking));
      await _uploadRemaining(files);
    } catch (e) {
      if (!isClosed) emit(state.copyWith(phase: BookingPhase.failure, message: _message(e)));
    } finally {
      _creating = false;
    }
  }

  Future<void> uploadRemaining(List<BookingFile> files) async {
    if (isClosed || _creating || _uploading) return;
    await _uploadRemaining(files);
  }

  Future<void> _uploadRemaining(List<BookingFile> files) async {
    var booking = state.current;
    if (booking == null || isClosed || _uploading) return;
    _uploading = true;
    emit(state.copyWith(phase: BookingPhase.submitting));
    try {
      for (final file in files) {
        if (state.uploadedFileNames.contains(file.name) || booking!.documents.any((d) => d.fileName == file.name)) {
          continue;
        }
        await repository.uploadDocument(booking, file);
        if (isClosed) return;
        emit(state.copyWith(uploadedFileNames: {...state.uploadedFileNames, file.name}));
        booking = await repository.getBooking(booking.id) ?? booking;
        if (isClosed) return;
      }
      emit(state.copyWith(phase: BookingPhase.ready, current: booking, message: 'Booking request submitted.'));
    } catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          phase: BookingPhase.uploadedWithErrors,
          current: booking,
          message:
              'Request saved. Some document updates could not be completed: ${_message(e)}. Retry upload or view your saved request.',
        ),
      );
    } finally {
      _uploading = false;
    }
  }

  Future<void> cancel(String id) async {
    await _mutate(id, () => repository.cancel(id), 'Booking cancelled.', statusAfterWrite: 'cancelled');
  }

  Future<void> checkIn(String id) async {
    await _mutate(id, () => repository.checkIn(id), 'Checked in.');
  }

  Future<void> checkOut(String id) async {
    await _mutate(id, () => repository.checkOut(id), 'Checked out.');
  }

  Future<void> _mutate(
    String id,
    Future<dynamic> Function() operation,
    String success, {
    String? statusAfterWrite,
  }) async {
    if (_mutating || state.phase == BookingPhase.submitting || isClosed) return;
    _mutating = true;
    ++_readVersion;
    emit(state.copyWith(phase: BookingPhase.submitting));
    try {
      final previous = state.current?.id == id
          ? state.current
          : state.bookings.where((booking) => booking.id == id).firstOrNull;
      final result = await operation();
      if (isClosed) return;
      final saved = result is Booking
          ? result
          : statusAfterWrite == null
          ? null
          : previous?.withStatus(statusAfterWrite);
      List<Booking> bookings;
      Booking? current;
      var refreshed = true;
      try {
        bookings = await repository.listMyBookings();
        current = saved ?? await repository.getBooking(id);
      } catch (_) {
        bookings = state.bookings;
        current = saved ?? state.current;
        refreshed = false;
      }
      if (isClosed) return;
      if (saved != null) bookings = [for (final booking in bookings) booking.id == id ? saved : booking];
      emit(
        state.copyWith(
          phase: BookingPhase.ready,
          bookings: bookings,
          current: current,
          clearCurrent: current == null,
          message: refreshed ? success : '$success Latest updates could not be loaded. Pull to refresh.',
        ),
      );
    } catch (e) {
      if (!isClosed) emit(state.copyWith(phase: BookingPhase.failure, message: _message(e)));
    } finally {
      _mutating = false;
    }
  }

  @override
  Future<void> close() async {
    ++_readVersion;
    await _live?.cancel();
    await super.close();
  }
}
