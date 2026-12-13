import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:uts_room_booking/core/theme/app_theme.dart';
import 'package:uts_room_booking/data/models/booking.dart';
import 'package:uts_room_booking/data/repositories/booking_repository.dart';
import 'package:uts_room_booking/features/booking/screens/booking_qr_screen.dart';
import 'package:uts_room_booking/features/connectivity/connectivity_cubit.dart';

class MockBookings extends Mock implements BookingRepository {
  MockBookings() {
    when(() => watchMyBookings()).thenAnswer((_) => const Stream.empty());
  }
}

Booking reservation(String status) {
  final now = DateTime.now();
  final ended = status == 'expired';
  return Booking(
    id: 'reservation',
    userId: 'user',
    roomId: 'room',
    roomName: 'Collaborative learning room for group project discussions',
    building: 'University Academic Building',
    start: ended ? now.subtract(const Duration(hours: 2)) : now.add(const Duration(minutes: 20)),
    end: ended ? now.subtract(const Duration(hours: 1)) : now.add(const Duration(minutes: 80)),
    purpose: 'Final year project discussion and presentation preparation',
    attendees: 12,
    status: {'checked_in', 'expired'}.contains(status) ? 'approved' : status,
    checkedInAt: status == 'checked_in' ? now : null,
    adminNote: status == 'rejected' ? 'Choose a different room for your requested time.' : null,
    qrToken: 'personal-booking-code',
    createdAt: now.subtract(const Duration(days: 1)),
  );
}

void main() {
  for (final size in [const Size(375, 812), const Size(844, 390)]) {
    for (final status in ['pending', 'approved', 'checked_in', 'rejected', 'cancelled', 'expired']) {
      testWidgets('$status booking preserves correct actions at $size with enlarged text', (tester) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final repository = MockBookings();
        final booking = reservation(status);
        when(() => repository.getBooking('reservation')).thenAnswer((_) async => booking);
        await tester.pumpWidget(
          RepositoryProvider<BookingRepository>.value(
            value: repository,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(1.6), disableAnimations: true),
                child: child!,
              ),
              home: const BookingQrScreen(bookingId: 'reservation'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(booking.roomName), findsOneWidget);
        if (status == 'approved') {
          await tester.scrollUntilVisible(find.byType(QrImageView), 200);
          await tester.pumpAndSettle();
        }
        expect(find.byType(QrImageView), status == 'approved' ? findsOneWidget : findsNothing);
        if (status == 'approved' || status == 'checked_in') {
          final action = tester.widget<FilledButton>(
            find.widgetWithText(FilledButton, status == 'approved' ? 'Check in' : 'Check out'),
          );
          expect(action.onPressed, isNotNull);
        }
        if (status == 'expired') {
          expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Check in')).onPressed, isNull);
        }
        if (status == 'rejected') {
          await tester.scrollUntilVisible(find.text(booking.adminNote!), 200);
          await tester.pumpAndSettle();
          expect(find.text(booking.adminNote!), findsOneWidget);
        }
        await tester.drag(find.byType(ListView), const Offset(0, -1500));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('offline reservation still shows details and disables check-in', (tester) async {
    final repository = MockBookings();
    when(() => repository.getBooking('reservation')).thenAnswer((_) async => reservation('approved'));
    final connectivity = ConnectivityCubit(probe: () async => false, changes: const Stream.empty());
    await tester.runAsync(() async => connectivity.check());
    await tester.pumpWidget(
      RepositoryProvider<BookingRepository>.value(
        value: repository,
        child: BlocProvider.value(
          value: connectivity,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const BookingQrScreen(bookingId: 'reservation'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Check in')).onPressed, isNull);
    expect(find.text('Booking needs an internet connection'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async => connectivity.close());
  });
}
