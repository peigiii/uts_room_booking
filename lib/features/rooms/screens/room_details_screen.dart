import '../../../core/widgets/page_sections.dart';
import '../../../core/widgets/booking_card.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/widgets/voyo_widgets.dart';

import '../../../core/campus_time.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/room_photo_gallery.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/app_loading.dart';
import '../../../core/widgets/room_today_card.dart';
import '../models/room_search_criteria.dart';
import '../../location/campus_map_screen.dart';
import '../../reports/screens/report_room_problem_screen.dart';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/cache/cached_repositories.dart';
import '../../connectivity/connectivity_cubit.dart';
import '../../../data/models/room_model.dart';
import '../../../data/repositories/room_repository.dart';
import '../../booking/screens/room_availability_screen.dart';
import '../../location/directions.dart';
import '../../location/location_bloc.dart';
import '../../location/room_distance.dart';

class RoomDetailsScreen extends StatefulWidget {
  final RoomModel room;
  const RoomDetailsScreen({
    super.key,
    required this.room,
    this.initialStart,
    this.initialEnd,
    this.initialAttendees = 1,
  });
  final int initialAttendees;
  final DateTime? initialStart, initialEnd;
  @override
  State<RoomDetailsScreen> createState() => _RoomDetailsScreenState();
}

class _RoomDetailsScreenState extends State<RoomDetailsScreen> {
  late Future<RoomModel?> _room;
  late Future<List<BusySlot>> _busy;
  StreamSubscription<String>? _updates;
  StreamSubscription<Reachability>? _connectivity;
  @override
  void initState() {
    super.initState();
    _load();
    final repository = context.read<RoomRepository>();
    final cache = repository is CachedRoomRepository ? repository.context : null;
    if (cache != null) {
      _updates = cache.updates.stream.where((kind) => kind == 'rooms').listen((_) {
        if (mounted) setState(_load);
      });
      _connectivity = cache.connectivity.stream.where((state) => state == Reachability.online).listen((_) {
        if (mounted) setState(_load);
      });
    }
  }

  @override
  void dispose() {
    _updates?.cancel();
    _connectivity?.cancel();
    super.dispose();
  }

  void _load() {
    final repository = context.read<RoomRepository>();
    _room = repository.getRoom(widget.room.id);
    final now = campusTime(widget.initialStart ?? DateTime.now());
    _busy = repository.getBusySlots(
      widget.room.id,
      campusDateTime(now.year, now.month, now.day),
      campusDateTime(now.year, now.month, now.day + 1),
    );
    _busy.ignore();
  }

  @override
  Widget build(BuildContext context) => VoyoScaffold(
    appBar: AppBar(
      title: const Text('Room details'),
      actions: [
        IconButton(
          tooltip: 'Copy room details',
          icon: const Icon(AppIcons.copy),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: '${widget.room.name} · ${widget.room.building}'));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Room details copied')));
            }
          },
        ),
      ],
    ),
    body: FutureBuilder<RoomModel?>(
      future: _room,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) return const AppLoading();
        if (snapshot.hasError) {
          return ErrorState(message: 'Unable to load room details.', onRetry: () => setState(_load));
        }
        final room = snapshot.data;
        if (room == null) return const EmptyState(message: 'Room is no longer available.');
        final point = roomPosition(room);
        final offline = context.watch<ConnectivityCubit?>()?.state == Reachability.offline;
        return VoyoScaffold(
          bottomNavigationBar: PageActionBar(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (offline)
                  const Padding(
                    padding: EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Text('Booking needs an internet connection', style: AppTextStyles.caption),
                  ),
                const Padding(
                  padding: EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Text('Requests need admin approval.', style: AppTextStyles.decision),
                ),
                VoyoAction(
                  onPressed: offline
                      ? null
                      : () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RoomAvailabilityScreen(
                              room: room,
                              initialStart: widget.initialStart,
                              initialEnd: widget.initialEnd,
                              initialAttendees: widget.initialAttendees,
                            ),
                          ),
                        ),
                  child: const Text('Book this room'),
                ),
              ],
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenMargin),
            children: [
              PageIntro(
                eyebrow: room.type.toUpperCase(),
                title: room.name,
                subtitle: '${room.building}${room.floor == null ? '' : ' · Level ${room.floor}'}',
              ),
              RoomPhotoGallery(room: room),
              if (widget.initialStart != null && widget.initialEnd != null)
                DetailSection(
                  title: 'Your selected visit',
                  icon: AppIcons.eventAvailable,
                  color: AppColors.primaryContainer,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(bookingSchedule(widget.initialStart!, widget.initialEnd!), style: AppTextStyles.roomTitle),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        '${widget.initialAttendees} ${widget.initialAttendees == 1 ? 'person' : 'people'}',
                        style: AppTextStyles.decision,
                      ),
                    ],
                  ),
                ),
              DetailSection(
                title: 'Room essentials',
                icon: AppIcons.rooms,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Up to ${room.capacity} people', style: AppTextStyles.decision),
                    if (room.description != null && room.description!.trim().isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      Text(room.description!, style: AppTextStyles.body),
                    ],
                    if (room.facilities.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(room.facilities.join(' · '), style: AppTextStyles.caption),
                    ],
                  ],
                ),
              ),
              RoomTodayCard(
                busy: _busy,
                date: widget.initialStart,
                selectedStart: widget.initialStart,
                selectedEnd: widget.initialEnd,
                onRetry: () => setState(_load),
              ),
              const SizedBox(height: AppSpacing.lg),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ReportRoomProblemScreen(initialRoomId: room.id)),
                  ),
                  icon: const Icon(AppIcons.warning, size: 18),
                  label: const Text('Report a problem in this room'),
                ),
              ),
              if (point != null)
                DetailSection(
                  title: 'Find your way',
                  icon: AppIcons.location,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: AppSpacing.sm,
                        children: [
                          TextButton.icon(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CampusMapScreen(
                                  highlightRoom: room,
                                  criteria: widget.initialStart != null && widget.initialEnd != null
                                      ? RoomSearchCriteria(
                                          start: widget.initialStart!,
                                          end: widget.initialEnd!,
                                          attendees: widget.initialAttendees,
                                        )
                                      : null,
                                ),
                              ),
                            ),
                            icon: const Icon(AppIcons.map),
                            label: const Text('View on map'),
                          ),
                          TextButton.icon(
                            icon: const Icon(AppIcons.directions),
                            label: const Text('Directions'),
                            onPressed: () async {
                              final opened = await openDirections(point);
                              if (!opened && context.mounted) {
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(const SnackBar(content: Text('No maps app could open directions.')));
                              }
                            },
                          ),
                        ],
                      ),
                      BlocBuilder<LocationBloc, LocationState>(
                        builder: (context, state) => state.status == LocationStatus.ready && state.position != null
                            ? Text(
                                '${walkMinutes(haversineMeters(state.position!, point))} min walk from you',
                                style: AppTextStyles.caption,
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}
