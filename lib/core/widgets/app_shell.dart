import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../navigation/app_navigation.dart';
import '../theme/app_theme.dart';
import 'voyo_widgets.dart';

import '../../features/booking/screens/my_bookings_screen.dart';
import '../../features/dashboard/screens/dashboard_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/rooms/screens/browse_rooms_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late final AppNavigationController _navigation;
  late final bool _ownsNavigation;
  final _visited = <int>{0};
  @override
  void initState() {
    super.initState();
    final shared = context.read<AppNavigationController?>();
    _ownsNavigation = shared == null;
    _navigation = shared ?? AppNavigationController();
  }

  @override
  void dispose() {
    if (_ownsNavigation) _navigation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<AppDestination>(
    valueListenable: _navigation.changes,
    builder: (context, destination, _) {
      _visited.add(destination.index);
      return VoyoScaffold(
        body: IndexedStack(
          index: destination.index,
          children: [
            const DashboardScreen(),
            if (_visited.contains(1))
              BrowseRoomsScreen(
                key: ValueKey('rooms-${destination.roomsRevision}'),
                initialAvailable: destination.availableOnly,
              )
            else
              const SizedBox.shrink(),
            if (_visited.contains(2))
              MyBookingsScreen(key: ValueKey('bookings-${destination.bookingsRevision}'), initialPast: destination.past)
            else
              const SizedBox.shrink(),
            if (_visited.contains(3)) const ProfileScreen() else const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 4, 12, 10),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(32),
              boxShadow: AppTheme.surfaceShadow,
            ),
            clipBehavior: Clip.antiAlias,
            child: NavigationBar(
              height: AppSpacing.navHeight + (MediaQuery.textScalerOf(context).scale(12) - 12).clamp(0, 16) * 2,
              selectedIndex: destination.index,
              onDestinationSelected: _navigation.select,
              destinations: const [
                NavigationDestination(
                  icon: Icon(AppIcons.home),
                  selectedIcon: Icon(AppIcons.homeSelected),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(AppIcons.rooms),
                  selectedIcon: Icon(AppIcons.roomsSelected),
                  label: 'Rooms',
                ),
                NavigationDestination(
                  icon: Icon(AppIcons.calendar),
                  selectedIcon: Icon(AppIcons.calendarSelected),
                  label: 'Bookings',
                ),
                NavigationDestination(
                  icon: Icon(AppIcons.profile),
                  selectedIcon: Icon(AppIcons.profileSelected),
                  label: 'Profile',
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
