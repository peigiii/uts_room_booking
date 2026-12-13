import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/widgets/voyo_widgets.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/draft_guard.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/report_image_source.dart';
import '../../../data/repositories/report_repository.dart';
import '../../../data/repositories/room_repository.dart';
import '../bloc/reports_bloc.dart';
import 'my_reports_screen.dart';
import '../../../core/widgets/page_sections.dart';
import '../../../core/widgets/booking_progress.dart';

String? validateReportDescription(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Please describe the problem';
  }
  if (value.trim().length < 10) {
    return 'Please enter at least 10 characters';
  }
  return value.trim().length > 500 ? 'Please enter no more than 500 characters' : null;
}

class ReportRoomProblemScreen extends StatelessWidget {
  const ReportRoomProblemScreen({super.key, this.initialReports = false, this.initialRoomId});
  final bool initialReports;
  final String? initialRoomId;
  static const categories = [
    'Air Conditioning',
    'Projector / Display',
    'Computer / Equipment',
    'Lighting',
    'Furniture',
    'Cleanliness',
    'Internet / Wi-Fi',
    'Other',
  ];
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        ReportsBloc(context.read<ReportRepository>(), context.read<RoomRepository>(), context.read<ReportImageSource>())
          ..add(ReportsStarted(initialRoomId: initialRoomId)),
    child: _ReportView(initialReports: initialReports),
  );
}

class _ReportView extends StatefulWidget {
  const _ReportView({required this.initialReports});
  final bool initialReports;
  @override
  State<_ReportView> createState() => _ReportViewState();
}

class _ReportViewState extends State<_ReportView> {
  final _formKey = GlobalKey<FormState>();
  final _description = TextEditingController();
  @override
  void initState() {
    super.initState();
    _description.addListener(_draftChanged);
  }

  void _draftChanged() => setState(() {});
  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      context.read<ReportsBloc>().add(ReportSubmitted(_description.text));
    }
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<ReportsBloc, ReportsState>(
    listenWhen: (previous, current) => previous.message != current.message || previous.error != current.error,
    listener: (context, state) {
      if (state.message != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message!)));
      }
      if (state.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.error!)));
      }
      if (!state.submitting &&
          (state.message == 'Room problem reported successfully.' ||
              (state.error?.startsWith('Report saved,') ?? false))) {
        _description.clear();
      }
    },
    builder: (context, state) => DraftGuard(
      hasChanges: _description.text.trim().isNotEmpty || state.category != null || state.image != null,
      busy: state.submitting,
      child: DefaultTabController(
        length: 2,
        initialIndex: widget.initialReports ? 1 : 0,
        child: VoyoScaffold(
          appBar: AppBar(
            title: const Text('Report a problem'),
            bottom: const PillTabBar(
              tabs: [
                Tab(text: 'New report'),
                Tab(text: 'My reports'),
              ],
            ),
          ),
          body: TabBarView(children: [_form(context, state), const MyReportsScreen()]),
        ),
      ),
    ),
  );
  Widget _form(BuildContext context, ReportsState state) => VoyoScaffold(
    bottomNavigationBar: PageActionBar(
      child: VoyoAction(
        onPressed: state.submitting ? null : _submit,
        child: Text(state.submitting ? 'Submitting…' : 'Submit report'),
      ),
    ),
    body: Form(
      key: _formKey,
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.all(AppSpacing.screenMargin),
        children: [
          const FormSectionHeading(
            number: '01',
            title: 'Room and problem',
            subtitle: 'Required fields · Follow progress in My reports',
          ),
          FormField<String>(
            key: ValueKey(('room', state.selectedRoomId)),
            initialValue: state.selectedRoomId,
            validator: (_) => state.selectedRoomId == null ? 'Please select a room' : null,
            builder: (field) => InkWell(
              onTap: state.submitting
                  ? null
                  : () async {
                      FocusManager.instance.primaryFocus?.unfocus();
                      final roomId = await showModalBottomSheet<String>(
                        context: context,
                        showDragHandle: true,
                        builder: (sheet) => SafeArea(
                          child: ListView(
                            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                            shrinkWrap: true,
                            children: [
                              for (final room in state.rooms)
                                ListTile(
                                  title: Text(room.name),
                                  selected: room.id == state.selectedRoomId,
                                  onTap: () => Navigator.pop(sheet, room.id),
                                ),
                            ],
                          ),
                        ),
                      );
                      if (roomId != null && context.mounted) context.read<ReportsBloc>().add(ReportRoomChanged(roomId));
                    },
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Room',
                  prefixIcon: const Icon(AppIcons.rooms),
                  suffixIcon: const Icon(AppIcons.expandMore),
                  errorText: field.errorText,
                ),
                child: Text(
                  state.rooms.where((room) => room.id == state.selectedRoomId).map((room) => room.name).firstOrNull ??
                      'Select room',
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          FormField<String>(
            key: ValueKey(('category', state.category)),
            initialValue: state.category,
            validator: (_) => state.category == null ? 'Please select a problem category' : null,
            builder: (field) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Category', style: AppTextStyles.label),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final category in ReportRoomProblemScreen.categories)
                      ChoiceChip(
                        label: Text(category),
                        selected: state.category == category,
                        onSelected: state.submitting
                            ? null
                            : (_) => context.read<ReportsBloc>().add(ReportCategoryChanged(category)),
                      ),
                  ],
                ),
                if (field.hasError) Text(field.errorText!, style: AppTextStyles.error),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          TextFormField(
            controller: _description,
            enabled: !state.submitting,
            maxLines: 5,
            maxLength: 500,
            decoration: InputDecoration(
              labelText: 'Description (required)',
              hintText: state.category == null
                  ? 'What happened and where?'
                  : 'Describe the ${state.category!.toLowerCase()} issue',
              helperText: 'What is affected? Where in the room? · 10–500 characters',
            ),
            validator: validateReportDescription,
          ),
          const SizedBox(height: AppSpacing.xl),
          Card(
            color: AppColors.tonal,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                children: [
                  Wrap(
                    spacing: AppSpacing.sm,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: state.submitting
                            ? null
                            : () => context.read<ReportsBloc>().add(const ReportImagePicked(true)),
                        icon: const Icon(AppIcons.camera),
                        label: const Text('Camera'),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: state.submitting
                            ? null
                            : () => context.read<ReportsBloc>().add(const ReportImagePicked(false)),
                        icon: const Icon(AppIcons.photos),
                        label: const Text('Gallery'),
                      ),
                    ],
                  ),
                  if (state.image != null)
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
                          child: Image.file(
                            File(state.image!.path),
                            width: AppSpacing.buttonHeight,
                            height: AppSpacing.buttonHeight,
                            fit: BoxFit.cover,
                            errorBuilder: (_, error, stack) => const Icon(AppIcons.brokenImage),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Remove photo',
                          onPressed: state.submitting
                              ? null
                              : () => context.read<ReportsBloc>().add(const ReportImageRemoved()),
                          icon: const Icon(AppIcons.close),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
