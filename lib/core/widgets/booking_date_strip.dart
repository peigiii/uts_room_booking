import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../campus_time.dart';
import 'date_chip.dart';

class BookingDateStrip extends StatefulWidget {
  const BookingDateStrip({super.key, required this.selected, required this.onSelected, this.maxDaysAhead = 13});
  final DateTime selected;
  final ValueChanged<DateTime> onSelected;
  final int maxDaysAhead;
  @override
  State<BookingDateStrip> createState() => _BookingDateStripState();
}

class _BookingDateStripState extends State<BookingDateStrip> {
  final _scroll = ScrollController();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _revealSelected());
  }

  @override
  void didUpdateWidget(covariant BookingDateStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected || oldWidget.maxDaysAhead != widget.maxDaysAhead) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _revealSelected());
    }
  }

  void _revealSelected() {
    if (!mounted || !_scroll.hasClients) return;
    final index = DateUtils.dateOnly(widget.selected).difference(DateUtils.dateOnly(campusTime(DateTime.now()))).inDays;
    final target =
        (index * (AppSpacing.dateWidth + AppSpacing.sm) -
                (_scroll.position.viewportDimension - AppSpacing.dateWidth) / 2)
            .clamp(0.0, _scroll.position.maxScrollExtent);
    _scroll.jumpTo(target);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(campusTime(DateTime.now()));
    return SingleChildScrollView(
      controller: _scroll,
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i <= widget.maxDaysAhead; i++)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: DateChip(
                date: today.add(Duration(days: i)),
                selected: DateUtils.isSameDay(widget.selected, today.add(Duration(days: i))),
                isToday: i == 0,
                hasAvailability: false,
                onTap: () => widget.onSelected(today.add(Duration(days: i))),
              ),
            ),
        ],
      ),
    );
  }
}
