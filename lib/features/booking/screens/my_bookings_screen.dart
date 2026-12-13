import 'package:flutter/material.dart';

import '../../../core/widgets/voyo_widgets.dart';

import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/skeleton_box.dart';
import '../../../data/repositories/booking_repository.dart';
import '../../../core/navigation/app_navigation.dart';
import '../bloc/booking_bloc.dart';
import '../../../core/widgets/booking_card.dart';
import '../../../core/widgets/page_sections.dart';

class MyBookingsScreen extends StatelessWidget {
  const MyBookingsScreen({super.key, this.initialPast = false});
  final bool initialPast;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => BookingCubit(context.read<BookingRepository>())
      ..load()
      ..watch(),
    child: _MyBookings(initialPast: initialPast),
  );
}

class _MyBookings extends StatefulWidget {
  const _MyBookings({required this.initialPast});
  final bool initialPast;
  @override
  State<_MyBookings> createState() => _MyBookingsState();
}

class _MyBookingsState extends State<_MyBookings> {
  late bool _past;
  late final Timer _clock;
  @override
  void initState() {
    super.initState();
    _past = widget.initialPast;
    _clock = Timer.periodic(const Duration(seconds: 30), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<BookingCubit, BookingState>(
    listenWhen: (a, b) => a.message != b.message && b.message != null,
    listener: (context, state) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message!))),
    builder: (context, state) {
      final now = DateTime.now();
      final bookings = state.bookings.where((b) {
        final past = !b.isActiveAt(now);
        return _past == past;
      }).toList()..sort((a, b) => _past ? b.start.compareTo(a.start) : a.start.compareTo(b.start));
      return DefaultTabController(
        length: 2,
        initialIndex: widget.initialPast ? 1 : 0,
        child: VoyoScaffold(
          appBar: AppBar(
            title: const BrandPageTitle('My Bookings', compact: true),
            toolbarHeight: (MediaQuery.textScalerOf(context).scale(28) * 1.15 * 2 + AppSpacing.sm).clamp(
              56,
              double.infinity,
            ),
            bottom: PillTabBar(
              onTap: (index) => setState(() => _past = index == 1),
              tabs: const [
                Tab(text: 'Active'),
                Tab(text: 'Past'),
              ],
            ),
          ),
          body: state.phase == BookingPhase.loading
              ? ListView(
                  padding: const EdgeInsets.all(AppSpacing.screenMargin),
                  children: [
                    for (var i = 0; i < 3; i++)
                      const Padding(
                        padding: EdgeInsets.only(bottom: AppSpacing.md),
                        child: SkeletonBox(height: AppSpacing.homeCardHeight),
                      ),
                  ],
                )
              : state.phase == BookingPhase.failure && state.bookings.isEmpty
              ? ErrorState(message: 'Unable to load bookings.', onRetry: () => context.read<BookingCubit>().load())
              : RefreshIndicator(
                  onRefresh: () => context.read<BookingCubit>().load(),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppSpacing.screenMargin),
                    children: [
                      Text(
                        _past ? 'Past requests and completed bookings' : 'Upcoming and active requests',
                        style: AppTextStyles.caption,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (state.phase == BookingPhase.submitting) const LinearProgressIndicator(),
                      if (bookings.isEmpty)
                        EmptyState(
                          message: _past ? 'No past bookings yet' : 'No active bookings',
                          action: _past
                              ? null
                              : VoyoAction(onPressed: () => openRooms(context), child: const Text('Book a room')),
                        ),
                      for (var i = 0; i < bookings.length; i++) ...[
                        if (_past && (i == 0 || !DateUtils.isSameDay(bookings[i - 1].start, bookings[i].start)))
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                            child: Text(
                              MaterialLocalizations.of(context).formatMediumDate(bookings[i].start),
                              style: AppTextStyles.label,
                            ),
                          ),
                        BookingCard(booking: bookings[i], showCancel: !_past, showQr: !_past, showCheck: !_past),
                      ],
                    ],
                  ),
                ),
        ),
      );
    },
  );
}
