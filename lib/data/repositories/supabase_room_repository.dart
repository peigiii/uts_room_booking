import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/room_model.dart';
import 'room_repository.dart';

class SupabaseRoomRepository implements RoomRepository {
  SupabaseRoomRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<Map<String, List<(int, int)>>> getRoomsBusyToday(List<String> roomIds) async {
    if (roomIds.isEmpty) return {};
    final rows = await _client.rpc('rooms_busy_today', params: {'room_ids': roomIds});
    final result = <String, List<(int, int)>>{for (final id in roomIds) id: []};
    for (final row in rows as List) {
      final id = row['room_id'] as String;
      (result[id] ??= []).add(((row['start_minute'] as num).toInt(), (row['end_minute'] as num).toInt()));
    }
    return result;
  }

  static const _columns =
      'id, building_id, name, type, capacity, floor, description, image_url, is_active, lat, lng, buildings(name, lat, lng), room_facilities(facilities(name))';

  @override
  Future<List<RoomModel>> listRooms(RoomFilter filter) async {
    final rows = await _client.from('rooms').select(_columns).eq('is_active', true).order('name');
    final rooms = rows.map((row) => RoomModel.fromJson(row)).toList();
    final search = filter.search.trim().toLowerCase();
    return rooms.where((room) {
      return (search.isEmpty ||
              room.name.toLowerCase().contains(search) ||
              room.building.toLowerCase().contains(search) ||
              room.facilities.any((name) => name.toLowerCase().contains(search))) &&
          (filter.building == null || room.building == filter.building) &&
          (filter.type == null || room.type == filter.type) &&
          (filter.minCapacity == null || room.capacity >= filter.minCapacity!) &&
          filter.facilities.every(room.facilities.contains) &&
          (filter.facility == null || room.facilities.contains(filter.facility));
    }).toList();
  }

  @override
  Future<RoomModel?> getRoom(String id) async {
    final row = await _client.from('rooms').select(_columns).eq('id', id).eq('is_active', true).maybeSingle();
    return row == null ? null : RoomModel.fromJson(row);
  }

  @override
  Future<List<BusySlot>> getBusySlots(String roomId, DateTime from, DateTime to) async {
    final rows = await _client.rpc(
      'get_room_busy_slots',
      params: {'p_room_id': roomId, 'p_from': from.toUtc().toIso8601String(), 'p_to': to.toUtc().toIso8601String()},
    ) as List<dynamic>;
    return rows.map((row) => BusySlot.fromJson(row as Map<String, dynamic>)).toList();
  }

  @override
  Future<Set<String>> getAvailableRoomIds(DateTime from, DateTime to) async {
    final rows = await _client.rpc(
      'get_available_rooms',
      params: {'p_start': from.toUtc().toIso8601String(), 'p_end': to.toUtc().toIso8601String()},
    ) as List<dynamic>;
    return rows.map((row) => (row as Map<String, dynamic>)['id'] as String).toSet();
  }
}
