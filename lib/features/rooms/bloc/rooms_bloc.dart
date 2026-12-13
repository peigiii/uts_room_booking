import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/cache/cached_repositories.dart';
import '../../connectivity/connectivity_cubit.dart';

import '../../../data/models/room_model.dart';
import '../../../data/repositories/room_repository.dart';

enum RoomsStatus { initial, loading, loaded, empty, error }

class RoomsState extends Equatable {
  const RoomsState(this.status, {this.rooms = const [], this.message});
  final RoomsStatus status;
  final List<RoomModel> rooms;
  final String? message;
  @override
  List<Object?> get props => [status, rooms, message];
}

sealed class RoomsEvent {
  const RoomsEvent();
}

class RoomsRequested extends RoomsEvent {
  const RoomsRequested(this.filter);
  final RoomFilter filter;
}

class RoomsRetryRequested extends RoomsEvent {
  const RoomsRetryRequested();
}

class RoomsBloc extends Bloc<RoomsEvent, RoomsState> {
  RoomsBloc(this._repository) : super(const RoomsState(RoomsStatus.initial)) {
    on<RoomsRequested>((event, emit) => _load(event.filter, emit));
    on<RoomsRetryRequested>((event, emit) => _load(_filter, emit));
    if (_repository is CachedRoomRepository) {
      final context = _repository.context;
      _updates = context.updates.stream
          .where((kind) => kind == 'rooms')
          .listen((_) => add(const RoomsRetryRequested()));
      _connectivity = context.connectivity.stream
          .where((state) => state == Reachability.online)
          .listen((_) => add(const RoomsRetryRequested()));
    }
  }
  final RoomRepository _repository;
  RoomFilter _filter = const RoomFilter();
  int _request = 0;
  StreamSubscription<String>? _updates;
  StreamSubscription<Reachability>? _connectivity;

  Future<void> _load(RoomFilter filter, Emitter<RoomsState> emit) async {
    _filter = filter;
    final request = ++_request;
    emit(const RoomsState(RoomsStatus.loading));
    try {
      final rooms = await _repository.listRooms(filter);
      if (request != _request) return;
      emit(RoomsState(rooms.isEmpty ? RoomsStatus.empty : RoomsStatus.loaded, rooms: rooms));
    } catch (_) {
      if (request != _request) return;
      emit(const RoomsState(RoomsStatus.error, message: 'Unable to load rooms. Check your connection and try again.'));
    }
  }

  @override
  Future<void> close() async {
    await _updates?.cancel();
    await _connectivity?.cancel();
    await super.close();
  }
}
