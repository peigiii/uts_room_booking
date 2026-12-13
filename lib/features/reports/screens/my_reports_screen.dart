import 'package:flutter/material.dart';

import '../../../core/campus_time.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/app_loading.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../core/widgets/room_image.dart';
import '../bloc/reports_bloc.dart';
import '../../../core/widgets/page_sections.dart';

class MyReportsScreen extends StatelessWidget {
  const MyReportsScreen({super.key});
  @override
  Widget build(BuildContext context) => BlocBuilder<ReportsBloc, ReportsState>(
    builder: (context, state) {
      if (state.loading) return const AppLoading();
      if (state.error != null && state.reports.isEmpty) {
        return ErrorState(
          message: state.error!,
          onRetry: () => context.read<ReportsBloc>().add(const ReportsStarted()),
        );
      }
      return RefreshIndicator(
        onRefresh: () async => context.read<ReportsBloc>().add(const ReportsStarted()),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.screenMargin),
          children: [
            const PageIntro(
              eyebrow: 'YOUR REPORTS',
              title: 'Reported issues',
              subtitle: 'Follow the progress of the room issues you have reported.',
            ),
            if (state.reports.isEmpty) const EmptyState(message: 'No reports yet'),
            for (final report in state.reports)
              Builder(
                builder: (context) {
                  final category = report.description.startsWith('Category: ')
                      ? report.description.split('\n').first.substring(10).trim()
                      : null;
                  final description = category == null
                      ? report.description
                      : report.description.split('\n').skip(1).join('\n').trim();
                  return Card(
                    margin: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: AppSpacing.imageSize,
                                child: RoomImage(
                                  imageUrl: report.imageUrl,
                                  height: AppSpacing.imageSize,
                                  fallbackIcon: AppIcons.warning,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${report.roomName}${category == null ? '' : ' · $category'}',
                                      style: AppTextStyles.cardTitle,
                                    ),
                                    Text(
                                      description,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.body,
                                    ),
                                    Text(
                                      MaterialLocalizations.of(context).formatMediumDate(campusTime(report.createdAt)),
                                      style: AppTextStyles.caption,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          StatusChip(status: report.status),
                          if (state.pendingUploads.containsKey(report.id))
                            TextButton(
                              onPressed: () => context.read<ReportsBloc>().add(ReportUploadRetried(report.id)),
                              child: const Text('Retry Upload'),
                            ),
                          TextButton(
                            onPressed: () => showDialog<void>(
                              context: context,
                              builder: (dialog) => AlertDialog(
                                title: Text(report.roomName),
                                content: SingleChildScrollView(child: Text(report.description)),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('Close')),
                                ],
                              ),
                            ),
                            child: const Text('View details'),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      );
    },
  );
}
