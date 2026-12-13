import '../../features/assistant/models/room_request.dart';

abstract class AssistantRepository {
  Future<RequestInterpretation> interpret(
    String message,
    RoomRequest current, {
    List<String> recentMessages = const [],
  });
}

class AssistantUnavailable implements Exception {
  const AssistantUnavailable(this.code);
  final String code;
}

class BasicAssistantRepository implements AssistantRepository {
  const BasicAssistantRepository();
  @override
  Future<RequestInterpretation> interpret(
    String message,
    RoomRequest current, {
    List<String> recentMessages = const [],
  }) async => throw const AssistantUnavailable('disabled');
}
