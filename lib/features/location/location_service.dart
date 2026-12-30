import 'package:geolocator/geolocator.dart';

enum LocationPermissionState { granted, denied, permanentlyDenied, serviceDisabled }

class CampusPosition {
  const CampusPosition(this.latitude, this.longitude);
  final double latitude;
  final double longitude;
}

abstract class LocationService {
  Future<LocationPermissionState> requestAccess();
  Future<CampusPosition> currentPosition();
  Future<void> openSettings();
}

class GeolocatorLocationService implements LocationService {
  @override
  Future<LocationPermissionState> requestAccess() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationPermissionState.serviceDisabled;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return switch (permission) {
      LocationPermission.always || LocationPermission.whileInUse => LocationPermissionState.granted,
      LocationPermission.deniedForever => LocationPermissionState.permanentlyDenied,
      _ => LocationPermissionState.denied,
    };
  }

  @override
  Future<CampusPosition> currentPosition() async {
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(timeLimit: Duration(seconds: 12)),
    );
    return CampusPosition(position.latitude, position.longitude);
  }

  @override
  Future<void> openSettings() async => Geolocator.openAppSettings();
}
