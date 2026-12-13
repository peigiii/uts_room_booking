import '../../../core/widgets/room_search_bar.dart';
import '../../../core/widgets/rooms_results.dart';
import '../../../core/widgets/rooms_filter_sheet.dart';
import '../../../core/widgets/booking_card.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/widgets/voyo_widgets.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/campus_time.dart';
import '../../../core/navigation/app_navigation.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/room_model.dart';
import '../../../data/repositories/room_repository.dart';
import '../../booking/screens/room_availability_screen.dart';
import '../../booking/screens/room_booking_screen.dart';
import '../bloc/rooms_bloc.dart';
import 'room_details_screen.dart';
import '../../location/campus_map_screen.dart';
import '../../assistant/screens/room_assistant_screen.dart';
import '../../location/location_bloc.dart';
import '../bloc/nearest_rooms_bloc.dart';
import '../models/room_search_criteria.dart';
import '../widgets/room_search_sheet.dart';
import '../../../data/models/booking.dart';
import '../../../data/repositories/booking_repository.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_sections.dart';

class BrowseRoomsScreen extends StatefulWidget {
  const BrowseRoomsScreen({
    super.key,
    this.availabilityMode = false,
    this.initialAvailable = false,
    this.initialCriteria,
    this.selectionOnly = false,
  });
  final RoomSearchCriteria? initialCriteria;
  final bool availabilityMode;
  final bool initialAvailable;
  final bool selectionOnly;
  @override
  State<BrowseRoomsScreen> createState() => _BrowseRoomsScreenState();
}

class _BrowseRoomsScreenState extends State<BrowseRoomsScreen> {
  late final RoomsBloc _bloc;
  late final NearestRoomsBloc _nearestBloc;
  bool nearestMode = false;
  bool _visitConfirmed = false;
  bool _needsVisitConfirmation = false;
  bool _sortByDistance = false;
  RoomSearchCriteria _criteria = RoomSearchCriteria.initial();
  BookingRules? _rules;
  String? _rulesError;
  String? _visitError;
  final _searchController = TextEditingController();
  Timer? _searchDebounce;

  String search = '';
  String? building, type;
  Set<String> facilities = {};
  int? minCapacity = 1;
  List<RoomModel> knownRooms = const [];
  bool mapMode = false;

  @override
  void initState() {
    super.initState();
    final saved = context.read<AppNavigationController?>()?.roomCriteria;
    final reusable = saved != null && saved.start.isAfter(DateTime.now()) ? saved : null;
    _criteria = widget.initialCriteria ?? reusable ?? _criteria;
    _visitConfirmed = widget.initialCriteria != null || reusable != null;
    _needsVisitConfirmation = widget.initialAvailable && !_visitConfirmed;
    minCapacity = _criteria.attendees;
    nearestMode = widget.initialAvailable && _visitConfirmed;
    _bloc = RoomsBloc(context.read<RoomRepository>())..add(RoomsRequested(RoomFilter(minCapacity: minCapacity)));
    _nearestBloc = NearestRoomsBloc(context.read<RoomRepository>());
    _loadRules();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _bloc.close();
    _nearestBloc.close();
    _searchController.dispose();
    super.dispose();
  }

  void _filter() {
    _searchDebounce?.cancel();
    _bloc.add(
      RoomsRequested(
        RoomFilter(
          search: search,
          building: building,
          type: type,
          minCapacity: minCapacity,
          facilities: facilities.toList(),
        ),
      ),
    );
  }

  void _searchChanged(String value) {
    setState(() => search = value);
    _searchDebounce?.cancel();
    if (value.isEmpty) {
      _filter();
      return;
    }
    _searchDebounce = Timer(const Duration(milliseconds: 250), _filter);
  }

  bool get _hasRoomFilters => type != null || building != null || facilities.isNotEmpty;
  void _clearRoomFilters() {
    setState(() {
      type = null;
      building = null;
      facilities.clear();
    });
    _filter();
  }

  void _loadNearest(List<RoomModel> rooms) {
    if (_rules == null) return;
    final error = _criteria.validate(_rules!);
    if (_visitError != error) setState(() => _visitError = error);
    if (error != null) return;
    final location = context.read<LocationBloc>().state;
    final origin = _sortByDistance && location.status == LocationStatus.ready ? location.position : null;
    _nearestBloc.add(NearestRequested(rooms, origin, _criteria.start, _criteria.end));
  }

  Future<void> _loadRules() async {
    setState(() => _rulesError = null);
    try {
      final rules = await context.read<BookingRepository>().getRules();
      if (!mounted) return;
      setState(() {
        _rules = rules;
        if (!_visitConfirmed && _criteria.end.difference(_criteria.start).inMinutes > rules.maxHours * 60) {
          _criteria = RoomSearchCriteria(
            start: _criteria.start,
            end: _criteria.start.add(Duration(minutes: (rules.maxHours * 60).floor())),
            attendees: _criteria.attendees,
          );
        }
      });
      if (nearestMode && {RoomsStatus.loaded, RoomsStatus.empty}.contains(_bloc.state.status)) {
        _loadNearest(_bloc.state.rooms);
      }
      if (_needsVisitConfirmation) {
        _needsVisitConfirmation = false;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _chooseSlot();
        });
      }
    } catch (_) {
      if (mounted) setState(() => _rulesError = 'Unable to load booking rules. You can still browse all rooms.');
    }
  }

  Future<void> _chooseSlot() async {
    if (_rules == null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final chosen = await showModalBottomSheet<RoomSearchCriteria>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => RoomSearchSheet(criteria: _criteria, rules: _rules!),
    );
    if (chosen == null || !mounted) return;
    setState(() {
      _criteria = chosen;
      _visitConfirmed = true;
      _visitError = null;
      minCapacity = chosen.attendees;
      nearestMode = true;
    });
    context.read<AppNavigationController?>()?.roomCriteria = chosen;
    _filter();
  }

  Future<void> _requestDistanceSort() async {
    if (!_visitConfirmed) {
      await _chooseSlot();
      if (!mounted || !_visitConfirmed) return;
    }
    final location = context.read<LocationBloc>();
    if (location.state.status != LocationStatus.ready) {
      final allowed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Sort rooms by distance?'),
          content: const Text(
            'Use your location to estimate walking distance. You can find and book rooms without it.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep current order')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Use my location')),
          ],
        ),
      );
      if (!mounted || allowed != true) return;
      location.add(const LocationRequested());
    }
    setState(() {
      _sortByDistance = true;
      nearestMode = true;
    });
    _loadNearest(_bloc.state.rooms);
  }

  Future<void> _openFilters([RoomFilterSection? section]) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final result = await showModalBottomSheet<({RoomFilter filter, bool available})>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => RoomsFilterSheet(
        rooms: knownRooms,
        filter: RoomFilter(
          search: search,
          type: type,
          building: building,
          facilities: facilities.toList(),
          minCapacity: minCapacity,
        ),
        available: nearestMode,
        availableIds: _nearestBloc.state.rooms.map((r) => r.id).toSet(),
        showCapacity: false,
        section: section,
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      type = result.filter.type;
      building = result.filter.building;
      facilities = result.filter.facilities.toSet();
      minCapacity = result.filter.minCapacity;
      _criteria = RoomSearchCriteria(start: _criteria.start, end: _criteria.end, attendees: minCapacity ?? 1);
      nearestMode = result.available && _visitConfirmed;
    });
    _filter();
    if (result.available && !_visitConfirmed) await _chooseSlot();
  }

  void _book(RoomModel room) {
    if (!nearestMode || !_visitConfirmed || _rules == null) return;
    final error = _criteria.validate(_rules!);
    if (error != null) {
      setState(() => _visitError = error);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RoomBookingScreen(
          room: room,
          selectedDate: DateUtils.dateOnly(campusTime(_criteria.start)),
          selectedSlot: '${bookingTime(_criteria.start)} - ${bookingTime(_criteria.end)}',
          initialStart: _criteria.start,
          initialEnd: _criteria.end,
          initialAttendees: _criteria.attendees,
        ),
      ),
    );
  }

  void _open(RoomModel room) {
    if (widget.selectionOnly) {
      Navigator.pop(context, room);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => widget.availabilityMode
            ? RoomAvailabilityScreen(
                room: room,
                initialStart: nearestMode ? _criteria.start : null,
                initialEnd: nearestMode ? _criteria.end : null,
                initialAttendees: _criteria.attendees,
              )
            : RoomDetailsScreen(
                room: room,
                initialStart: nearestMode ? _criteria.start : null,
                initialEnd: nearestMode ? _criteria.end : null,
                initialAttendees: _criteria.attendees,
              ),
      ),
    );
  }

  Widget _distanceControl() => BlocBuilder<LocationBloc, LocationState>(
    builder: (context, location) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton.icon(
          onPressed: _rules == null || location.status == LocationStatus.loading ? null : _requestDistanceSort,
          icon: const Icon(AppIcons.nearMe),
          label: Text(
            location.status == LocationStatus.loading
                ? 'Finding your location…'
                : _sortByDistance && location.status == LocationStatus.ready
                ? 'Nearest first'
                : 'Sort by distance',
          ),
        ),
        if (_sortByDistance && location.status == LocationStatus.fallback) ...[
          Text(location.reason ?? 'Location unavailable. You can still book rooms.', style: AppTextStyles.caption),
          if (location.permanentlyDenied)
            TextButton(
              onPressed: () => context.read<LocationBloc>().add(const LocationSettingsRequested()),
              child: const Text('Open location settings'),
            ),
        ],
      ],
    ),
  );

  Widget _visitSummary() => Card(
    color: AppColors.tonal,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.radius)),
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _visitConfirmed ? bookingDate(_criteria.start) : 'Start with your plans',
                  style: AppTextStyles.cardTitle,
                ),
                const SizedBox(height: AppSpacing.xs),
                if (_visitConfirmed) ...[
                  Text(
                    '${bookingTime(_criteria.start)}–${bookingTime(_criteria.end)} · ${_criteria.attendees} ${_criteria.attendees == 1 ? 'person' : 'people'}',
                    style: AppTextStyles.decision,
                  ),
                  if (!nearestMode) const Text('All rooms · availability not filtered', style: AppTextStyles.caption),
                ] else
                  const Text('Choose a date, time and group size to check availability.', style: AppTextStyles.caption),
              ],
            ),
          ),
          if (!widget.selectionOnly)
            TextButton(
              onPressed: _rules == null ? null : _chooseSlot,
              child: Text(_visitConfirmed ? 'Edit' : 'Set visit'),
            ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider.value(value: _bloc),
      BlocProvider.value(value: _nearestBloc),
    ],
    child: BlocListener<RoomsBloc, RoomsState>(
      listenWhen: (previous, current) =>
          nearestMode && {RoomsStatus.loaded, RoomsStatus.empty}.contains(current.status),
      listener: (context, state) => _loadNearest(state.rooms),
      child: BlocListener<LocationBloc, LocationState>(
        listenWhen: (previous, current) => nearestMode && _sortByDistance && current.position != null,
        listener: (context, state) => _loadNearest(_bloc.state.rooms),
        child: VoyoScaffold(
          appBar: AppBar(
            title: BrandPageTitle(widget.availabilityMode ? 'Pick a room' : 'Rooms', compact: true),
            toolbarHeight: (MediaQuery.textScalerOf(context).scale(28) * 1.15 * 2 + AppSpacing.sm).clamp(
              56,
              double.infinity,
            ),
            actions: [
              if (!widget.availabilityMode)
                TextButton.icon(
                  onPressed: () =>
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const RoomAssistantScreen())),
                  icon: const Icon(AppIcons.assistant),
                  label: const Text('Assistant'),
                ),
            ],
          ),
          body: SafeArea(
            child: CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: AppSpacing.screen,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _visitSummary(),
                        const SizedBox(height: AppSpacing.md),
                        RoomSearchBar(
                          controller: _searchController,
                          onChanged: _searchChanged,
                          onSubmitted: _filter,
                          showMap: !widget.availabilityMode,
                          mapSelected: mapMode,
                          onMap: () async {
                            setState(() => mapMode = true);
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CampusMapScreen(
                                  criteria: _visitConfirmed ? _criteria : null,
                                  filter: RoomFilter(
                                    search: search,
                                    building: building,
                                    type: type,
                                    minCapacity: minCapacity,
                                    facilities: facilities.toList(),
                                  ),
                                  availableOnly: nearestMode,
                                ),
                              ),
                            );
                            if (mounted) setState(() => mapMode = false);
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        if (!widget.availabilityMode)
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.xs,
                            children: [
                              for (final entry in [
                                (label: type ?? 'Type', section: RoomFilterSection.type, active: type != null),
                                (
                                  label: building ?? 'Building',
                                  section: RoomFilterSection.building,
                                  active: building != null,
                                ),
                                (
                                  label: facilities.isEmpty ? 'Facilities' : 'Facilities (${facilities.length})',
                                  section: RoomFilterSection.facilities,
                                  active: facilities.isNotEmpty,
                                ),
                              ])
                                ActionChip(
                                  label: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(child: Text(entry.label)),
                                      const SizedBox(width: AppSpacing.xs),
                                      const Icon(AppIcons.expandMore, size: 14),
                                    ],
                                  ),
                                  labelStyle: AppTextStyles.caption,
                                  labelPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                                  padding: EdgeInsets.zero,
                                  backgroundColor: entry.active ? AppColors.primaryContainer : AppColors.tonal,
                                  onPressed: () => _openFilters(entry.section),
                                ),
                              ActionChip(
                                label: const Text('All filters'),
                                avatar: const Icon(AppIcons.filters, size: 14),
                                labelStyle: AppTextStyles.caption,
                                labelPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                                padding: EdgeInsets.zero,
                                onPressed: () => _openFilters(),
                              ),
                            ],
                          ),
                        BlocBuilder<RoomsBloc, RoomsState>(
                          builder: (context, state) {
                            if (state.status == RoomsStatus.loaded && !_hasRoomFilters && search.isEmpty) {
                              knownRooms = state.rooms;
                            }
                            final available = context.watch<NearestRoomsBloc>().state;
                            final loading =
                                {RoomsStatus.initial, RoomsStatus.loading}.contains(state.status) ||
                                nearestMode &&
                                    {NearestStatus.initial, NearestStatus.loading}.contains(available.status);
                            final count = nearestMode ? available.rooms.length : state.rooms.length;
                            return Wrap(
                              spacing: AppSpacing.md,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  loading
                                      ? 'Checking rooms…'
                                      : nearestMode && available.status == NearestStatus.error
                                      ? 'Availability could not be checked'
                                      : '$count ${nearestMode ? 'available ' : ''}${count == 1 ? 'room' : 'rooms'}',
                                  style: AppTextStyles.bodyMuted,
                                ),
                                if (!widget.selectionOnly) _distanceControl(),
                                if (_hasRoomFilters)
                                  TextButton(onPressed: _clearRoomFilters, child: const Text('Clear room filters')),
                              ],
                            );
                          },
                        ),
                        if (nearestMode)
                          const Text(
                            'Based on the semester weekly timetable. Changes and holiday exceptions may apply.',
                            style: AppTextStyles.caption,
                          ),
                        if (_rules == null)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: _rulesError == null
                                ? const Text('Loading booking options…', style: AppTextStyles.caption)
                                : TextButton(onPressed: _loadRules, child: const Text('Retry booking options')),
                          ),
                      ],
                    ),
                  ),
                ),
                nearestMode && _rulesError != null
                    ? SliverFillRemaining(
                        hasScrollBody: false,
                        child: ErrorState(message: _rulesError!, onRetry: _loadRules),
                      )
                    : nearestMode && _visitError != null
                    ? SliverFillRemaining(
                        hasScrollBody: false,
                        child: EmptyState(
                          message: 'Update your visit',
                          description: _visitError!,
                          action: VoyoAction(onPressed: _chooseSlot, child: const Text('Edit time and people')),
                        ),
                      )
                    : RoomsResults(
                        nearestMode: nearestMode,
                        onChangeTime: _chooseSlot,
                        onOpen: _open,
                        onBook: widget.selectionOnly ? null : _book,
                        requestedFacilities: facilities,
                        onRetryNearest: () => _loadNearest(_bloc.state.rooms),
                        onClear: () {
                          _searchDebounce?.cancel();
                          setState(() {
                            type = null;
                            building = null;
                            facilities.clear();
                            minCapacity = _criteria.attendees;
                            search = '';
                            _searchController.clear();
                          });
                          _filter();
                        },
                      ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
