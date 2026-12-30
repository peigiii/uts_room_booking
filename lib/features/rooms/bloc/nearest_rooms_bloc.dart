import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/cache/cached_repositories.dart';
import '../../connectivity/connectivity_cubit.dart';

import '../../../data/models/room_model.dart';
import '../../../data/repositories/room_repository.dart';
import '../../location/location_service.dart';
import '../../location/room_distance.dart';

enum NearestStatus { initial, loading, loaded, error }

class NearestState extends Equatable {
  const NearestState(this.status, {this.rooms = const [], this.message});
  final NearestStatus status;
  final List<RoomModel> rooms;
  final String? message;
  @override
  List<Object?> get props => [status, rooms, message];
}

sealed class NearestEvent {
  const NearestEvent();
}

class NearestRequested extends NearestEvent {
  const NearestRequested(this.rooms, this.origin, this.start, this.end);
  final List<RoomModel> rooms;
  final CampusPosition? origin;
  final DateTime start, end;
}

class NearestRoomsBloc extends Bloc<NearestEvent, NearestState> {
  NearestRoomsBloc(this._rooms) : super(const NearestState(NearestStatus.initial)) {
    if (_rooms is CachedRoomRepository) {
      _connectivity = _rooms.context.connectivity.stream.where((state) => state == Reachability.online).listen((_) {
        if (_lastRequest != null) add(_lastRequest!);
      });
    }
    on<NearestRequested>((event, emit) async {
      final request = ++_request;
      _lastRequest = event;
      emit(const NearestState(NearestStatus.loading));
      try {
        final ids = await _rooms.getAvailableRoomIds(event.start, event.end);
        if (request != _request) return;
        final available = event.rooms.where((room) => ids.contains(room.id)).toList();
        final origin = event.origin;
        final results = origin == null
            ? available
            : [...rankAvailableRooms(available, ids, origin), ...available.where((room) => roomPosition(room) == null)];
        emit(NearestState(NearestStatus.loaded, rooms: results));
      } catch (error) {
        if (request != _request) return;
        emit(
          NearestState(
            NearestStatus.error,
            message: error.toString().contains('Needs internet')
                ? 'Needs internet to show nearest available rooms.'
                : 'Unable to check available rooms. Try again.',
          ),
        );
      }
    });
  }
  final RoomRepository _rooms;
  NearestRequested? _lastRequest;
  int _request = 0;
  StreamSubscription<Reachability>? _connectivity;
  @override
  Future<void> close() async {
    await _connectivity?.cancel();
    await super.close();
  }
}
