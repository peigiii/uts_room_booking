import '../../connectivity/connectivity_cubit.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/widgets/voyo_widgets.dart';

import '../../../core/widgets/page_sections.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/campus_time.dart';
import '../../../core/widgets/availability_slots.dart';
import '../../../core/widgets/booking_card.dart';
import '../../../core/widgets/booking_date_picker.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/room_model.dart';
import '../../../data/repositories/room_repository.dart';
import '../../../data/repositories/booking_repository.dart';
import '../../../data/models/booking.dart';
import '../../rooms/bloc/room_availability_bloc.dart';
import '../../rooms/models/room_search_criteria.dart';
import 'room_booking_screen.dart';

class RoomAvailabilityScreen extends StatefulWidget {
  final RoomModel room;
  const RoomAvailabilityScreen({
    super.key,
    required this.room,
    this.initialStart,
    this.initialEnd,
    this.selectionOnly = false,
    this.initialAttendees = 1,
  });
  final DateTime? initialStart, initialEnd;
  final bool selectionOnly;
  final int initialAttendees;
  @override
  State<RoomAvailabilityScreen> createState() => _RoomAvailabilityScreenState();
}

class _RoomAvailabilityScreenState extends State<RoomAvailabilityScreen> {
  DateTime selectedDate = DateUtils.dateOnly(RoomSearchCriteria.initial().start);
  late final RoomAvailabilityBloc _bloc;
  late final Timer _clockTimer;
  String? selectedSlot;
  int? _startIndex, _endIndex;
  bool _choosingRange = false;
  bool _showPast = false;
  String? _selectionError;
  BookingRules? _rules;
  String? _rulesError;
  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) => setState(() {}));
    if (widget.initialStart != null && widget.initialEnd != null) {
      selectedDate = DateUtils.dateOnly(campusTime(widget.initialStart!));
      selectedSlot = '${_clock(widget.initialStart!)} - ${_clock(widget.initialEnd!)}';
      final first = timeSlots.indexWhere((slot) => slot.split(' - ').first == _clock(widget.initialStart!));
      final last = timeSlots.indexWhere((slot) => slot.split(' - ').last == _clock(widget.initialEnd!));
      if (first >= 0 && last >= first) {
        _startIndex = first;
        _endIndex = last;
      }
    }
    _loadRules();
    _bloc = RoomAvailabilityBloc(context.read<RoomRepository>())
      ..add(RoomAvailabilityRequested(widget.room.id, selectedDate));
  }

  Future<void> _loadRules() async {
    setState(() => _rulesError = null);
    try {
      final rules = await context.read<BookingRepository>().getRules();
      if (mounted) setState(() => _rules = rules);
    } catch (_) {
      if (mounted) setState(() => _rulesError = 'Unable to load booking rules.');
    }
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    _bloc.close();
    super.dispose();
  }

  final List<String> timeSlots = [
    '08:00 - 09:00',
    '09:00 - 10:00',
    '10:00 - 11:00',
    '11:00 - 12:00',
    '12:00 - 13:00',
    '13:00 - 14:00',
    '14:00 - 15:00',
    '15:00 - 16:00',
    '16:00 - 17:00',
    '17:00 - 18:00',
  ];
  Future<void> selectDate() async {
    final today = DateUtils.dateOnly(campusTime(DateTime.now()));
    final last = todayLimit();
    final pickedDate = await showBookingDatePicker(
      context: context,
      visitSummary: selectedSlot?.replaceAll(' - ', '–'),
      initialDate: selectedDate.isBefore(today)
          ? today
          : selectedDate.isAfter(last)
          ? last
          : selectedDate,
      firstDate: today,
      lastDate: last,
    );
    if (!mounted) return;
    if (pickedDate != null) {
      setState(() {
        selectedDate = pickedDate;
        selectedSlot = null;
        _startIndex = null;
        _endIndex = null;
        _selectionError = null;
      });
      _bloc.add(RoomAvailabilityRequested(widget.room.id, selectedDate));
    }
  }

  bool isPastSlot(String slot) {
    return !_time(slot.split(' - ').first).isAfter(DateTime.now());
  }

  void openBookingForm(String slot) {
    if (widget.selectionOnly) {
      Navigator.pop(context, DateTimeRange(start: _time(slot.split(' - ').first), end: _time(slot.split(' - ').last)));
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RoomBookingScreen(
          room: widget.room,
          selectedDate: selectedDate,
          selectedSlot: slot,
          initialAttendees: widget.initialAttendees,
        ),
      ),
    );
  }

  String _clock(DateTime value) => bookingTime(value);
  DateTime _time(String value) {
    final parts = value.split(':');
    return campusDateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
  }

  bool _bookable(String slot, RoomAvailabilityState state) {
    if (state.status != AvailabilityStatus.loaded ||
        state.slots.any((s) => s.source == 'unknown') ||
        isPastSlot(slot)) {
      return false;
    }
    final start = _time(slot.split(' - ').first);
    final end = _time(slot.split(' - ').last);
    if (!end.isAfter(start) ||
        start.hour < 8 ||
        end.isAfter(campusDateTime(selectedDate.year, selectedDate.month, selectedDate.day, 18))) {
      return false;
    }
    return !state.slots.any((busy) => busy.overlaps(start, end));
  }

  DateTime todayLimit() =>
      DateUtils.dateOnly(campusTime(DateTime.now())).add(Duration(days: _rules?.maxDaysAhead ?? 90));
  void _select(int index, RoomAvailabilityState state) {
    if (!_bookable(timeSlots[index], state)) return;
    setState(() {
      _selectionError = null;
      if (_choosingRange && _startIndex != null && index > _startIndex!) {
        if (!timeSlots.sublist(_startIndex!, index + 1).every((slot) => _bookable(slot, state))) {
          _selectionError = 'Choose a continuous range of available times.';
          return;
        }
        if (_rules != null && (index - _startIndex! + 1) * 60 > _rules!.maxHours * 60) {
          _selectionError = 'Choose up to ${_rules!.maxHours} hours. Your previous selection is kept.';
          return;
        }
        _endIndex = index;
      } else {
        _startIndex = index;
        _endIndex = index;
      }
      selectedSlot = '${timeSlots[_startIndex!].split(' - ').first} - ${timeSlots[_endIndex!].split(' - ').last}';
    });
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: _bloc,
    child: BlocBuilder<RoomAvailabilityBloc, RoomAvailabilityState>(
      builder: (context, state) {
        final violation =
            _rules != null &&
            selectedSlot != null &&
            _time(selectedSlot!.split(' - ').last).difference(_time(selectedSlot!.split(' - ').first)).inMinutes >
                _rules!.maxHours * 60;
        final offline = context.watch<ConnectivityCubit?>()?.state == Reachability.offline;
        final valid =
            !offline &&
            _rules != null &&
            !violation &&
            !selectedDate.isAfter(todayLimit()) &&
            selectedSlot != null &&
            _bookable(selectedSlot!, state);
        return VoyoScaffold(
          appBar: AppBar(title: const Text('Select time')),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Material(
              color: Colors.transparent,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.screenMargin),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (offline) const Text('Booking needs an internet connection', style: AppTextStyles.caption),
                    if (_selectionError != null)
                      Semantics(liveRegion: true, child: Text(_selectionError!, style: AppTextStyles.error)),
                    if (selectedSlot == null)
                      Text(
                        _choosingRange
                            ? 'Select the first and last hours of your booking.'
                            : 'Select one time, then continue.',
                        style: AppTextStyles.caption,
                      )
                    else
                      ContextNote(
                        color: valid ? AppColors.successSurface : AppColors.primaryContainer,
                        message: valid
                            ? '${selectedSlot!.replaceAll(' - ', '–')} · ${_time(selectedSlot!.split(' - ').last).difference(_time(selectedSlot!.split(' - ').first)).inMinutes} min'
                            : 'This time cannot be booked. Choose another available time.',
                      ),
                    const SizedBox(height: AppSpacing.sm),
                    VoyoAction(
                      onPressed: valid ? () => openBookingForm(selectedSlot!) : null,
                      child: Text(widget.selectionOnly ? 'Use this time' : 'Continue'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenMargin),
            children: [
              Text(widget.room.name, style: AppTextStyles.editorialHeading),
              const SizedBox(height: AppSpacing.xs),
              const Text(
                'Based on the semester weekly timetable, not a live room check. Requests need admin approval.',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: AppSpacing.md),
              VoyoSurface(
                padding: const EdgeInsets.all(6),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(18)),
                        child: Text(
                          bookingDate(selectedDate),
                          style: AppTextStyles.cardTitle.copyWith(color: AppColors.surface),
                        ),
                      ),
                    ),
                    TextButton(onPressed: selectDate, child: const Text('Change date')),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Select multiple hours', style: AppTextStyles.decision),
                subtitle: _choosingRange
                    ? const Text('Choose the first and last hours.', style: AppTextStyles.caption)
                    : null,
                value: _choosingRange,
                onChanged: (value) => setState(() {
                  _choosingRange = value;
                  _selectionError = null;
                  if (!value && _startIndex != null) {
                    _endIndex = _startIndex;
                    selectedSlot = timeSlots[_startIndex!];
                  }
                }),
              ),
              if (_rulesError != null) ...[
                Text(_rulesError!, style: AppTextStyles.error),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(onPressed: _loadRules, child: const Text('Retry booking rules')),
                ),
              ],
              if (violation) Text('Maximum ${_rules!.maxHours} hours per booking', style: AppTextStyles.error),
              if (timeSlots.every(isPastSlot))
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Text('No upcoming times today. Choose another date.', style: AppTextStyles.bodyMuted),
                ),
              if (timeSlots.any(isPastSlot))
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => setState(() => _showPast = !_showPast),
                    icon: Icon(_showPast ? AppIcons.expandLess : AppIcons.expandMore),
                    label: Text(_showPast ? 'Hide past times' : 'Show past times'),
                  ),
                ),
              AvailabilitySlots(
                showPast: _showPast,
                state: state,
                slots: timeSlots,
                onRetry: () => _bloc.add(const RoomAvailabilityRetryRequested()),
                onSelect: (index) => _select(index, state),
                bookable: (slot) => _bookable(slot, state),
                startIndex: _startIndex,
                endIndex: _endIndex,
                unavailableLabel: (slot) => isPastSlot(slot) ? 'Past' : 'Booked',
              ),
              if (_rules != null)
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: const Text('Booking rules', style: AppTextStyles.caption),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: Text(
                        'Max ${_rules!.maxHours} hours · up to ${_rules!.maxDaysAhead} days ahead',
                        style: AppTextStyles.caption,
                      ),
                    ),
                  ],
                ),
              const ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text('About timetable availability', style: AppTextStyles.caption),
                children: [
                  Padding(
                    padding: EdgeInsets.only(bottom: AppSpacing.lg),
                    child: Text(
                      'Future dates are calculated from the published semester weekly timetable. Holiday exceptions and last-minute changes may differ. Dates outside the configured range remain unconfirmed.',
                      style: AppTextStyles.caption,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    ),
  );
}
