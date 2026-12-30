import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/campus_time.dart';
import '../../../core/widgets/booking_card.dart';
import '../../../core/widgets/booking_date_picker.dart';
import '../../../core/widgets/booking_time_picker.dart';
import '../../../core/widgets/voyo_widgets.dart';
import '../../../data/models/booking.dart';
import '../models/room_search_criteria.dart';

class RoomSearchSheet extends StatefulWidget {
  const RoomSearchSheet({super.key, required this.criteria, required this.rules});
  final RoomSearchCriteria criteria;
  final BookingRules rules;
  @override
  State<RoomSearchSheet> createState() => _RoomSearchSheetState();
}

class _RoomSearchSheetState extends State<RoomSearchSheet> {
  final _form = GlobalKey<FormState>();
  late DateTime _start = widget.criteria.start, _end = widget.criteria.end;
  late final _people = TextEditingController(text: '${widget.criteria.attendees}');
  String? _error;
  @override
  void dispose() {
    _people.dispose();
    super.dispose();
  }

  Future<void> _date() async {
    final now = campusTime(DateTime.now());
    final first = DateUtils.dateOnly(now);
    final last = first.add(Duration(days: widget.rules.maxDaysAhead));
    final selected = DateUtils.dateOnly(campusTime(_start));
    final date = await showBookingDatePicker(
      context: context,
      visitSummary: '${bookingTime(_start)}–${bookingTime(_end)}',
      firstDate: first,
      lastDate: last,
      initialDate: selected.isBefore(first)
          ? first
          : selected.isAfter(last)
          ? last
          : selected,
    );
    if (!mounted || date == null) return;
    setState(() {
      final start = campusTime(_start), end = campusTime(_end);
      _start = campusDateTime(date.year, date.month, date.day, start.hour, start.minute);
      _end = campusDateTime(date.year, date.month, date.day, end.hour, end.minute);
      _error = null;
    });
  }

  Future<void> _time(bool start) async {
    final time = await showBookingTimePicker(
      context: context,
      title: start ? 'Start time' : 'End time',
      initialTime: TimeOfDay.fromDateTime(campusTime(start ? _start : _end)),
    );
    if (!mounted || time == null) return;
    setState(() {
      final current = campusTime(_start);
      final date = campusDateTime(current.year, current.month, current.day, time.hour, time.minute);
      if (start) {
        final duration = _end.difference(_start);
        _start = date;
        if (!_end.isAfter(date)) {
          _end = date.add(duration > Duration.zero ? duration : const Duration(hours: 1));
        }
      } else {
        _end = date;
      }
      _error = null;
    });
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    final criteria = RoomSearchCriteria(start: _start, end: _end, attendees: int.parse(_people.text.trim()));
    final error = criteria.validate(widget.rules);
    setState(() => _error = error);
    if (error == null) Navigator.pop(context, criteria);
  }

  Widget _visitField(String label, String value, VoidCallback onPressed) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      alignment: Alignment.centerLeft,
      backgroundColor: AppColors.surface,
      side: const BorderSide(color: AppColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTextStyles.caption),
              const SizedBox(height: 4),
              Text(value, style: AppTextStyles.cardTitle),
            ],
          ),
        ),
        const SizedBox(width: 8),
        const Icon(AppIcons.chevronRight, size: 18),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => VoyoCanvas(
    child: SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenMargin,
          AppSpacing.sm,
          AppSpacing.screenMargin,
          MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
        ),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .75,
          child: Form(
            key: _form,
            child: ListView(
              children: [
                const Text('When do you need a room?', style: AppTextStyles.editorialHeading),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '08:00–18:00 · Up to ${widget.rules.maxHours} hours · ${widget.rules.maxDaysAhead} days ahead',
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: AppSpacing.lg),
                _visitField('Date', bookingDate(_start), _date),
                const SizedBox(height: AppSpacing.sm),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final start = _visitField('Start time', bookingTime(_start), () => _time(true));
                    final end = _visitField('End time', bookingTime(_end), () => _time(false));
                    if (constraints.maxWidth < 320 || MediaQuery.textScalerOf(context).scale(14) > 19) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [start, const SizedBox(height: 8), end],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: start),
                        const SizedBox(width: 8),
                        Expanded(child: end),
                      ],
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _people,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onFieldSubmitted: (_) => _submit(),
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  decoration: const InputDecoration(
                    labelText: 'People',
                    helperText: 'Include yourself',
                    prefixIcon: Icon(AppIcons.people),
                  ),
                  validator: (value) => (int.tryParse(value?.trim() ?? '') ?? 0) < 1 ? 'Enter at least 1 person' : null,
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.md),
                    child: Text(_error!, style: AppTextStyles.error),
                  ),
                const SizedBox(height: AppSpacing.lg),
                VoyoAction(onPressed: _submit, child: const Text('Find matching rooms')),
                const SizedBox(height: AppSpacing.sm),
                const Text(
                  'Results show availability for your whole visit. Every request still needs admin approval.',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
