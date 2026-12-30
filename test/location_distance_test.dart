import 'package:flutter_test/flutter_test.dart';
import 'package:uts_room_booking/data/models/room_model.dart';
import 'package:uts_room_booking/features/location/location_service.dart';
import 'package:uts_room_booking/features/location/room_distance.dart';

RoomModel room(String id, {double? lat, double? lng, double? buildingLat, double? buildingLng}) => RoomModel(
  id: id,
  name: id,
  buildingId: 'b',
  building: 'Building',
  type: 'Classroom',
  capacity: 20,
  facilities: const [],
  isActive: true,
  latitude: lat,
  longitude: lng,
  buildingLatitude: buildingLat,
  buildingLongitude: buildingLng,
);

void main() {
  test('Haversine gives zero and about 111.2 km per degree of latitude', () {
    const origin = CampusPosition(0, 0);
    expect(haversineMeters(origin, origin), 0);
    expect(haversineMeters(origin, const CampusPosition(1, 0)), closeTo(111195, 20));
  });

  test('room coordinates override building; missing coordinates are excluded from ranking', () {
    const origin = CampusPosition(0, 0);
    final nearby = room('near', lat: 0.001, lng: 0, buildingLat: 10, buildingLng: 0);
    final building = room('building', buildingLat: 0.002, buildingLng: 0);
    final missing = room('missing');
    expect(roomPosition(nearby)!.latitude, 0.001);
    expect(rankAvailableRooms([building, missing, nearby], {'near', 'building', 'missing'}, origin), [
      nearby,
      building,
    ]);
    expect(rankAvailableRooms([nearby, building], {'building'}, origin), [building]);
  });

  test('distance labels use metres then kilometres', () {
    expect(formatDistance(120), '120 m');
    expect(formatDistance(1400), '1.4 km');
  });
}
