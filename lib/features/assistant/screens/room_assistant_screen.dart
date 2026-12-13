import 'package:flutter/material.dart';

import '../../../core/widgets/voyo_widgets.dart';
import '../../../core/widgets/page_sections.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/room_card.dart';
import '../../../data/models/room_model.dart';
import '../../../data/repositories/assistant_repository.dart';
import '../../../data/repositories/booking_repository.dart';
import '../../../data/repositories/room_repository.dart';
import '../../booking/screens/room_booking_screen.dart';
import '../../connectivity/connectivity_cubit.dart';
import '../bloc/assistant_cubit.dart';
import '../models/room_request.dart';
import '../widgets/assistant_details_dialog.dart';

class RoomAssistantScreen extends StatelessWidget {
  const RoomAssistantScreen({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => AssistantCubit(
      context.read<AssistantRepository>(),
      context.read<RoomRepository>(),
      context.read<BookingRepository>(),
    ),
    child: const _AssistantView(),
  );
}

class _AssistantView extends StatefulWidget {
  const _AssistantView();
  @override
  State<_AssistantView> createState() => _AssistantViewState();
}

class _AssistantViewState extends State<_AssistantView> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send([String? example]) {
    final text = example ?? _input.text;
    if (text.trim().isEmpty || context.read<AssistantCubit>().state.phase == AssistantPhase.thinking) return;
    FocusScope.of(context).unfocus();
    _input.clear();
    context.read<AssistantCubit>().send(text);
  }

  Future<void> _edit(AssistantState state) async {
    FocusScope.of(context).unfocus();
    final request = await showDialog<RoomRequest>(
      context: context,
      builder: (_) => AssistantDetailsDialog(request: state.request, chinese: state.chinese),
    );
    if (request != null && mounted) context.read<AssistantCubit>().applyRequest(request);
  }

  Future<void> _book(RoomModel room, RoomRequest request) async {
    if (context.read<ConnectivityCubit?>()?.state == Reachability.offline) return;
    final day = request.day;
    if (day == null || !request.complete) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RoomBookingScreen(
          room: room,
          selectedDate: day,
          selectedSlot: '${clockTime(request.startMinute!)} - ${clockTime(request.endMinute!)}',
          initialStart: request.start,
          initialEnd: request.end,
          initialAttendees: request.attendees ?? 1,
          initialPurpose: request.purpose ?? '',
        ),
      ),
    );
    if (mounted) context.read<AssistantCubit>().refresh();
  }

  String _notice(AssistantState state) {
    if (state.usingAi) return 'AI mode · Review your details before booking.';
    if (state.notice == 'connecting') return 'Describe your visit or enter the details yourself.';
    if (state.notice == 'quota') return 'Basic mode: AI quota is unavailable. You can still search and edit details.';
    if (state.notice == 'disabled') return 'Basic mode: Try a simple request or use Edit details.';
    return 'Basic mode: AI is unavailable. You can still search and edit details.';
  }

  Widget _bubble(AssistantMessage message) => Align(
    alignment: message.fromUser ? Alignment.centerRight : Alignment.centerLeft,
    child: FractionallySizedBox(
      widthFactor: .94,
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        child: Column(
          crossAxisAlignment: message.fromUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(message.fromUser ? 'You' : 'Assistant', style: AppTextStyles.caption),
            const SizedBox(height: AppSpacing.xs),
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: message.fromUser ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.circular(AppSpacing.radius),
                boxShadow: message.fromUser ? null : AppTheme.surfaceShadow,
              ),
              child: SelectableText(
                message.text,
                style: AppTextStyles.body.copyWith(color: message.fromUser ? AppColors.surface : AppColors.heading),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _example(String example, {required bool disabled}) => Material(
    color: Colors.transparent,
    child: InkWell(
      borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
      onTap: disabled ? null : () => _send(example),
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg, horizontal: AppSpacing.xs),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            Expanded(child: Text(example, style: disabled ? AppTextStyles.bodyMuted : AppTextStyles.body)),
            const SizedBox(width: AppSpacing.lg),
            const ExcludeSemantics(child: Icon(AppIcons.arrowForward, size: AppIcons.actionSize)),
          ],
        ),
      ),
    ),
  );

  Widget _detail(IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.sm),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Icon(icon, size: AppSpacing.iconSmall, color: AppColors.muted),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(text, style: AppTextStyles.body)),
      ],
    ),
  );

  Widget _details(RoomRequest request) => VoyoSurface(
    color: AppColors.tonal,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Current details', style: AppTextStyles.cardTitle),
        if (request.day != null)
          _detail(AppIcons.calendar, MaterialLocalizations.of(context).formatFullDate(request.day!)),
        if (request.startMinute != null || request.endMinute != null)
          _detail(
            AppIcons.clock,
            '${request.startMinute == null ? "Start time?" : clockTime(request.startMinute!)} – '
            '${request.endMinute == null ? "End time?" : clockTime(request.endMinute!)}',
          ),
        if (request.attendees != null) _detail(AppIcons.people, '${request.attendees} people'),
        if (request.facilities.isNotEmpty) _detail(AppIcons.equipment, request.facilities.join(' · ')),
        if (request.building != null) _detail(AppIcons.rooms, request.building!),
        if (request.purpose != null) _detail(AppIcons.document, request.purpose!),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => BlocConsumer<AssistantCubit, AssistantState>(
    listener: (_, state) => WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    }),
    builder: (context, state) {
      final busy = state.phase == AssistantPhase.thinking;
      final offline = context.watch<ConnectivityCubit?>()?.state == Reachability.offline;
      final request = state.request;
      final hasDetails = request != const RoomRequest();
      return VoyoScaffold(
        appBar: AppBar(
          title: const Text('AI assistant'),
          actions: [
            IconButton(
              tooltip: 'New conversation',
              onPressed: () {
                _input.clear();
                context.read<AssistantCubit>().reset();
              },
              icon: const Icon(AppIcons.refresh),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  controller: _scroll,
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.all(AppSpacing.screenMargin),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (state.messages.isEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Icon(AppIcons.assistant, color: AppColors.navigationAccent, size: 28),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        const Text('A room for your plans', style: AppTextStyles.editorial),
                        const SizedBox(height: AppSpacing.md),
                        const Text(
                          'Tell me the date, time, number of people and equipment you need.',
                          style: AppTextStyles.bodyMuted,
                        ),
                        const SizedBox(height: 32),
                      ],
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(state.usingAi ? AppIcons.assistant : AppIcons.info, size: 16, color: AppColors.muted),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(child: Text(_notice(state), style: AppTextStyles.caption)),
                        ],
                      ),
                      if (offline) ...[
                        const SizedBox(height: AppSpacing.sm),
                        const ContextNote(
                          message: 'You are offline. Live availability and booking need internet.',
                          color: AppColors.dangerSurface,
                          icon: AppIcons.offline,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      if (state.messages.isEmpty) ...[
                        const Text('Try a request', style: AppTextStyles.cardTitle),
                        const SizedBox(height: AppSpacing.sm),
                        for (final example in [
                          'Tomorrow 14:00-16:00, 8 people, projector',
                          'Tomorrow 10:00-12:00, 4 people, whiteboard',
                          'Tomorrow, 8 people, whiteboard',
                        ])
                          _example(example, disabled: offline || busy),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      for (final message in state.messages) _bubble(message),
                      if (busy) ...[
                        const LinearProgressIndicator(semanticsLabel: 'Finding rooms'),
                        const SizedBox(height: AppSpacing.sm),
                        const Text('Finding rooms…', style: AppTextStyles.caption),
                      ],
                      if (hasDetails) ...[const SizedBox(height: AppSpacing.lg), _details(request)],
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: busy ? null : () => _edit(state),
                          icon: const Icon(AppIcons.filters),
                          label: const Text('Edit details'),
                        ),
                      ),
                      if (state.phase == AssistantPhase.error)
                        OutlinedButton.icon(
                          onPressed: busy || offline ? null : () => context.read<AssistantCubit>().refresh(),
                          icon: const Icon(AppIcons.refresh),
                          label: const Text('Retry search'),
                        ),
                      if (state.rooms.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.lg),
                        const Text('Available rooms', style: AppTextStyles.section),
                        const SizedBox(height: AppSpacing.xs),
                        const Text(
                          'Review your request before submitting for admin approval.',
                          style: AppTextStyles.caption,
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      for (final room in state.rooms) ...[
                        RoomCard(
                          room: room,
                          requestedFacilities: request.facilities.toSet(),
                          onTap: () => _book(room, request),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                          child: VoyoAction(
                            onPressed: busy || offline ? null : () => _book(room, request),
                            child: Text('Select ${room.name}'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(color: AppColors.surface, boxShadow: AppTheme.surfaceShadow),
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _input,
                            minLines: 1,
                            maxLines: 4,
                            maxLength: 1000,
                            enabled: !busy,
                            textInputAction: TextInputAction.send,
                            onSubmitted: offline ? null : (_) => _send(),
                            decoration: const InputDecoration(hintText: 'Describe your visit…', counterText: ''),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        ValueListenableBuilder<TextEditingValue>(
                          valueListenable: _input,
                          builder: (_, value, _) => IconButton.filled(
                            style: IconButton.styleFrom(minimumSize: const Size(52, 52), shape: const CircleBorder()),
                            onPressed: busy || offline || value.text.trim().isEmpty ? null : _send,
                            tooltip: 'Send',
                            icon: const Icon(AppIcons.send),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    const Text('Malaysia time · Bookings need admin approval.', style: AppTextStyles.caption),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
