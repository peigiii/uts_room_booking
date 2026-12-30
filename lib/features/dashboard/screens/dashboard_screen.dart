import '../../../core/widgets/next_booking_card.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/widgets/voyo_widgets.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/navigation/app_navigation.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/notification_bell.dart';
import '../../../core/widgets/skeleton_box.dart';
import '../../../core/widgets/campus_search_hero.dart';
import '../../../data/repositories/booking_repository.dart';
import '../../../data/repositories/notification_repository.dart';
import '../../assistant/screens/room_assistant_screen.dart';
import '../../location/campus_map_screen.dart';
import '../../notifications/bloc/notifications_bloc.dart';
import '../../notifications/screens/notifications_screen.dart';
import '../../reports/screens/report_room_problem_screen.dart';
import '../bloc/dashboard_bloc.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});
  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (context) =>
            DashboardBloc(context.read<BookingRepository>(), context.read<NotificationRepository>())
              ..add(const DashboardStarted()),
      ),
      BlocProvider(
        create: (context) =>
            NotificationsBloc(context.read<NotificationRepository>())..add(const NotificationsStarted()),
      ),
    ],
    child: const _DashboardView(),
  );
}

class _DashboardView extends StatefulWidget {
  const _DashboardView();
  @override
  State<_DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<_DashboardView> {
  late final Timer _clock;
  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 30), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  void _open(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  Widget _loading() => const SkeletonBox(height: AppSpacing.homeCardHeight);
  @override
  Widget build(BuildContext context) => BlocBuilder<DashboardBloc, DashboardState>(
    builder: (context, state) {
      final now = DateTime.now();
      final booking = state.nextActionAt(now);
      return VoyoScaffold(
        body: SafeArea(
          child: RefreshIndicator(
            onRefresh: () async => context.read<DashboardBloc>().add(const DashboardRetry()),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.screenMargin),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          ExcludeSemantics(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.asset('assets/logo.png', width: 44, height: 44, fit: BoxFit.contain),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          const Flexible(child: Text('UTS SmartRoom', style: AppTextStyles.label)),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    BlocBuilder<NotificationsBloc, NotificationsState>(
                      builder: (context, notifications) => NotificationBell(
                        unread: notifications.unreadCount,
                        onPressed: () => _open(const NotificationsScreen()),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                const Text('Make room for your day.', style: AppTextStyles.editorial),
                const SizedBox(height: AppSpacing.md),
                Text(MaterialLocalizations.of(context).formatFullDate(now), style: AppTextStyles.caption),
                const SizedBox(height: 32),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    const Text('Your bookings', style: AppTextStyles.cardTitle),
                    TextButton(
                      onPressed: () => openBookings(context),
                      child: Text('View all (${state.activeAt(now).length})'),
                    ),
                  ],
                ),
                if (state.phase == DashboardPhase.loading)
                  _loading()
                else if (state.phase == DashboardPhase.error)
                  ErrorState(
                    message: 'Unable to refresh your bookings.',
                    onRetry: () => context.read<DashboardBloc>().add(const DashboardRetry()),
                  )
                else if (booking != null)
                  NextBookingCard(booking: booking)
                else
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
                    child: Text('No active bookings. Find a room for your next visit.', style: AppTextStyles.bodyMuted),
                  ),
                const SizedBox(height: AppSpacing.lg),
                CampusSearchHero(onSearch: () => openRooms(context)),
                const SizedBox(height: AppSpacing.xl),
                const Divider(height: 1),
                const SizedBox(height: AppSpacing.xl),
                const Text('Ask in one sentence', style: AppTextStyles.section),
                const SizedBox(height: AppSpacing.sm),
                const Text('“Tomorrow 2–4 pm, 6 people, with a projector.”', style: AppTextStyles.bodyMuted),
                const SizedBox(height: AppSpacing.sm),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => _open(const RoomAssistantScreen()),
                    icon: const Icon(AppIcons.assistant),
                    label: const Text('Find with assistant'),
                  ),
                ),
                const SizedBox(height: 32),
                const Text('Campus services', style: AppTextStyles.cardTitle),
                const SizedBox(height: AppSpacing.sm),
                LayoutBuilder(
                  builder: (context, constraints) => Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final service in [
                        (
                          title: 'Campus map',
                          subtitle: 'View routes',
                          icon: AppIcons.map,
                          page: const CampusMapScreen(),
                        ),
                        (
                          title: 'Report a problem',
                          subtitle: 'Tell us what happened',
                          icon: AppIcons.warning,
                          page: const ReportRoomProblemScreen(),
                        ),
                      ])
                        SizedBox(
                          width: constraints.maxWidth < 320 || MediaQuery.textScalerOf(context).scale(1) > 1.4
                              ? constraints.maxWidth
                              : (constraints.maxWidth - AppSpacing.sm) / 2,
                          child: Card(
                            color: AppColors.tonal,
                            child: InkWell(
                              onTap: () => _open(service.page),
                              child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(service.title, style: AppTextStyles.label),
                                    const SizedBox(height: AppSpacing.xs),
                                    Row(
                                      children: [
                                        Expanded(child: Text(service.subtitle, style: AppTextStyles.caption)),
                                        ExcludeSemantics(child: Icon(service.icon, size: 18)),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
