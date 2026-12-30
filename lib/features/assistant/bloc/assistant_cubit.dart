import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/room_model.dart';
import '../../../data/repositories/assistant_repository.dart';
import '../../../data/repositories/booking_repository.dart';
import '../../../data/repositories/room_repository.dart';
import '../models/room_request.dart';
import '../services/local_request_parser.dart';

enum AssistantPhase { idle, thinking, ready, error }

class AssistantMessage extends Equatable {
  const AssistantMessage(this.text, {this.fromUser = false});
  final String text;
  final bool fromUser;
  @override
  List<Object?> get props => [text, fromUser];
}

class AssistantState extends Equatable {
  const AssistantState({
    this.phase = AssistantPhase.idle,
    this.messages = const [],
    this.request = const RoomRequest(),
    this.rooms = const [],
    this.usingAi = false,
    this.chinese = false,
    this.notice = 'disabled',
  });
  final AssistantPhase phase;
  final List<AssistantMessage> messages;
  final RoomRequest request;
  final List<RoomModel> rooms;
  final bool usingAi, chinese;
  final String? notice;

  AssistantState copyWith({
    AssistantPhase? phase,
    List<AssistantMessage>? messages,
    RoomRequest? request,
    List<RoomModel>? rooms,
    bool? usingAi,
    bool? chinese,
    String? notice,
    bool clearNotice = false,
  }) => AssistantState(
    phase: phase ?? this.phase,
    messages: List.unmodifiable(messages ?? this.messages),
    request: request ?? this.request,
    rooms: List.unmodifiable(rooms ?? this.rooms),
    usingAi: usingAi ?? this.usingAi,
    chinese: chinese ?? this.chinese,
    notice: clearNotice ? null : notice ?? this.notice,
  );

  @override
  List<Object?> get props => [phase, messages, request, rooms, usingAi, chinese, notice];
}

class AssistantCubit extends Cubit<AssistantState> {
  AssistantCubit(this.assistant, this.rooms, this.bookings, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      super(AssistantState(notice: assistant is BasicAssistantRepository ? 'disabled' : 'connecting'));

  final AssistantRepository assistant;
  final RoomRepository rooms;
  final BookingRepository bookings;
  final DateTime Function() _clock;
  final _parser = const LocalRequestParser();
  int _generation = 0;
  bool _cloudUnavailable = false;

  bool _current(int generation) => !isClosed && generation == _generation;

  List<AssistantMessage> _append(AssistantMessage message) => [...state.messages.takeLast(23), message];

  void _reply(String text, {bool error = false}) => emit(
    state.copyWith(
      phase: error ? AssistantPhase.error : AssistantPhase.ready,
      messages: _append(AssistantMessage(text)),
      rooms: const [],
    ),
  );

  Future<void> send(String message) async {
    final text = message.trim();
    if (text.isEmpty || state.phase == AssistantPhase.thinking) return;
    const chinese = false;
    if (text.length > 1000) {
      _reply('Please keep your request under 1000 characters.');
      return;
    }
    final generation = ++_generation;
    final recentMessages = state.messages
        .where((message) => message.fromUser)
        .toList()
        .takeLast(4)
        .map((message) => message.text.length > 600 ? message.text.substring(0, 600) : message.text)
        .toList();
    emit(
      state.copyWith(
        phase: AssistantPhase.thinking,
        messages: _append(AssistantMessage(text, fromUser: true)),
        rooms: const [],
        chinese: chinese,
      ),
    );
    RequestInterpretation result;
    try {
      if (_cloudUnavailable) throw const AssistantUnavailable('unavailable');
      result = await assistant.interpret(text, state.request, recentMessages: recentMessages);
      if (!_current(generation)) return;
      emit(state.copyWith(usingAi: true, clearNotice: true));
    } catch (error) {
      if (!_current(generation)) return;
      final code = error is AssistantUnavailable ? error.code : 'unavailable';
      if (code == 'authentication') {
        _reply('Please sign in again before using the assistant.', error: true);
        return;
      }
      if (!_cloudUnavailable) emit(state.copyWith(usingAi: false, notice: code));
      _cloudUnavailable = true;
      result = _parser.parse(text, state.request, malaysiaNow(_clock()), chinese: chinese);
      if (result.question == null && result.request == state.request && state.request.complete) {
        _reply('Basic mode could not understand that change. Use Edit details to confirm the date, time and people.');
        return;
      }
    }
    if (!_current(generation)) return;
    emit(state.copyWith(request: result.request));
    final clarification = result.question?.trim();
    final question =
        result.request.inputError(chinese) ??
        (clarification == null || clarification.isEmpty ? null : clarification) ??
        result.request.missingQuestion(chinese);
    if (question != null && question.trim().isNotEmpty) {
      _reply(question);
      return;
    }
    await _search(generation);
  }

  Future<void> applyRequest(RoomRequest request) async {
    if (state.phase == AssistantPhase.thinking) return;
    final generation = ++_generation;
    emit(
      state.copyWith(
        request: request,
        phase: AssistantPhase.thinking,
        rooms: const [],
        messages: _append(AssistantMessage('Find rooms with these details.', fromUser: true)),
      ),
    );
    final question = request.inputError(state.chinese) ?? request.missingQuestion(state.chinese);
    if (question != null) {
      _reply(question);
      return;
    }
    await _search(generation);
  }

  Future<void> refresh() => applyRequest(state.request);

  Future<void> _search(int generation) async {
    final request = state.request;
    final start = request.start, end = request.end;
    if (start == null || end == null || !request.complete) {
      _reply(request.missingQuestion(state.chinese) ?? ('Please check your search details.'));
      return;
    }
    try {
      final rules = await bookings.getRules();
      if (!_current(generation)) return;
      final validation = rules.validate(start: start, end: end, activeCount: 0, now: _clock());
      if (validation != null) {
        _reply(validation);
        return;
      }
      final (catalogue, available) = await (
        rooms.listRooms(RoomFilter(minCapacity: request.attendees)),
        rooms.getAvailableRoomIds(start, end),
      ).wait;
      if (!_current(generation)) return;
      final matches =
          catalogue
              .where(
                (room) =>
                    room.isActive &&
                    available.contains(room.id) &&
                    room.capacity >= request.attendees! &&
                    request.facilities.every(
                      (facility) => room.facilities.any((actual) => actual.toLowerCase() == facility.toLowerCase()),
                    ) &&
                    (request.building == null || room.building.toLowerCase().contains(request.building!.toLowerCase())),
              )
              .toList()
            ..sort((a, b) {
              final capacity = a.capacity.compareTo(b.capacity);
              return capacity != 0 ? capacity : a.name.compareTo(b.name);
            });
      if (matches.isEmpty) {
        _reply(
          'No rooms match all your requirements at that time. Edit the time, people or equipment and search again.',
        );
        return;
      }
      emit(
        state.copyWith(
          phase: AssistantPhase.ready,
          rooms: matches.take(3).toList(),
          messages: _append(
            AssistantMessage(
              'Found ${matches.length} matching rooms. Showing the smallest suitable rooms first. Select one to review your booking.',
            ),
          ),
        ),
      );
    } catch (_) {
      if (!_current(generation)) return;
      _reply(
        'Unable to check live room availability. Check your connection and retry. Offline data cannot confirm availability.',
        error: true,
      );
    }
  }

  void reset() {
    ++_generation;
    _cloudUnavailable = false;
    emit(AssistantState(notice: assistant is BasicAssistantRepository ? 'disabled' : 'connecting'));
  }

  @override
  Future<void> close() {
    ++_generation;
    return super.close();
  }
}

extension<T> on List<T> {
  Iterable<T> takeLast(int count) => skip(length > count ? length - count : 0);
}
