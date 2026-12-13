import 'package:flutter/material.dart';

import 'voyo_widgets.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/room_model.dart';
import '../../features/location/location_bloc.dart';
import '../../features/location/room_distance.dart';
import '../../features/rooms/bloc/rooms_bloc.dart';
import '../../features/rooms/bloc/nearest_rooms_bloc.dart';
import '../theme/app_theme.dart';
import 'room_card.dart';
import 'empty_state.dart';
import 'error_state.dart';
import 'skeleton_box.dart';
import '../../features/connectivity/connectivity_cubit.dart';

class RoomsResults extends StatelessWidget {
  const RoomsResults({
    super.key,
    required this.nearestMode,
    required this.onClear,
    required this.onOpen,
    required this.onRetryNearest,
    required this.onChangeTime,
    this.onBook,
    this.requestedFacilities = const {},
  });
  final bool nearestMode;
  final VoidCallback onClear, onRetryNearest, onChangeTime;
  final ValueChanged<RoomModel> onOpen;
  final ValueChanged<RoomModel>? onBook;
  final Set<String> requestedFacilities;
  @override
  Widget build(BuildContext context) => BlocBuilder<LocationBloc, LocationState>(
    builder: (context, location) {
      return BlocBuilder<RoomsBloc, RoomsState>(
        builder: (context, state) {
          if (state.status == RoomsStatus.initial || state.status == RoomsStatus.loading) {
            return SliverPadding(
              padding: AppSpacing.screen,
              sliver: SliverList.list(
                children: [
                  for (var i = 0; i < 3; i++)
                    const Padding(
                      padding: EdgeInsets.only(bottom: AppSpacing.md),
                      child: SkeletonBox(height: AppSpacing.roomSkeletonHeight),
                    ),
                ],
              ),
            );
          }
          if (state.status == RoomsStatus.error) {
            return SliverFillRemaining(
              hasScrollBody: false,
              child: ErrorState(
                message: state.message ?? 'Unable to load rooms.',
                onRetry: () => context.read<RoomsBloc>().add(const RoomsRetryRequested()),
              ),
            );
          }
          return BlocBuilder<NearestRoomsBloc, NearestState>(
            builder: (context, nearest) {
              if (nearestMode && (nearest.status == NearestStatus.initial || nearest.status == NearestStatus.loading)) {
                return const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (nearestMode && nearest.status == NearestStatus.error) {
                return SliverFillRemaining(
                  hasScrollBody: false,
                  child: ErrorState(
                    message: nearest.message ?? 'Unable to load availability.',
                    onRetry: onRetryNearest,
                  ),
                );
              }
              final rooms = nearestMode ? nearest.rooms : state.rooms;
              if (rooms.isEmpty) {
                return SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    message: nearestMode ? 'No rooms available for this visit' : 'No rooms match your filters',
                    description: 'Change the time or remove room filters. Your time and people will be kept.',
                    action: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (nearestMode)
                          VoyoAction(onPressed: onChangeTime, child: const Text('Change time or people')),
                        TextButton(onPressed: onClear, child: const Text('Clear search and filters')),
                      ],
                    ),
                  ),
                );
              }
              return SliverPadding(
                padding: AppSpacing.screen,
                sliver: SliverList.builder(
                  itemCount: rooms.length,
                  itemBuilder: (context, index) {
                    final room = rooms[index];
                    final point = roomPosition(room);
                    return RoomCard(
                      room: room,
                      onTap: () => onOpen(room),
                      requestedFacilities: requestedFacilities,
                      onBook: nearestMode && onBook != null ? () => onBook!(room) : null,
                      bookingDisabled: context.watch<ConnectivityCubit?>()?.state == Reachability.offline,
                      distance: location.status == LocationStatus.ready && location.position != null && point != null
                          ? Text(
                              '${walkMinutes(haversineMeters(location.position!, point))} min walk',
                              style: AppTextStyles.decision,
                            )
                          : null,
                    );
                  },
                ),
              );
            },
          );
        },
      );
    },
  );
}
