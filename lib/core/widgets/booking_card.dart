import '../../features/connectivity/connectivity_cubit.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../theme/app_theme.dart';
import '../campus_time.dart';
import 'status_chip.dart';
import '../../data/models/booking.dart';
import '../../features/booking/bloc/booking_bloc.dart';
import '../../features/booking/screens/booking_qr_screen.dart';

String bookingDate(DateTime d) {
  d = campusTime(d);
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${d.day} ${months[d.month - 1]} ${d.year}';
}

String bookingTime(DateTime d) {
  d = campusTime(d);
  return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

String bookingSchedule(DateTime start, DateTime end) {
  start = campusTime(start);
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return '${days[start.weekday - 1]} ${bookingDate(start)} · ${bookingTime(start)}–${bookingTime(end)}';
}

class BookingCard extends StatelessWidget {
  const BookingCard({
    super.key,
    required this.booking,
    this.showCancel = false,
    this.showQr = false,
    this.showCheck = false,
  });
  final Booking booking;
  final bool showCancel, showQr, showCheck;
  @override
  Widget build(BuildContext context) {
    final b = booking;
    final offline = context.watch<ConnectivityCubit?>()?.state == Reachability.offline;
    final busy =
        offline ||
        (showCancel || showCheck) &&
            context.select((BookingCubit cubit) => cubit.state.phase == BookingPhase.submitting);
    final now = DateTime.now();
    final active = b.status == 'approved' && b.checkedOutAt == null && b.isActiveAt(now);
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: InkWell(
        onTap: () => showBookingDetails(context, b),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (offline) const Text('Booking needs an internet connection', style: AppTextStyles.caption),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [StatusChip(status: b.displayStatus)],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(b.roomName, style: AppTextStyles.roomTitle),
              const SizedBox(height: AppSpacing.xs),
              Text(bookingSchedule(b.start, b.end), style: AppTextStyles.cardTitle),
              const SizedBox(height: AppSpacing.xs),
              Text('${b.building} · ${b.attendees} participants', style: AppTextStyles.caption),
              if (b.documents.isNotEmpty)
                Chip(
                  avatar: const Icon(AppIcons.document, size: AppSpacing.lg),
                  label: Text('${b.documents.length} documents'),
                ),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  if (!showQr || !active || b.checkedInAt != null)
                    TextButton(onPressed: () => showBookingDetails(context, b), child: const Text('View details')),
                  if (showCheck && active && b.checkedInAt != null)
                    FilledButton(
                      onPressed: busy || !b.canCheckOutAt(now)
                          ? null
                          : () => context.read<BookingCubit>().checkOut(b.id),
                      child: const Text('Check out'),
                    ),
                  if (showCheck && active && b.checkedInAt == null && b.canCheckInAt(now))
                    FilledButton(
                      onPressed: busy ? null : () => context.read<BookingCubit>().checkIn(b.id),
                      child: const Text('Check in'),
                    ),
                  if (showQr && active && b.checkedInAt == null && !b.canCheckInAt(now))
                    FilledButton.tonal(onPressed: () => showBookingDetails(context, b), child: const Text('View QR')),
                  if (showCancel && b.canCancel && b.checkedInAt == null)
                    TextButton(
                      onPressed: busy ? null : () => cancelBooking(context, b),
                      child: Text(
                        b.status == 'pending' ? 'Cancel request' : 'Cancel booking',
                        style: AppTextStyles.error,
                      ),
                    ),
                  if (b.status == 'rejected')
                    TextButton(onPressed: () => showBookingDetails(context, b), child: const Text('View reason')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void showBookingDetails(BuildContext context, Booking booking) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => BookingQrScreen(bookingId: booking.id)));

Future<void> cancelBooking(BuildContext context, Booking booking) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: const Text('Cancel this booking?'),
      content: const Text("This can't be undone."),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Keep')),
        FilledButton(
          style: AppTheme.destructiveButtonStyle,
          onPressed: () => Navigator.pop(dialog, true),
          child: const Text('Cancel booking'),
        ),
      ],
    ),
  );
  if (confirmed == true && context.mounted) await context.read<BookingCubit>().cancel(booking.id);
}
