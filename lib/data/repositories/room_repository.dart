import '../models/room_model.dart';

class RoomFilter {
  const RoomFilter({
    this.search = '',
    this.building,
    this.type,
    this.minCapacity,
    this.facility,
    this.facilities = const [],
  });
  final List<String> facilities;
  final String search;
  final String? building, type, facility;
  final int? minCapacity;
}

abstract class RoomRepository {
  Future<Map<String, List<(int, int)>>> getRoomsBusyToday(List<String> roomIds);
  Future<List<RoomModel>> listRooms(RoomFilter filter);
  Future<RoomModel?> getRoom(String id);
  Future<List<BusySlot>> getBusySlots(String roomId, DateTime from, DateTime to);
  Future<Set<String>> getAvailableRoomIds(DateTime from, DateTime to);
}
