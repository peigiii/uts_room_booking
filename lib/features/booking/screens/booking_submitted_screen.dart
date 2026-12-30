import 'package:flutter/material.dart';

import '../../../core/widgets/voyo_widgets.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/booking_summary.dart';
import '../../../data/models/booking.dart';
import '../../../core/widgets/booking_card.dart';
import '../../../core/navigation/app_navigation.dart';
import '../../../core/widgets/page_sections.dart';
import '../../../core/widgets/status_chip.dart';

class BookingSubmittedScreen extends StatelessWidget {
  const BookingSubmittedScreen({super.key, required this.booking});
  final Booking booking;

  @override
  Widget build(BuildContext context) => VoyoScaffold(
    bottomNavigationBar: PageActionBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VoyoAction(onPressed: () => viewSubmittedBooking(context, booking.id), child: const Text('View booking')),
          TextButton(onPressed: () => openBookings(context), child: const Text('Go to my bookings')),
        ],
      ),
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenMargin),
        children: [
          const SizedBox(height: AppSpacing.xl),
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.successSurface,
              borderRadius: BorderRadius.circular(AppSpacing.radius),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(child: Icon(AppIcons.check, size: 28, color: AppColors.success)),
                SizedBox(height: AppSpacing.md),
                Text('Request submitted', style: AppTextStyles.editorialHeading),
                SizedBox(height: AppSpacing.sm),
                Text(
                  'Your room is not confirmed yet. We will notify you after admin approval.',
                  style: AppTextStyles.decision,
                ),
                SizedBox(height: AppSpacing.md),
                StatusChip(status: 'pending'),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          BookingSummary(
            roomName: booking.roomName,
            location: booking.building,
            schedule: bookingSchedule(booking.start, booking.end),
          ),
          const SizedBox(height: AppSpacing.xl),
          const DetailSection(
            title: 'What happens next',
            icon: AppIcons.history,
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: Text('1'),
                  title: Text('Admin reviews your request'),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: Text('2'),
                  title: Text('You get notified'),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: Text('3'),
                  title: Text('After approval, check in from 30 minutes before your booking'),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
