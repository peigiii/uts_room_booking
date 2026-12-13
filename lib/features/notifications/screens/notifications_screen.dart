import 'package:flutter/material.dart';

import '../../../core/widgets/voyo_widgets.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../core/widgets/notification_text.dart';
import '../../../core/widgets/booking_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_sections.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/app_loading.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/app_notification.dart';
import '../../../data/repositories/notification_repository.dart';
import '../bloc/notifications_bloc.dart';
import '../../../core/navigation/app_navigation.dart';
import '../../reports/screens/report_room_problem_screen.dart';
import '../../booking/screens/booking_qr_screen.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => NotificationsBloc(context.read<NotificationRepository>())..add(const NotificationsStarted()),
    child: const _NotificationsView(),
  );
}

class _NotificationsView extends StatefulWidget {
  const _NotificationsView();
  @override
  State<_NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends State<_NotificationsView> {
  static const green = AppColors.navigationAccent;
  static const statuses = [
    'pending',
    'approved',
    'rejected',
    'cancelled',
    'completed',
    'open',
    'in_progress',
    'resolved',
  ];
  IconData icon(String type) => statuses.contains(type.toLowerCase())
      ? StatusChip.iconFor(type)
      : type == 'reminder'
      ? AppIcons.notificationsActive
      : AppIcons.notifications;
  Color color(String type) => statuses.contains(type.toLowerCase())
      ? StatusChip.colorFor(type)
      : type == 'reminder'
      ? AppColors.primary
      : AppColors.primary;
  String time(DateTime date) {
    final age = DateTime.now().difference(date);
    if (age.inMinutes < 1) return 'Just now';
    if (age.inMinutes < 60) return '${age.inMinutes} min ago';
    if (age.inHours < 24) return '${age.inHours} h ago';
    return bookingDate(date);
  }

  void details(AppNotification item) {
    if (!item.isRead) {
      context.read<NotificationsBloc>().add(NotificationMarkRead(item.id));
    }
    if (item.bookingId case final bookingId?) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => BookingQrScreen(bookingId: bookingId)));
      return;
    }
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(icon(item.type), color: color(item.type)),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(notificationText(item.title))),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(notificationText(item.body)),
            const SizedBox(height: AppSpacing.lg),
            Text(time(item.createdAt), style: AppTextStyles.caption),
          ],
        ),
        actions: [
          if (statuses.contains(item.type.toLowerCase()) || {'reminder', 'booking_status'}.contains(item.type))
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                if ({'open', 'in_progress', 'resolved'}.contains(item.type.toLowerCase())) {
                  Navigator.of(this.context)
                      .push(MaterialPageRoute(builder: (_) => const ReportRoomProblemScreen(initialReports: true)));
                } else {
                  openBookings(
                    this.context,
                    past: {'rejected', 'cancelled', 'completed'}.contains(item.type.toLowerCase()),
                  );
                }
              },
              child: Text(
                {'open', 'in_progress', 'resolved'}.contains(item.type.toLowerCase())
                    ? 'Open reports'
                    : 'Open bookings',
              ),
            ),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<NotificationsBloc, NotificationsState>(
    listenWhen: (a, b) => b.message != null && a.message != b.message,
    listener: (context, state) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message!))),
    builder: (context, state) {
      final items = [...state.items]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      bool today(AppNotification item) => DateUtils.isSameDay(item.createdAt, DateTime.now());
      return VoyoScaffold(
        appBar: AppBar(
          title: const Text('Notifications'),
          actions: [
            IconButton(
              tooltip: 'Mark all read',
              onPressed: state.unreadCount == 0 || state.busy
                  ? null
                  : () => context.read<NotificationsBloc>().add(const NotificationsMarkAllRead()),
              icon: const Icon(AppIcons.doneAll),
            ),
          ],
        ),
        body: state.phase == NotificationsPhase.loading
            ? const AppLoading()
            : state.phase == NotificationsPhase.error
            ? ErrorState(
                message: 'Unable to load notifications.',
                onRetry: () => context.read<NotificationsBloc>().add(const NotificationsRetry()),
              )
            : RefreshIndicator(
                onRefresh: () async => context.read<NotificationsBloc>().add(const NotificationsRetry()),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppSpacing.screenMargin),
                  children: [
                    const PageIntro(
                      eyebrow: '',
                      title: 'Your updates',
                      subtitle: 'Booking decisions, reminders and report progress.',
                    ),
                    if (state.unreadCount > 0)
                      Text(
                        '${state.unreadCount} unread ${state.unreadCount == 1 ? 'update' : 'updates'}',
                        style: AppTextStyles.cardTitle,
                      ),
                    if (items.isEmpty) const EmptyState(message: "You're all caught up"),
                    for (var i = 0; i < items.length; i++) ...[
                      if (i == 0 || today(items[i - 1]) != today(items[i]))
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                          child: Text(today(items[i]) ? 'Today' : 'Earlier', style: AppTextStyles.label),
                        ),
                      Card(
                        color: items[i].isRead ? AppColors.surface : AppColors.brandTint,
                        margin: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                            vertical: AppSpacing.md,
                          ),
                          leading: CircleAvatar(
                            backgroundColor: StatusChip.backgroundFor(items[i].type),
                            child: Icon(icon(items[i].type), color: color(items[i].type)),
                          ),
                          title: Text(
                            notificationText(items[i].title),
                            style: items[i].isRead ? AppTextStyles.notificationRead : AppTextStyles.label,
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(notificationText(items[i].body), style: AppTextStyles.notificationRead),
                              const SizedBox(height: AppSpacing.sm),
                              Text(time(items[i].createdAt), style: AppTextStyles.caption),
                              if (items[i].bookingId != null)
                                const Padding(
                                  padding: EdgeInsets.only(top: AppSpacing.xs),
                                  child: Text('View booking →', style: AppTextStyles.label),
                                ),
                            ],
                          ),
                          trailing: items[i].isRead
                              ? null
                              : const Icon(AppIcons.dot, size: AppSpacing.sm, color: green),
                          onTap: state.busy ? null : () => details(items[i]),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
      );
    },
  );
}
