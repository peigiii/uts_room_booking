import 'package:flutter/material.dart';

import '../../core/widgets/voyo_widgets.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/app_loading.dart';
import '../../core/widgets/room_image.dart';
import '../../core/widgets/room_photo_gallery.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../data/models/room_model.dart';
import '../../data/repositories/room_repository.dart';
import '../rooms/screens/room_details_screen.dart';
import 'location_bloc.dart';
import 'campus_centre.dart';
import 'room_distance.dart';
import 'directions.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/booking_card.dart';
import '../rooms/models/room_search_criteria.dart';

class CampusMapScreen extends StatefulWidget {
  const CampusMapScreen({
    super.key,
    this.highlightRoom,
    this.criteria,
    this.filter = const RoomFilter(),
    this.availableOnly = false,
  });
  final RoomModel? highlightRoom;
  final RoomSearchCriteria? criteria;
  final RoomFilter filter;
  final bool availableOnly;
  @override
  State<CampusMapScreen> createState() => _CampusMapScreenState();
}

class _CampusMapScreenState extends State<CampusMapScreen> {
  final _controller = MapController();
  late final Future<List<RoomModel>> _rooms = context.read<RoomRepository>().listRooms(widget.filter);
  late String _search = widget.filter.search.trim().toLowerCase();
  late final _searchController = TextEditingController(text: widget.filter.search);
  Set<String>? _available;
  RoomModel? _selected;
  bool _recenterWhenReady = false;
  bool _availabilityError = false;

  @override
  void initState() {
    super.initState();
    _selected = widget.highlightRoom;
    _loadAvailability();
  }

  void _loadAvailability() {
    setState(() {
      _availabilityError = false;
      _available = null;
    });
    final now = DateTime.now();
    Future.sync(
          () => context.read<RoomRepository>().getAvailableRoomIds(
            widget.criteria?.start ?? now,
            widget.criteria?.end ?? now.add(const Duration(minutes: 1)),
          ),
        )
        .then((ids) {
          if (mounted) setState(() => _available = ids);
        })
        .catchError((Object _) {
          if (mounted) setState(() => _availabilityError = true);
        });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _recenter(LocationState location) async {
    if (location.status == LocationStatus.ready && location.position != null) {
      _controller.move(LatLng(location.position!.latitude, location.position!.longitude), 16);
      return;
    }
    final allowed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Show your location?'),
        content: const Text(
          'Use your location to center the campus map and estimate walking distance. You can keep browsing without it.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep browsing')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Use my location')),
        ],
      ),
    );
    if (!mounted || allowed != true) return;
    _recenterWhenReady = true;
    context.read<LocationBloc>().add(const LocationRequested());
  }

  @override
  Widget build(BuildContext context) => VoyoScaffold(
    appBar: AppBar(title: const Text('Campus Map')),
    body: BlocConsumer<LocationBloc, LocationState>(
      listener: (context, location) {
        if (!_recenterWhenReady || location.status == LocationStatus.loading) return;
        _recenterWhenReady = false;
        if (location.status == LocationStatus.ready && location.position != null) {
          _controller.move(LatLng(location.position!.latitude, location.position!.longitude), 16);
        } else if (location.status == LocationStatus.fallback) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(location.reason ?? 'Location unavailable. You can still browse the map.'),
              action: location.permanentlyDenied
                  ? SnackBarAction(
                      label: 'Settings',
                      onPressed: () => context.read<LocationBloc>().add(const LocationSettingsRequested()),
                    )
                  : null,
            ),
          );
        }
      },
      builder: (context, location) {
        final origin = location.position ?? defaultCampusCentre;
        return FutureBuilder<List<RoomModel>>(
          future: _rooms,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              if (snapshot.hasError) {
                return const EmptyState(message: 'Unable to load rooms.');
              }
              return const AppLoading();
            }
            if (widget.availableOnly && _availabilityError) {
              return ErrorState(message: 'Unable to check availability for your visit.', onRetry: _loadAvailability);
            }
            if (widget.availableOnly && _available == null) return const AppLoading();
            final rooms = snapshot.data!
                .where((room) => !widget.availableOnly || _available!.contains(room.id))
                .toList();
            if (rooms.isEmpty) return const EmptyState(message: 'No rooms match your visit and filters.');
            final selected = _selected;
            final pinHeight = MediaQuery.textScalerOf(context).scale(16) * 1.5 + 32;
            final markers = <Marker>[
              for (final room in rooms.where(
                (r) => r.name.toLowerCase().contains(_search) || r.building.toLowerCase().contains(_search),
              ))
                if (roomPosition(room) case final point?)
                  Marker(
                    point: LatLng(point.latitude, point.longitude),
                    width: selected?.id == room.id ? AppSpacing.mapSelectedPinWidth : AppSpacing.mapPinWidth,
                    height: pinHeight + (selected?.id == room.id ? AppSpacing.xl : 0),
                    child: Column(
                      children: [
                        Expanded(
                          child: FilledButton.tonal(
                            style: FilledButton.styleFrom(
                              backgroundColor: _available == null
                                  ? AppColors.tonal
                                  : _available!.contains(room.id)
                                  ? AppColors.successSurface
                                  : AppColors.cancelledSurface,
                              foregroundColor: _available == null
                                  ? AppColors.muted
                                  : _available!.contains(room.id)
                                  ? AppColors.success
                                  : AppColors.cancelled,
                            ),
                            onPressed: () => setState(() => _selected = room),
                            child: Text(room.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                          ),
                        ),
                        if (selected?.id == room.id)
                          const Icon(AppIcons.dropDown, color: AppColors.primary, size: AppSpacing.xl),
                      ],
                    ),
                  ),
              if (location.status == LocationStatus.ready)
                Marker(
                  point: LatLng(origin.latitude, origin.longitude),
                  width: AppSpacing.slotHeight,
                  height: AppSpacing.slotHeight,
                  child: const Icon(AppIcons.dot, color: AppColors.primary, size: AppSpacing.locationDotSize),
                ),
            ];
            final selectedCard = selected == null
                ? null
                : Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              SizedBox(
                                width: AppSpacing.imageSize,
                                child: RoomImage(
                                  imageUrl: selected.imageUrl,
                                  assetPath: localRoomPhoto(selected)?.asset ?? campusCourtyardAsset,
                                  height: AppSpacing.imageSize,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(selected.name, style: AppTextStyles.roomTitle),
                                    Text(
                                      '${selected.building}${location.status == LocationStatus.ready && roomPosition(selected) != null ? ' · ${walkMinutes(haversineMeters(origin, roomPosition(selected)!))} min walk' : ''}',
                                      style: AppTextStyles.decision,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Directions',
                                onPressed: roomPosition(selected) == null
                                    ? null
                                    : () => openDirections(roomPosition(selected)!),
                                icon: const Icon(AppIcons.directions),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            _available == null
                                ? 'Availability unknown'
                                : _available!.contains(selected.id)
                                ? widget.criteria == null
                                      ? 'Available now'
                                      : 'Available for selected time'
                                : widget.criteria == null
                                ? 'Busy now'
                                : 'Busy for selected time',
                            style: AppTextStyles.decision,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          VoyoAction(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RoomDetailsScreen(
                                  room: selected,
                                  initialStart: widget.criteria?.start,
                                  initialEnd: widget.criteria?.end,
                                  initialAttendees: widget.criteria?.attendees ?? 1,
                                ),
                              ),
                            ),
                            child: const Text('View room'),
                          ),
                        ],
                      ),
                    ),
                  );
            return LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth > constraints.maxHeight * 1.2;
                final map = Stack(
                  children: [
                    FlutterMap(
                      mapController: _controller,
                      options: MapOptions(
                        initialCenter: LatLng(defaultCampusCentre.latitude, defaultCampusCentre.longitude),
                        initialZoom: 16,
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'my.edu.uts.roombooking',
                        ),
                        MarkerLayer(markers: markers),
                      ],
                    ),
                    Positioned(
                      right: AppSpacing.lg,
                      bottom: AppSpacing.xl + AppSpacing.lg,
                      child: FloatingActionButton(
                        elevation: 0,
                        highlightElevation: 0,
                        backgroundColor: AppColors.primaryContainer,
                        foregroundColor: AppColors.primary,
                        tooltip: location.status == LocationStatus.ready ? 'Recenter on me' : 'Use my location',
                        onPressed: location.status == LocationStatus.loading ? null : () => _recenter(location),
                        child: const Icon(AppIcons.myLocation),
                      ),
                    ),
                    const Positioned(
                      left: AppSpacing.sm,
                      bottom: 0,
                      child: Text('© OpenStreetMap contributors', style: AppTextStyles.mapAttribution),
                    ),
                  ],
                );
                final details = selectedCard == null
                    ? null
                    : ConstrainedBox(
                        constraints: BoxConstraints(maxHeight: constraints.maxHeight * (wide ? 1 : .4)),
                        child: SingleChildScrollView(padding: const EdgeInsets.all(AppSpacing.sm), child: selectedCard),
                      );
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SearchBar(
                            controller: _searchController,
                            hintText: 'Search room or building',
                            leading: const Icon(AppIcons.search),
                            onChanged: (value) => setState(() => _search = value.trim().toLowerCase()),
                          ),
                          if (widget.criteria case final criteria?) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              '${bookingDate(criteria.start)} · ${bookingTime(criteria.start)}–${bookingTime(criteria.end)} · ${criteria.attendees} people${widget.availableOnly ? ' · Available only' : ''}',
                              style: AppTextStyles.decision,
                            ),
                          ],
                          if (_availabilityError && !widget.availableOnly)
                            TextButton(onPressed: _loadAvailability, child: const Text('Availability unknown · Retry')),
                        ],
                      ),
                    ),
                    Expanded(
                      child: wide && details != null
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(child: map),
                                SizedBox(width: constraints.maxWidth * .4, child: details),
                              ],
                            )
                          : map,
                    ),
                    if (!wide && details != null) details,
                  ],
                );
              },
            );
          },
        );
      },
    ),
  );
}
