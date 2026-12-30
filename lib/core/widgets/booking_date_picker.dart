import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../campus_time.dart';
import 'voyo_widgets.dart';

/// A single booking day, with the visual composition of Voyo's Select dates page.
/// Values are calendar dates; callers retain their own campus-time conversion.
Future<DateTime?> showBookingDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  String? visitSummary,
}) => Navigator.of(context, rootNavigator: true).push<DateTime>(
  MaterialPageRoute(
    builder: (_) => BookingDatePickerPage(
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      visitSummary: visitSummary,
    ),
  ),
);

class BookingDatePickerPage extends StatefulWidget {
  const BookingDatePickerPage({
    super.key,
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    this.visitSummary,
  });

  final DateTime initialDate, firstDate, lastDate;
  final String? visitSummary;

  @override
  State<BookingDatePickerPage> createState() => _BookingDatePickerPageState();
}

class _BookingDatePickerPageState extends State<BookingDatePickerPage> {
  final _entryForm = GlobalKey<FormState>();
  late final _first = DateUtils.dateOnly(widget.firstDate);
  late final _last = DateUtils.dateOnly(widget.lastDate);
  late final _initial = _clamp(widget.initialDate);
  late DateTime _selected = _initial;
  late DateTime _month = DateTime(_selected.year, _selected.month);
  bool _typing = false;

  DateTime _clamp(DateTime value) {
    final day = DateUtils.dateOnly(value);
    return day.isBefore(_first)
        ? _first
        : day.isAfter(_last)
        ? _last
        : day;
  }

  bool _allowed(DateTime day) => !day.isBefore(_first) && !day.isAfter(_last);

  void _select(DateTime day) => setState(() {
    _selected = day;
    _month = DateTime(day.year, day.month);
    _typing = false;
  });

  void _confirm() {
    if (_typing) {
      if (!_entryForm.currentState!.validate()) return;
      _entryForm.currentState!.save();
    }
    Navigator.pop(context, _selected);
  }

  BoxDecoration get _floatingSurface => BoxDecoration(
    color: AppColors.surface,
    borderRadius: BorderRadius.circular(24),
    boxShadow: [
      BoxShadow(color: AppColors.heading.withValues(alpha: .045), blurRadius: 24, offset: const Offset(0, 8)),
    ],
  );

  Widget _summary(MaterialLocalizations labels) => Container(
    padding: const EdgeInsets.all(6),
    decoration: _floatingSurface,
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(18)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Selected date', style: AppTextStyles.caption.copyWith(color: AppColors.onHeroMuted)),
                  const SizedBox(height: 4),
                  Text(
                    labels.formatMediumDate(_selected),
                    style: AppTextStyles.cardTitle.copyWith(color: AppColors.surface),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Your visit', style: AppTextStyles.caption),
                  const SizedBox(height: 4),
                  Text(widget.visitSummary ?? 'Choose time next', style: AppTextStyles.cardTitle),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _calendar(MaterialLocalizations labels) {
    final previous = DateTime(_month.year, _month.month - 1);
    final next = DateTime(_month.year, _month.month + 1);
    final offset = (_month.weekday - DateTime.monday) % 7;
    final count = DateUtils.getDaysInMonth(_month.year, _month.month);
    final rows = ((offset + count) / 7).ceil();
    return Container(
      decoration: _floatingSurface,
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: labels.previousMonthTooltip,
                onPressed: DateTime(_month.year, _month.month, 0).isBefore(_first)
                    ? null
                    : () => setState(() => _month = previous),
                icon: Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(color: AppColors.tonal, shape: BoxShape.circle),
                  child: const Icon(AppIcons.chevronLeft, size: 20),
                ),
              ),
              Expanded(
                child: Semantics(
                  header: true,
                  liveRegion: true,
                  child: Text(
                    labels.formatMonthYear(_month),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.cardTitle,
                  ),
                ),
              ),
              IconButton(
                tooltip: labels.nextMonthTooltip,
                onPressed: next.isAfter(_last) ? null : () => setState(() => _month = next),
                icon: Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(color: AppColors.tonal, shape: BoxShape.circle),
                  child: const Icon(AppIcons.chevronRight, size: 20),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ExcludeSemantics(
            child: Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Text(
                      labels.narrowWeekdays[(i + 1) % 7],
                      textAlign: TextAlign.center,
                      style: AppTextStyles.caption,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          for (var row = 0; row < rows; row++)
            Row(
              children: [
                for (var col = 0; col < 7; col++) Expanded(child: _day(row * 7 + col - offset + 1, count, labels)),
              ],
            ),
        ],
      ),
    );
  }

  Widget _day(int number, int count, MaterialLocalizations labels) {
    if (number < 1 || number > count) return const SizedBox(height: 48);
    final day = DateTime(_month.year, _month.month, number);
    final selected = DateUtils.isSameDay(day, _selected);
    final today = DateUtils.isSameDay(day, campusTime(DateTime.now()));
    final enabled = _allowed(day);
    return MergeSemantics(
      child: Semantics(
        label: labels.formatFullDate(day),
        selected: selected,
        enabled: enabled,
        button: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: TextButton(
            key: ValueKey('booking-day-${day.year}-${day.month}-${day.day}'),
            onPressed: enabled ? () => _select(day) : null,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(48, 48),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: const CircleBorder(),
            ),
            child: ExcludeSemantics(
              child: Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? AppColors.dateAccent : null,
                  border: selected
                      ? Border.all(color: AppColors.dateAccentSurface, width: 3)
                      : today
                      ? Border.all(color: AppColors.controlBorder)
                      : null,
                ),
                child: Text(
                  labels.formatDecimal(number),
                  style: AppTextStyles.label.copyWith(
                    color: selected
                        ? AppColors.onDateAccent
                        : enabled
                        ? AppColors.heading
                        : AppColors.controlBorder,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _footer(MaterialLocalizations labels) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final summary = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(labels.formatMediumDate(_selected), style: AppTextStyles.cardTitle),
              Text('${_selected.year} · Single day', style: AppTextStyles.caption),
            ],
          );
          final confirm = VoyoAction(onPressed: _confirm, child: const Text('Confirm date'));
          if (MediaQuery.textScalerOf(context).scale(14) > 19 || constraints.maxWidth < 320) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [summary, const SizedBox(height: 12), confirm],
            );
          }
          return Row(
            children: [
              Expanded(child: summary),
              const SizedBox(width: 16),
              confirm,
            ],
          );
        },
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final labels = MaterialLocalizations.of(context);
    final today = DateUtils.dateOnly(campusTime(DateTime.now()));
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    return VoyoCanvas(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        bottomNavigationBar: _footer(labels),
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  Row(
                    children: [
                      BackButton(style: IconButton.styleFrom(backgroundColor: AppColors.surface)),
                      const Spacer(),
                      IconButton(
                        tooltip: _typing ? 'Show calendar' : 'Enter date',
                        onPressed: () => setState(() => _typing = !_typing),
                        icon: Icon(_typing ? AppIcons.calendar : AppIcons.keyboard),
                      ),
                      TextButton(
                        onPressed: () => _select(_initial),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.dateAccentText,
                          backgroundColor: AppColors.surface,
                        ),
                        child: const Text('Reset'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Semantics(
                    header: true,
                    child: Text.rich(
                      TextSpan(
                        children: [
                          const TextSpan(text: 'When do you need '),
                          TextSpan(
                            text: 'a room?',
                            style: const TextStyle(color: AppColors.dateAccentText),
                          ),
                        ],
                      ),
                      style: AppTextStyles.editorialHeading,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _summary(labels),
                  const SizedBox(height: 24),
                  if (_typing)
                    Form(
                      key: _entryForm,
                      child: InputDatePickerFormField(
                        initialDate: _selected,
                        firstDate: _first,
                        lastDate: _last,
                        autofocus: true,
                        onDateSaved: (date) => _selected = date,
                        onDateSubmitted: (date) {
                          _select(date);
                          _confirm();
                        },
                      ),
                    )
                  else
                    _calendar(labels),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    children: [
                      if (_allowed(today)) _shortcut('Today', today),
                      if (_allowed(tomorrow)) _shortcut('Tomorrow', tomorrow),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _shortcut(String title, DateTime date) => TextButton(
    onPressed: () => _select(date),
    style: TextButton.styleFrom(
      foregroundColor: DateUtils.isSameDay(date, _selected) ? AppColors.surface : AppColors.heading,
      backgroundColor: DateUtils.isSameDay(date, _selected) ? AppColors.primary : AppColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 18),
    ),
    child: Text(title),
  );
}
