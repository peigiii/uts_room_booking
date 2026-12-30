import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/booking/screens/booking_qr_screen.dart';
import '../../features/booking/screens/my_bookings_screen.dart';
import '../../features/rooms/screens/browse_rooms_screen.dart';
import '../../features/rooms/models/room_search_criteria.dart';

class AppDestination {
  const AppDestination({
    this.index = 0,
    this.availableOnly = false,
    this.past = false,
    this.roomsRevision = 0,
    this.bookingsRevision = 0,
  });
  final int index, roomsRevision, bookingsRevision;
  final bool availableOnly, past;
}

class AppNavigationController {
  RoomSearchCriteria? roomCriteria;
  final changes = ValueNotifier<AppDestination>(const AppDestination());
  AppDestination get value => changes.value;
  set value(AppDestination destination) => changes.value = destination;
  void dispose() => changes.dispose();
  void reset() {
    roomCriteria = null;
    value = AppDestination(roomsRevision: value.roomsRevision + 1, bookingsRevision: value.bookingsRevision + 1);
  }

  void select(int index) => value = AppDestination(
    index: index,
    availableOnly: value.availableOnly,
    past: value.past,
    roomsRevision: value.roomsRevision,
    bookingsRevision: value.bookingsRevision,
  );
  void rooms({bool availableOnly = true}) => value = AppDestination(
    index: 1,
    availableOnly: availableOnly,
    past: value.past,
    roomsRevision: value.roomsRevision + 1,
    bookingsRevision: value.bookingsRevision,
  );
  void bookings({bool past = false}) => value = AppDestination(
    index: 2,
    availableOnly: value.availableOnly,
    past: past,
    roomsRevision: value.roomsRevision,
    bookingsRevision: value.bookingsRevision + 1,
  );
}

void openRooms(BuildContext context, {bool availableOnly = true}) {
  final navigation = context.read<AppNavigationController?>();
  if (navigation == null) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => BrowseRoomsScreen(initialAvailable: availableOnly)));
    return;
  }
  navigation.rooms(availableOnly: availableOnly);
  Navigator.of(context).popUntil((route) => route.isFirst);
}

void openBookings(BuildContext context, {bool past = false}) {
  final navigation = context.read<AppNavigationController?>();
  if (navigation == null) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => MyBookingsScreen(initialPast: past)));
    return;
  }
  navigation.bookings(past: past);
  Navigator.of(context).popUntil((route) => route.isFirst);
}

void viewSubmittedBooking(BuildContext context, String id) {
  final navigator = Navigator.of(context);
  context.read<AppNavigationController?>()?.bookings();
  navigator.popUntil((route) => route.isFirst);
  navigator.push(MaterialPageRoute(builder: (_) => BookingQrScreen(bookingId: id)));
}
