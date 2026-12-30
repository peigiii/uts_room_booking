import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'location_service.dart';

enum LocationStatus { initial, loading, ready, fallback }

class LocationState extends Equatable {
  const LocationState(this.status, {this.position, this.reason, this.permanentlyDenied = false});
  final LocationStatus status;
  final CampusPosition? position;
  final String? reason;
  final bool permanentlyDenied;
  @override
  List<Object?> get props => [status, position?.latitude, position?.longitude, reason, permanentlyDenied];
}

sealed class LocationEvent {
  const LocationEvent();
}

class LocationRequested extends LocationEvent {
  const LocationRequested();
}

class LocationSettingsRequested extends LocationEvent {
  const LocationSettingsRequested();
}

class LocationBloc extends Bloc<LocationEvent, LocationState> {
  LocationBloc(this._service, this._fallback) : super(const LocationState(LocationStatus.initial)) {
    on<LocationRequested>(_load);
    on<LocationSettingsRequested>((event, emit) async {
      await _service.openSettings();
    });
  }
  final LocationService _service;
  final CampusPosition _fallback;

  Future<void> _load(LocationRequested event, Emitter<LocationState> emit) async {
    emit(const LocationState(LocationStatus.loading));
    try {
      final access = await _service.requestAccess().timeout(const Duration(seconds: 15));
      if (access == LocationPermissionState.granted) {
        final position = await _service.currentPosition().timeout(const Duration(seconds: 15));
        emit(LocationState(LocationStatus.ready, position: position));
        return;
      }
      emit(
        LocationState(
          LocationStatus.fallback,
          position: _fallback,
          permanentlyDenied: access == LocationPermissionState.permanentlyDenied,
          reason: switch (access) {
            LocationPermissionState.serviceDisabled => 'Location services are off. Using the default campus centre.',
            LocationPermissionState.permanentlyDenied =>
              'Location permission is blocked. Using the default campus centre.',
            _ => 'Location permission was denied. Using the default campus centre.',
          },
        ),
      );
    } catch (_) {
      emit(
        LocationState(
          LocationStatus.fallback,
          position: _fallback,
          reason: 'Location is unavailable or timed out. Using the default campus centre.',
        ),
      );
    }
  }
}
