import '../../connectivity/connectivity_cubit.dart';

import 'package:flutter/material.dart';

import '../../../core/widgets/voyo_widgets.dart';

import 'dart:async';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../core/widgets/app_loading.dart';
import '../../../core/widgets/status_timeline.dart';
import '../../../core/widgets/page_sections.dart';
import '../../../core/widgets/error_state.dart';

import 'package:url_launcher/url_launcher.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../data/repositories/booking_repository.dart';
import '../../../data/models/booking.dart';
import '../../reports/screens/report_room_problem_screen.dart';
import '../bloc/booking_bloc.dart';
import '../../../core/widgets/booking_card.dart';

class BookingQrScreen extends StatelessWidget {
  const BookingQrScreen({super.key, required this.bookingId});
  final String bookingId;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => BookingCubit(context.read<BookingRepository>())
      ..loadOne(bookingId)
      ..watch(),
    child: _QrBody(bookingId: bookingId),
  );
}

class _QrBody extends StatefulWidget {
  const _QrBody({required this.bookingId});
  final String bookingId;
  @override
  State<_QrBody> createState() => _QrBodyState();
}

class _QrBodyState extends State<_QrBody> {
  late final Timer _clock;
  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 15), (_) => setState(() {}));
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
      final b = state.current;
      final offline = context.watch<ConnectivityCubit?>()?.state == Reachability.offline;
      final busy = offline || state.phase == BookingPhase.submitting;
      final now = DateTime.now();
      return VoyoScaffold(
        appBar: AppBar(title: const Text('Booking details')),
        bottomNavigationBar: b == null || b.status != 'approved' || b.checkedOutAt != null
            ? null
            : PageActionBar(
                child: VoyoAction(
                  onPressed: busy || !(b.checkedInAt == null ? b.canCheckInAt(now) : b.canCheckOutAt(now))
                      ? null
                      : () => b.checkedInAt == null
                            ? context.read<BookingCubit>().checkIn(b.id)
                            : context.read<BookingCubit>().checkOut(b.id),
                  child: Text(
                    state.phase == BookingPhase.submitting
                        ? 'Updating booking…'
                        : b.checkedInAt == null
                        ? 'Check in'
                        : 'Check out',
                  ),
                ),
              ),
        body: state.phase == BookingPhase.loading
            ? const AppLoading()
            : b == null
            ? ErrorState(
                message: state.message == null
                    ? 'This booking could not be found.'
                    : 'Unable to load your booking. Please try again.',
                onRetry: () => context.read<BookingCubit>().loadOne(widget.bookingId),
              )
            : RefreshIndicator(
                onRefresh: () => context.read<BookingCubit>().loadOne(b.id),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppSpacing.screenMargin),
                  children: [
                    if (offline) const Text('Booking needs an internet connection', style: AppTextStyles.caption),
                    PageIntro(eyebrow: 'YOUR RESERVATION', title: b.roomName, subtitle: b.building),
                    if (b.canCheckInAt(now)) _CheckInCode(booking: b),
                    DetailSection(
                      title: 'Your visit',
                      icon: AppIcons.calendar,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            bookingSchedule(b.start, b.end),
                            style: AppTextStyles.cardTitle.copyWith(color: AppColors.primary),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          StatusChip(status: b.displayStatus),
                        ],
                      ),
                    ),
                    DetailSection(
                      title: 'What to do next',
                      icon: AppIcons.info,
                      child: Text(b.actionGuidanceAt(now), style: AppTextStyles.body),
                    ),
                    if (b.status == 'approved' &&
                        b.checkedInAt == null &&
                        b.checkedOutAt == null &&
                        !now.isAfter(b.end) &&
                        !b.canCheckInAt(now))
                      _CheckInCode(booking: b),
                    DetailSection(
                      title: 'Visit details',
                      icon: AppIcons.people,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DetailRow(label: 'Purpose', value: b.purpose),
                          Text('${b.attendees} participants', style: AppTextStyles.body),
                        ],
                      ),
                    ),
                    StatusTimeline(booking: b),
                    const SizedBox(height: AppSpacing.md),
                    TextButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => ReportRoomProblemScreen(initialRoomId: b.roomId)),
                      ),
                      icon: const Icon(AppIcons.warning, size: 18),
                      label: const Text('Report a room problem'),
                    ),
                    if (b.adminNote != null && b.adminNote!.isNotEmpty)
                      DetailSection(
                        title: 'Admin note',
                        icon: AppIcons.assistant,
                        child: Text(b.adminNote!, style: AppTextStyles.body),
                      ),
                    if (b.documents.isNotEmpty) ...[
                      const Text('DOCUMENTS', style: AppTextStyles.eyebrow),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    for (final document in b.documents)
                      ListTile(
                        leading: const Icon(AppIcons.document),
                        title: Text(document.fileName),
                        subtitle: Text('${(document.size / 1048576).toStringAsFixed(2)} MB'),
                        onTap: () async {
                          try {
                            final url = await context.read<BookingRepository>().documentUrl(document);
                            await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
                          } catch (error) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Unable to open document. Please try again.')),
                              );
                            }
                          }
                        },
                      ),
                    if (b.canCancel && b.checkedInAt == null)
                      TextButton(
                        onPressed: busy ? null : () => cancelBooking(context, b),
                        child: const Text('Cancel booking', style: AppTextStyles.error),
                      ),
                  ],
                ),
              ),
      );
    },
  );
}

class _CheckInCode extends StatelessWidget {
  const _CheckInCode({required this.booking});
  final Booking booking;
  @override
  Widget build(BuildContext context) => DetailSection(
    title: 'Room check-in',
    icon: AppIcons.qrCode,
    child: Column(
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSpacing.qrSize),
            child: AspectRatio(
              aspectRatio: 1,
              child: QrImageView(data: booking.qrToken, backgroundColor: AppColors.surface),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        const Text('Show this at the room to check in', textAlign: TextAlign.center, style: AppTextStyles.caption),
      ],
    ),
  );
}
