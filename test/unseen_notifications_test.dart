import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:uts_room_booking/data/models/app_notification.dart';
import 'package:uts_room_booking/features/notifications/services/unseen_notifications.dart';

AppNotification _item(String id, {bool isRead = false}) => AppNotification(
  id: id,
  userId: 'user-a',
  title: 'Booking approved',
  body: 'Room 1 has been approved.',
  type: 'booking_status',
  createdAt: DateTime(2026, 12, 30),
  isRead: isRead,
);

void main() {
  late StreamController<List<AppNotification>> lists;
  late List<String> alerted;
  late List<Object> errors;
  late StreamSubscription<AppNotification> subscription;
  setUp(() {
    lists = StreamController(sync: true);
    alerted = [];
    errors = [];
    subscription = unseenNotifications(lists.stream).listen((n) => alerted.add(n.id), onError: errors.add);
  });
  tearDown(() async {
    await subscription.cancel();
    await lists.close();
  });

  test('the first list is a baseline and is not alerted', () {
    lists.add([_item('b'), _item('a')]);
    lists.add([_item('b'), _item('a')]);
    expect(alerted, isEmpty);
  });
  test('updates missed between two lists are alerted once, oldest first', () {
    lists.add([_item('a')]);
    lists.add([_item('c'), _item('b'), _item('a')]);
    lists.add([_item('c'), _item('b'), _item('a')]);
    expect(alerted, ['b', 'c']);
  });
  test('an older saved list arriving late does not repeat an alert', () {
    lists.add([]);
    lists.add([_item('a')]);
    lists.add([]);
    lists.add([_item('a')]);
    expect(alerted, ['a']);
  });
  test('items already read are not alerted', () {
    lists.add([]);
    lists.add([_item('a', isRead: true)]);
    expect(alerted, isEmpty);
  });
  test('a failed refresh does not stop later alerts', () {
    lists.add([]);
    lists.addError(Exception('network'));
    lists.add([_item('a')]);
    expect(errors, hasLength(1));
    expect(alerted, ['a']);
  });
}
