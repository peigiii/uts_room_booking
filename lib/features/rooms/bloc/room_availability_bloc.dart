import 'dart:async';

import '../../../core/campus_time.dart';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/cache/cached_repositories.dart';
import '../../connectivity/connectivity_cubit.dart';

import '../../../data/models/room_model.dart';
import '../../../data/repositories/room_repository.dart';

enum AvailabilityStatus { initial, loading, loaded, error }

class RoomAvailabilityState extends Equatable {
  const RoomAvailabilityState(this.status, {this.slots = const [], this.message});
  final AvailabilityStatus status;
  final List<BusySlot> slots;
  final String? message;
  @override
  List<Object?> get props => [status, slots, message];
}

sealed class RoomAvailabilityEvent {
  const RoomAvailabilityEvent();
}

class RoomAvailabilityRequested extends RoomAvailabilityEvent {
  const RoomAvailabilityRequested(this.roomId, this.date);
  final String roomId;
  final DateTime date;
}

class RoomAvailabilityRetryRequested extends RoomAvailabilityEvent {
  const RoomAvailabilityRetryRequested();
}

class RoomAvailabilityBloc extends Bloc<RoomAvailabilityEvent, RoomAvailabilityState> {
  RoomAvailabilityBloc(this._repository) : super(const RoomAvailabilityState(AvailabilityStatus.initial)) {
    if (_repository is CachedRoomRepository) {
      _connectivity = _repository.context.connectivity.stream
          .where((state) => state == Reachability.online)
          .listen((_) => add(const RoomAvailabilityRetryRequested()));
    }
    on<RoomAvailabilityRequested>((event, emit) => _load(event.roomId, event.date, emit));
    on<RoomAvailabilityRetryRequested>((event, emit) {
      if (_roomId != null && _date != null) {
        return _load(_roomId!, _date!, emit);
      }
    });
  }
  final RoomRepository _repository;
  String? _roomId;
  DateTime? _date;
  int _request = 0;
  StreamSubscription<Reachability>? _connectivity;

  Future<void> _load(String roomId, DateTime date, Emitter<RoomAvailabilityState> emit) async {
    _roomId = roomId;
    _date = date;
    final request = ++_request;
    emit(const RoomAvailabilityState(AvailabilityStatus.loading));
    try {
      final from = campusDateTime(date.year, date.month, date.day);
      final to = campusDateTime(date.year, date.month, date.day + 1);
      final slots = await _repository.getBusySlots(roomId, from, to);
      if (request != _request) return;
      emit(RoomAvailabilityState(AvailabilityStatus.loaded, slots: slots));
    } catch (error) {
      if (request != _request) return;
      emit(
        RoomAvailabilityState(
          AvailabilityStatus.error,
          message: error.toString().contains('Needs internet')
              ? 'Needs internet to show current availability.'
              : 'Unable to load availability. Check your connection and try again.',
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    await _connectivity?.cancel();
    await super.close();
  }
}
