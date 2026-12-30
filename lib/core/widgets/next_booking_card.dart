import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../theme/app_theme.dart';
import '../../features/connectivity/connectivity_cubit.dart';
import '../../data/models/booking.dart';
import '../../data/repositories/booking_repository.dart';
import '../../features/booking/bloc/booking_bloc.dart';
import '../../features/dashboard/bloc/dashboard_bloc.dart';
import 'booking_card.dart';
import 'status_chip.dart';
import 'voyo_widgets.dart';

class NextBookingCard extends StatelessWidget {
  const NextBookingCard({super.key, required this.booking});
  final Booking booking;
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    if (!booking.canCheckInAt(now) && !booking.canCheckOutAt(now)) {
      return _NextBookingContent(booking: booking);
    }
    return BlocProvider(
      key: ValueKey(booking.id),
      create: (context) => BookingCubit(context.read<BookingRepository>()),
      child: BlocConsumer<BookingCubit, BookingState>(
        listenWhen: (a, b) => a.message != b.message && b.message != null,
        listener: (context, state) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message!)));
          if (state.phase == BookingPhase.ready) {
            context.read<DashboardBloc?>()?.add(const DashboardRetry());
          }
        },
        builder: (context, state) => _NextBookingContent(
          booking: state.current ?? booking,
          busy: state.phase == BookingPhase.submitting,
          onAction: () => (state.current ?? booking).canCheckOutAt(DateTime.now())
              ? context.read<BookingCubit>().checkOut(booking.id)
              : context.read<BookingCubit>().checkIn(booking.id),
        ),
      ),
    );
  }
}

class _NextBookingContent extends StatelessWidget {
  const _NextBookingContent({required this.booking, this.busy = false, this.onAction});
  final Booking booking;
  final bool busy;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final offline = context.watch<ConnectivityCubit?>()?.state == Reachability.offline;
    final checkIn = booking.canCheckInAt(now), checkOut = booking.canCheckOutAt(now);
    final action = checkOut
        ? 'Check out'
        : checkIn
        ? 'Check in'
        : booking.status == 'pending'
        ? 'Track request'
        : 'View booking';
    return Card(
      color: AppColors.tonal,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.radius)),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: StatusChip(status: booking.displayStatus),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(booking.roomName, style: AppTextStyles.roomTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(bookingSchedule(booking.start, booking.end), style: AppTextStyles.cardTitle),
            Text(booking.building, style: AppTextStyles.caption),
            const SizedBox(height: AppSpacing.sm),
            if (checkIn || checkOut) ...[
              Text(
                checkIn ? 'Ready to check in' : 'Ready to leave?',
                style: AppTextStyles.caption.copyWith(color: AppColors.success),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            const SizedBox(height: AppSpacing.xs),
            VoyoAction(
              onPressed: checkIn || checkOut
                  ? offline || busy
                        ? null
                        : onAction
                  : () => showBookingDetails(context, booking),
              child: Text(busy ? 'Updating…' : action),
            ),
            if (checkIn || checkOut)
              TextButton(onPressed: () => showBookingDetails(context, booking), child: const Text('View details')),
            if (offline)
              const Text(
                'You can view saved details. Check-in and check-out need an internet connection.',
                style: AppTextStyles.caption,
              ),
          ],
        ),
      ),
    );
  }
}
