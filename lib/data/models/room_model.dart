import 'package:equatable/equatable.dart';

class RoomModel extends Equatable {
  const RoomModel({
    required this.id,
    required this.name,
    required this.buildingId,
    required this.building,
    required this.type,
    required this.capacity,
    required this.facilities,
    required this.isActive,
    this.floor,
    this.description,
    this.imageUrl,
    this.latitude,
    this.longitude,
    this.buildingLatitude,
    this.buildingLongitude,
  });

  final String id, name, buildingId, building, type;
  final int capacity;
  final List<String> facilities;
  final bool isActive;
  final String? floor, description, imageUrl;
  final double? latitude, longitude, buildingLatitude, buildingLongitude;

  factory RoomModel.fromJson(Map<String, dynamic> row) {
    final building = row['buildings'] as Map<String, dynamic>;
    final links = row['room_facilities'] as List<dynamic>? ?? [];
    return RoomModel(
      id: row['id'] as String,
      name: row['name'] as String,
      buildingId: row['building_id'] as String,
      building: building['name'] as String,
      type: row['type'] as String,
      capacity: row['capacity'] as int,
      facilities: links.map((link) => (link['facilities'] as Map<String, dynamic>)['name'] as String).toList(),
      isActive: row['is_active'] as bool,
      floor: row['floor'] as String?,
      description: row['description'] as String?,
      imageUrl: row['image_url'] as String?,
      latitude: (row['lat'] as num?)?.toDouble(),
      longitude: (row['lng'] as num?)?.toDouble(),
      buildingLatitude: (building['lat'] as num?)?.toDouble(),
      buildingLongitude: (building['lng'] as num?)?.toDouble(),
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    buildingId,
    building,
    type,
    capacity,
    facilities,
    isActive,
    floor,
    description,
    imageUrl,
    latitude,
    longitude,
    buildingLatitude,
    buildingLongitude,
  ];
}

class BusySlot extends Equatable {
  const BusySlot(this.start, this.end, {this.source = 'booking'});
  final String source;
  final DateTime start, end;

  factory BusySlot.fromJson(Map<String, dynamic> row) => BusySlot(
    DateTime.parse(row['start_time'] as String),
    DateTime.parse(row['end_time'] as String),
    source: row['source'] as String? ?? 'booking',
  );

  bool overlaps(DateTime from, DateTime to) => start.isBefore(to) && end.isAfter(from);

  @override
  List<Object?> get props => [start, end, source];
}
