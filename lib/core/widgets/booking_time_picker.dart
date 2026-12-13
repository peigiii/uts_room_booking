import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import 'voyo_widgets.dart';

Future<TimeOfDay?> showBookingTimePicker({
  required BuildContext context,
  required TimeOfDay initialTime,
  required String title,
}) => showModalBottomSheet<TimeOfDay>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => BookingTimePickerSheet(initialTime: initialTime, title: title),
);

class BookingTimePickerSheet extends StatefulWidget {
  const BookingTimePickerSheet({super.key, required this.initialTime, required this.title});
  final TimeOfDay initialTime;
  final String title;
  @override
  State<BookingTimePickerSheet> createState() => _BookingTimePickerSheetState();
}

class _BookingTimePickerSheetState extends State<BookingTimePickerSheet> {
  final _form = GlobalKey<FormState>();
  late int _hour = widget.initialTime.hour, _minute = widget.initialTime.minute;
  late final _hours = TextEditingController(text: '$_hour');
  late final _minutes = TextEditingController(text: _minute.toString().padLeft(2, '0'));
  late final _hourScroll = FixedExtentScrollController(initialItem: _hour);
  late final _minuteScroll = FixedExtentScrollController(initialItem: _minute);
  bool _typing = false;

  @override
  void dispose() {
    _hours.dispose();
    _minutes.dispose();
    _hourScroll.dispose();
    _minuteScroll.dispose();
    super.dispose();
  }

  void _confirm() {
    if (_typing) {
      if (!_form.currentState!.validate()) return;
      _hour = int.parse(_hours.text);
      _minute = int.parse(_minutes.text);
    }
    Navigator.pop(context, TimeOfDay(hour: _hour, minute: _minute));
  }

  Widget _field(String label, TextEditingController controller, int max) => TextFormField(
    controller: controller,
    keyboardType: TextInputType.number,
    textInputAction: label == 'Hour' ? TextInputAction.next : TextInputAction.done,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
    style: AppTextStyles.pageTitle,
    decoration: InputDecoration(labelText: label, helperText: '00–${max.toString().padLeft(2, '0')}'),
    onFieldSubmitted: label == 'Minute' ? (_) => _confirm() : null,
    validator: (value) {
      final parsed = int.tryParse(value ?? '');
      return parsed == null || parsed < 0 || parsed > max ? 'Use 00–$max' : null;
    },
  );

  Widget _wheel(String label, int count, FixedExtentScrollController controller, ValueChanged<int> onChanged) =>
      Expanded(
        child: Column(
          children: [
            Text(label, style: AppTextStyles.caption),
            const SizedBox(height: 8),
            Semantics(
              label: label,
              child: SizedBox(
                height: (MediaQuery.textScalerOf(context).scale(26) * 1.3).clamp(52, 96) * 3.3,
                child: CupertinoPicker(
                  scrollController: controller,
                  itemExtent: (MediaQuery.textScalerOf(context).scale(26) * 1.3).clamp(52, 96),
                  diameterRatio: 1.6,
                  selectionOverlay: CupertinoPickerDefaultSelectionOverlay(
                    background: AppColors.dateAccentSurface.withValues(alpha: .12),
                  ),
                  onSelectedItemChanged: onChanged,
                  children: [
                    for (var i = 0; i < count; i++)
                      Center(
                        child: Text(
                          i.toString().padLeft(2, '0'),
                          style: AppTextStyles.pageTitle.copyWith(fontSize: 26),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final height = (MediaQuery.sizeOf(context).height - keyboard) * .78;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: VoyoCanvas(
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: height.clamp(0, 420),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(widget.title, style: AppTextStyles.editorialHeading)),
                      IconButton(
                        tooltip: _typing ? 'Show time wheels' : 'Enter time',
                        icon: Icon(_typing ? AppIcons.clock : AppIcons.keyboard),
                        onPressed: () => setState(() {
                          if (!_typing) {
                            _hours.text = '$_hour';
                            _minutes.text = _minute.toString().padLeft(2, '0');
                          }
                          _typing = !_typing;
                        }),
                      ),
                      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                    ],
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text('24-hour time · Exact minutes', style: AppTextStyles.caption),
                          const SizedBox(height: 16),
                          VoyoSurface(
                            child: _typing
                                ? Form(
                                    key: _form,
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Expanded(child: _field('Hour', _hours, 23)),
                                        const SizedBox(width: 12),
                                        Expanded(child: _field('Minute', _minutes, 59)),
                                      ],
                                    ),
                                  )
                                : Row(
                                    children: [
                                      _wheel('Hour', 24, _hourScroll, (value) => setState(() => _hour = value)),
                                      Text(':', style: AppTextStyles.pageTitle),
                                      _wheel('Minute', 60, _minuteScroll, (value) => setState(() => _minute = value)),
                                    ],
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  VoyoAction(onPressed: _confirm, child: const Text('Use time')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
