import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/booking_date_picker.dart';
import '../../../core/widgets/booking_time_picker.dart';
import '../../../core/widgets/voyo_widgets.dart';
import '../models/room_request.dart';
import '../services/local_request_parser.dart';

class AssistantDetailsDialog extends StatefulWidget {
  const AssistantDetailsDialog({super.key, required this.request, required this.chinese});
  final RoomRequest request;
  final bool chinese;
  @override
  State<AssistantDetailsDialog> createState() => _AssistantDetailsDialogState();
}

class _AssistantDetailsDialogState extends State<AssistantDetailsDialog> {
  final _form = GlobalKey<FormState>();
  late final _date = TextEditingController(text: widget.request.date);
  late final _start = TextEditingController(
    text: widget.request.startMinute == null ? '' : clockTime(widget.request.startMinute!),
  );
  late final _end = TextEditingController(
    text: widget.request.endMinute == null ? '' : clockTime(widget.request.endMinute!),
  );
  late final _people = TextEditingController(text: widget.request.attendees?.toString());
  late final _building = TextEditingController(text: widget.request.building);
  late final _purpose = TextEditingController(text: widget.request.purpose);
  late final _facilities = widget.request.facilities.toSet();
  String? _error;

  @override
  void dispose() {
    for (final controller in [_date, _start, _end, _people, _building, _purpose]) {
      controller.dispose();
    }
    super.dispose();
  }

  int? _minute(String text, {bool end = false}) {
    if (end && text == '24:00') return 1440;
    if (!RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d$').hasMatch(text)) return null;
    final parts = text.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  Future<void> _pickDate() async {
    final now = malaysiaNow();
    final today = DateTime(now.year, now.month, now.day);
    final parsed = DateTime.tryParse(_date.text);
    final last = today.add(const Duration(days: 366));
    final initial = parsed != null && !parsed.isBefore(today) && !parsed.isAfter(last) ? parsed : today;
    final value = await showBookingDatePicker(context: context, initialDate: initial, firstDate: today, lastDate: last);
    if (value != null && mounted) setState(() => _date.text = calendarDate(value));
  }

  Future<void> _pickTime(TextEditingController controller, String title) async {
    FocusScope.of(context).unfocus();
    final minute = _minute(controller.text.trim()) ?? (controller == _end ? 960 : 840);
    final time = await showBookingTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
      title: title,
    );
    if (time != null && mounted) setState(() => controller.text = clockTime(time.hour * 60 + time.minute));
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    final request = RoomRequest(
      date: _date.text.trim(),
      startMinute: _minute(_start.text.trim()),
      endMinute: _minute(_end.text.trim(), end: true),
      attendees: int.tryParse(_people.text.trim()),
      facilities: List.unmodifiable(_facilities),
      building: _building.text.trim().isEmpty ? null : _building.text.trim(),
      purpose: _purpose.text.trim().isEmpty ? null : _purpose.text.trim(),
    );
    final error = request.inputError(widget.chinese) ?? request.missingQuestion(widget.chinese);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, request);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: const BoxDecoration(color: AppColors.primaryContainer, shape: BoxShape.circle),
          child: const Icon(AppIcons.filters, size: AppIcons.actionSize),
        ),
        const SizedBox(width: AppSpacing.sm),
        const Expanded(child: Text('Search details', style: AppTextStyles.editorialHeading)),
      ],
    ),
    content: SizedBox(
      width: double.maxFinite,
      child: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('All times are Malaysia time (UTC+08:00).', style: AppTextStyles.caption),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                controller: _date,
                decoration: InputDecoration(
                  labelText: 'Date (YYYY-MM-DD)',
                  prefixIcon: const Icon(AppIcons.calendar),
                  suffixIcon: IconButton(
                    onPressed: _pickDate,
                    tooltip: 'Choose date',
                    icon: const Icon(AppIcons.expandMore),
                  ),
                ),
                validator: (value) => RoomRequest(date: value?.trim()).day == null ? 'Enter a valid date' : null,
              ),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                controller: _start,
                keyboardType: TextInputType.datetime,
                decoration: InputDecoration(
                  labelText: 'Start (24h, e.g. 14:00)',
                  prefixIcon: const Icon(AppIcons.clock),
                  suffixIcon: IconButton(
                    tooltip: 'Choose start time',
                    onPressed: () => _pickTime(_start, 'Start time'),
                    icon: const Icon(AppIcons.expandMore),
                  ),
                ),
                validator: (value) => _minute(value?.trim() ?? '') == null ? 'Use HH:mm' : null,
              ),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                controller: _end,
                keyboardType: TextInputType.datetime,
                decoration: InputDecoration(
                  labelText: 'End (24h, e.g. 16:00)',
                  prefixIcon: const Icon(AppIcons.clock),
                  suffixIcon: IconButton(
                    tooltip: 'Choose end time',
                    onPressed: () => _pickTime(_end, 'End time'),
                    icon: const Icon(AppIcons.expandMore),
                  ),
                ),
                validator: (value) => _minute(value?.trim() ?? '', end: true) == null ? 'Use HH:mm' : null,
              ),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                controller: _people,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'People', prefixIcon: Icon(AppIcons.people)),
                validator: (value) {
                  final count = int.tryParse(value?.trim() ?? '');
                  return count == null || count < 1 || count > 10000 ? 'Enter 1–10000 people' : null;
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Equipment (optional)', style: AppTextStyles.label),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: {...LocalRequestParser.facilityAliases.keys, ..._facilities}
                    .map(
                      (facility) => FilterChip(
                        avatar: Icon(AppIcons.facility(facility), size: AppSpacing.iconSmall),
                        label: Text(facility),
                        selected: _facilities.contains(facility),
                        onSelected: (selected) =>
                            setState(() => selected ? _facilities.add(facility) : _facilities.remove(facility)),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                controller: _building,
                maxLength: 160,
                decoration: const InputDecoration(labelText: 'Building (optional)', prefixIcon: Icon(AppIcons.rooms)),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _purpose,
                maxLength: 500,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Booking purpose (optional)',
                  prefixIcon: Icon(AppIcons.document),
                ),
              ),
              if (_error != null) Text(_error!, style: AppTextStyles.error),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel')),
      VoyoAction(onPressed: _submit, child: const Text('Find rooms')),
    ],
  );
}
