import 'package:flutter/material.dart';

import 'voyo_widgets.dart';

import '../../data/models/room_model.dart';
import '../../data/repositories/room_repository.dart';
import '../theme/app_theme.dart';
import 'room_card.dart';
import 'room_filter_choices.dart';

enum RoomFilterSection { type, building, facilities }

class RoomsFilterSheet extends StatefulWidget {
  const RoomsFilterSheet({
    super.key,
    required this.rooms,
    required this.filter,
    required this.available,
    required this.availableIds,
    this.showCapacity = true,
    this.section,
  });
  final List<RoomModel> rooms;
  final RoomFilter filter;
  final bool available;
  final Set<String> availableIds;
  final bool showCapacity;
  final RoomFilterSection? section;
  @override
  State<RoomsFilterSheet> createState() => _RoomsFilterSheetState();
}

class _RoomsFilterSheetState extends State<RoomsFilterSheet> {
  String? _type, _building;
  int? _capacity;
  late bool _available;
  late Set<String> _facilities;
  @override
  void initState() {
    super.initState();
    _type = widget.filter.type;
    _building = widget.filter.building;
    _capacity = widget.filter.minCapacity;
    _facilities = widget.filter.facilities.toSet();
    _available = widget.available;
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.rooms
        .where(
          (r) =>
              (_type == null || r.type == _type) &&
              (_building == null || r.building == _building) &&
              (_capacity == null || r.capacity >= _capacity!) &&
              _facilities.every(r.facilities.contains) &&
              (!_available || widget.availableIds.contains(r.id)) &&
              (widget.filter.search.isEmpty ||
                  r.name.toLowerCase().contains(widget.filter.search.toLowerCase()) ||
                  r.building.toLowerCase().contains(widget.filter.search.toLowerCase())),
        )
        .length;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .85),
      child: SafeArea(
        minimum: const EdgeInsets.all(AppSpacing.screenMargin),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(switch (widget.section) {
              RoomFilterSection.type => 'Room type',
              RoomFilterSection.building => 'Building',
              RoomFilterSection.facilities => 'Facilities',
              null => 'Filters',
            }, style: AppTextStyles.editorialHeading),
            if (!widget.showCapacity && widget.section == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Text('Your visit time and group size stay the same.', style: AppTextStyles.caption),
              ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  if (widget.section == null)
                    SwitchListTile(
                      title: const Text('Available at selected time'),
                      value: _available,
                      onChanged: (value) => setState(() => _available = value),
                    ),
                  if (widget.section == null || widget.section == RoomFilterSection.type)
                    RoomFilterChoices(
                      title: 'Type',
                      values: widget.rooms.map((r) => r.type),
                      selected: _type,
                      onChanged: (value) => setState(() => _type = value),
                    ),
                  if (widget.section == null || widget.section == RoomFilterSection.building)
                    RoomFilterChoices(
                      title: 'Building',
                      values: widget.rooms.map((r) => r.building),
                      selected: _building,
                      onChanged: (value) => setState(() => _building = value),
                    ),
                  if ((widget.section == null || widget.section == RoomFilterSection.facilities) &&
                      widget.rooms.any((room) => room.facilities.isNotEmpty)) ...[
                    const Text('Facilities', style: AppTextStyles.label),
                    Wrap(
                      spacing: AppSpacing.sm,
                      children: [
                        for (final facility in widget.rooms.expand((r) => r.facilities).toSet())
                          FilterChip(
                            label: Text(facility),
                            avatar: Icon(RoomCard.facilityIcon(facility)),
                            selected: _facilities.contains(facility),
                            onSelected: (selected) => setState(() {
                              if (selected) {
                                _facilities.add(facility);
                              } else {
                                _facilities.remove(facility);
                              }
                            }),
                          ),
                      ],
                    ),
                  ],
                  if (widget.showCapacity && widget.section == null) ...[
                    const SizedBox(height: AppSpacing.lg),
                    const Text('Capacity', style: AppTextStyles.label),
                    Wrap(
                      spacing: AppSpacing.sm,
                      children: [
                        for (final count in [2, 5, 10])
                          ChoiceChip(
                            label: Text('$count+ people'),
                            selected: _capacity == count,
                            onSelected: (_) => setState(() => _capacity = _capacity == count ? null : count),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                final clear = TextButton(
                  onPressed: () => setState(() {
                    if (widget.section == null || widget.section == RoomFilterSection.type) _type = null;
                    if (widget.section == null || widget.section == RoomFilterSection.building) _building = null;
                    if (widget.showCapacity && widget.section == null) _capacity = null;
                    if (widget.section == null || widget.section == RoomFilterSection.facilities) _facilities.clear();
                  }),
                  child: const Text('Clear filters'),
                );
                final apply = VoyoAction(
                  onPressed: () => Navigator.pop(context, (
                    filter: RoomFilter(
                      search: widget.filter.search,
                      type: _type,
                      building: _building,
                      minCapacity: _capacity,
                      facilities: _facilities.toList(),
                    ),
                    available: _available,
                  )),
                  child: Text(_available ? 'Check available rooms' : 'Show $count ${count == 1 ? 'room' : 'rooms'}'),
                );
                if (constraints.maxWidth < 420 && MediaQuery.textScalerOf(context).scale(1) > 1.2) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [apply, clear],
                  );
                }
                return Row(
                  children: [
                    clear,
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: apply),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
