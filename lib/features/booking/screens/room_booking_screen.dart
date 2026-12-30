import '../../../core/widgets/participants_field.dart';
import '../../connectivity/connectivity_cubit.dart';

import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/voyo_widgets.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/campus_time.dart';
import '../../../core/widgets/file_row.dart';
import '../../../core/widgets/booking_summary.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:open_filex/open_filex.dart';

import '../../../data/models/room_model.dart';
import '../../../data/repositories/booking_repository.dart';
import '../bloc/booking_bloc.dart';
import 'booking_submitted_screen.dart';
import 'room_availability_screen.dart';
import '../../../core/widgets/booking_card.dart';
import '../../../core/widgets/booking_progress.dart';
import '../../../core/widgets/page_sections.dart';
import '../../../core/widgets/draft_guard.dart';
import '../../rooms/screens/browse_rooms_screen.dart';
import '../../rooms/models/room_search_criteria.dart';

class RoomBookingScreen extends StatelessWidget {
  const RoomBookingScreen({
    super.key,
    required this.room,
    required this.selectedDate,
    required this.selectedSlot,
    this.initialAttendees = 1,
    this.initialPurpose = '',
    this.initialStart,
    this.initialEnd,
  });
  final RoomModel room;
  final DateTime selectedDate;
  final String selectedSlot;
  final int initialAttendees;
  final String initialPurpose;
  final DateTime? initialStart, initialEnd;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => BookingCubit(context.read<BookingRepository>())..loadRules(),
    child: _Form(
      room: room,
      date: selectedDate,
      slot: selectedSlot,
      initialAttendees: initialAttendees,
      initialPurpose: initialPurpose,
      initialStart: initialStart,
      initialEnd: initialEnd,
    ),
  );
}

class _Form extends StatefulWidget {
  const _Form({
    required this.room,
    required this.date,
    required this.slot,
    required this.initialAttendees,
    required this.initialPurpose,
    this.initialStart,
    this.initialEnd,
  });
  final RoomModel room;
  final DateTime date;
  final String slot;
  final int initialAttendees;
  final String initialPurpose;
  final DateTime? initialStart, initialEnd;
  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  final key = GlobalKey<FormState>();
  late RoomModel _room = widget.room;
  final _purposeFocus = FocusNode();
  bool _validationAttempted = false;
  late final purpose = TextEditingController(text: widget.initialPurpose);
  late final participants = TextEditingController(text: '${widget.initialAttendees}');
  final files = <BookingFile>[];
  bool picking = false;
  late DateTime _start = widget.initialStart ?? time(widget.slot.split(' - ').first);
  late DateTime _end = widget.initialEnd ?? time(widget.slot.split(' - ').last);
  bool get _dirty =>
      purpose.text != widget.initialPurpose ||
      participants.text != '${widget.initialAttendees}' ||
      _room.id != widget.room.id ||
      start != (widget.initialStart ?? time(widget.slot.split(' - ').first)) ||
      end != (widget.initialEnd ?? time(widget.slot.split(' - ').last)) ||
      files.isNotEmpty;
  void _draftChanged() => setState(() {});
  @override
  void initState() {
    super.initState();
    purpose.addListener(_draftChanged);
    participants.addListener(_draftChanged);
  }

  @override
  void dispose() {
    purpose.dispose();
    _purposeFocus.dispose();
    participants.dispose();
    super.dispose();
  }

  DateTime time(String value) {
    final parts = value.trim().split(':');
    return campusDateTime(
      widget.date.year,
      widget.date.month,
      widget.date.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
  }

  DateTime get start => _start;
  DateTime get end => _end;
  Future<void> changeTime() async {
    final range = await Navigator.push<DateTimeRange>(
      context,
      MaterialPageRoute(
        builder: (_) => RoomAvailabilityScreen(room: _room, initialStart: start, initialEnd: end, selectionOnly: true),
      ),
    );
    if (!mounted || range == null) return;
    setState(() {
      _start = range.start;
      _end = range.end;
    });
  }

  Future<void> changeRoom() async {
    final room = await Navigator.push<RoomModel>(
      context,
      MaterialPageRoute(
        builder: (_) => BrowseRoomsScreen(
          availabilityMode: true,
          selectionOnly: true,
          initialAvailable: true,
          initialCriteria: RoomSearchCriteria(start: start, end: end, attendees: int.tryParse(participants.text) ?? 1),
        ),
      ),
    );
    if (mounted && room != null) setState(() => _room = room);
  }

  void message(String text) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> pick() async {
    if (files.length >= 3) {
      message('Maximum 3 documents allowed.');
      return;
    }
    setState(() => picking = true);
    try {
      final chosen = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: const ['pdf', 'doc', 'docx']);
      if (!mounted) return;
      for (final item in chosen) {
        final extension = item.name.split('.').last.toLowerCase();
        if (!{'pdf', 'doc', 'docx'}.contains(extension)) {
          message('${item.name}: Unsupported file format.');
          continue;
        }
        if (item.path == null || !await File(item.path!).exists()) {
          message('${item.name}: Unable to access file.');
          continue;
        }
        final size = await File(item.path!).length();
        if (size == 0 || size > 20 * 1024 * 1024) {
          message('${item.name}: Exceeds the 20 MB limit or is empty.');
          continue;
        }
        if (files.any((f) => f.path == item.path || f.name == item.name)) {
          message('${item.name}: Document already attached.');
          continue;
        }
        if (files.length == 3) {
          message('Maximum 3 documents allowed.');
          break;
        }
        files.add(BookingFile(path: item.path!, name: item.name, size: size));
      }
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) message('Unable to select documents. Please try again.');
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  Future<void> submit(BookingCubit cubit, BookingState state) async {
    setState(() => _validationAttempted = true);
    if (!key.currentState!.validate()) {
      if (purpose.text.trim().isEmpty) _purposeFocus.requestFocus();
      return;
    }
    if (state.current != null) {
      await cubit.uploadRemaining(files);
      return;
    }
    await cubit.create(
      roomId: _room.id,
      start: start,
      end: end,
      purpose: purpose.text.trim(),
      attendees: int.parse(participants.text.trim()),
      files: files,
    );
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<BookingCubit, BookingState>(
    listenWhen: (a, b) => a.message != b.message && b.message != null,
    listener: (context, state) {
      if (state.message == 'Booking request submitted.' && state.current != null) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => BookingSubmittedScreen(booking: state.current!)),
        );
      } else if (state.phase == BookingPhase.failure) {
        message(state.message!);
      }
    },
    builder: (context, state) {
      final offline = context.watch<ConnectivityCubit?>()?.state == Reachability.offline;
      final busy = state.phase == BookingPhase.submitting || picking;
      return DraftGuard(
        hasChanges: _dirty || state.phase == BookingPhase.uploadedWithErrors,
        busy: busy,
        title: state.current == null ? 'Discard request changes?' : 'Leave upload unfinished?',
        message: state.current == null ? 'Your room, time and form edits have not been submitted.' : 'Your booking request is saved. Some documents have not uploaded yet; you can view the saved request before leaving.',
        leaveLabel: state.current == null ? 'Discard changes' : 'Leave page',
        child: VoyoScaffold(
          appBar: AppBar(title: const Text('Booking details')),
          bottomNavigationBar: PageActionBar(
            child: VoyoAction(
              onPressed: offline || busy || (state.rules == null && state.current == null)
                  ? null
                  : () => submit(context.read<BookingCubit>(), state),
              child: Text(
                busy
                    ? 'Submitting…'
                    : state.current == null
                    ? 'Submit request'
                    : 'Retry upload',
              ),
            ),
          ),
          body: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(AppSpacing.screenMargin),
            children: [
              if (offline) const Text('Booking needs an internet connection', style: AppTextStyles.caption),
              Form(
                key: key,
                autovalidateMode: _validationAttempted ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    BookingSummary(
                      roomName: _room.name,
                      location: _room.building,
                      schedule: '${bookingDate(start)} · ${bookingTime(start)}–${bookingTime(end)}',
                      imageUrl: _room.imageUrl,
                      onChange: busy || state.current != null ? null : changeTime,
                      onChangeRoom: busy || state.current != null ? null : changeRoom,
                    ),
                    if (state.phase == BookingPhase.uploadedWithErrors) ...[
                      const SizedBox(height: AppSpacing.md),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          state.message ?? 'Request saved. Retry the remaining documents.',
                          style: AppTextStyles.error,
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: () => showBookingDetails(context, state.current!),
                          child: const Text('View saved request'),
                        ),
                      ),
                    ],
                    if (state.phase == BookingPhase.failure)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                state.message ?? 'Unable to continue. Your entries have been kept.',
                                style: AppTextStyles.error,
                              ),
                            ),
                            if (state.rules == null)
                              TextButton(
                                onPressed: () => context.read<BookingCubit>().loadRules(),
                                child: const Text('Retry booking options'),
                              )
                            else if (state.current == null)
                              TextButton(onPressed: changeTime, child: const Text('Choose another time')),
                          ],
                        ),
                      ),
                    const SizedBox(height: AppSpacing.xl),
                    const FormSectionHeading(title: 'Request details'),
                    TextFormField(
                      controller: purpose,
                      focusNode: _purposeFocus,
                      enabled: !busy && state.current == null,
                      minLines: 1,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Purpose (required)',
                        helperText: 'e.g. FYP group discussion',
                      ),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Please enter your booking purpose' : null,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    ParticipantsField(
                      controller: participants,
                      capacity: _room.capacity,
                      enabled: !busy && state.current == null,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    const FormSectionHeading(title: 'Supporting documents (optional)'),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: busy ? null : pick,
                        icon: const Icon(AppIcons.upload),
                        label: const Text('Upload PDF, DOC or DOCX'),
                      ),
                    ),
                    const Text('Max 3 files · 20 MB each', style: AppTextStyles.caption),
                    for (final file in files)
                      InkWell(
                        onTap: () => OpenFilex.open(file.path),
                        child: FileRow(
                          name: file.name,
                          size: '${(file.size / 1048576).toStringAsFixed(2)} MB',
                          state:
                              state.uploadedFileNames.contains(file.name) ||
                                  (state.current?.documents.any((doc) => doc.fileName == file.name) ?? false)
                              ? FileRowState.uploaded
                              : state.phase == BookingPhase.submitting
                              ? FileRowState.uploading
                              : state.phase == BookingPhase.uploadedWithErrors
                              ? FileRowState.error
                              : FileRowState.ready,
                          error:
                              state.phase == BookingPhase.uploadedWithErrors &&
                                  !state.uploadedFileNames.contains(file.name) &&
                                  !(state.current?.documents.any((doc) => doc.fileName == file.name) ?? false)
                              ? 'Not uploaded. Retry to finish attaching this document.'
                              : null,
                          onRemove: busy || state.current != null ? null : () => setState(() => files.remove(file)),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.xl),
                    const ContextNote(
                      message: 'Availability follows the semester weekly timetable; changes may apply. Submitting sends a request for admin approval. The room is not booked until approved.',
                    ),
                    if (state.rules != null)
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        title: const Text('Booking rules', style: AppTextStyles.caption),
                        children: [
                          Text(
                            'Max ${state.rules!.maxHours} hours per booking · up to ${state.rules!.maxDaysAhead} days ahead. Availability is checked again on submission.',
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    if (state.phase == BookingPhase.loading) const LinearProgressIndicator(),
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
