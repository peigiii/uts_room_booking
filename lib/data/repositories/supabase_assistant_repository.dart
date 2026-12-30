import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/assistant/models/room_request.dart';
import 'assistant_repository.dart';

class SupabaseAssistantRepository implements AssistantRepository {
  SupabaseAssistantRepository(this.client);
  final SupabaseClient client;

  @override
  Future<RequestInterpretation> interpret(
    String message,
    RoomRequest current, {
    List<String> recentMessages = const [],
  }) async {
    if (client.auth.currentUser == null) throw const AssistantUnavailable('authentication');
    try {
      final response = await client.functions
          .invoke(
            'room-assistant',
            body: {'message': message, 'current': current.toJson(), 'recent_messages': recentMessages},
          )
          .timeout(const Duration(seconds: 22));
      final data = response.data;
      if (response.status != 200 || data is! Map<String, dynamic> || data['request'] is! Map<String, dynamic>) {
        throw const AssistantUnavailable('invalid_response');
      }
      final question = data['question'];
      if (question != null && (question is! String || question.length > 500)) {
        throw const AssistantUnavailable('invalid_response');
      }
      if (question is String && RegExp(r'[\u4e00-\u9fff]').hasMatch(question)) {
        throw const AssistantUnavailable('invalid_response');
      }
      return RequestInterpretation(RoomRequest.fromJson(data['request']), question: question as String?);
    } on AssistantUnavailable {
      rethrow;
    } on FunctionException catch (error) {
      if (error.status == 401 || error.status == 403) throw const AssistantUnavailable('authentication');
      if (error.status == 429) throw const AssistantUnavailable('quota');
      throw const AssistantUnavailable('unavailable');
    } on TimeoutException {
      throw const AssistantUnavailable('timeout');
    } catch (_) {
      throw const AssistantUnavailable('unavailable');
    }
  }
}
