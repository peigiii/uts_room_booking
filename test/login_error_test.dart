import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uts_room_booking/data/repositories/auth_repository.dart';
import 'package:uts_room_booking/features/authentication/bloc/auth_bloc.dart';
import 'package:uts_room_booking/features/authentication/screens/login_screen.dart';

import 'auth_bloc_test.dart' show MockAuthRepository;

void main() {
  for (final message in [
    'Incorrect email or password.',
    'Unable to authenticate. Check your connection and try again.',
  ]) {
    testWidgets('login shows the real reason: $message', (tester) async {
      final repository = MockAuthRepository();
      when(() => repository.authChanges).thenAnswer((_) => const Stream.empty());
      when(() => repository.login(any(), any())).thenThrow(AuthFailure(message));
      await tester.pumpWidget(
        BlocProvider(
          create: (_) => AuthBloc(repository),
          child: const MaterialApp(home: LoginScreen()),
        ),
      );
      await tester.enterText(find.byType(TextFormField).first, 'student@example.com');
      await tester.enterText(find.byType(TextFormField).last, 'password');
      await tester.ensureVisible(find.text('Log in'));
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();
      expect(find.text(message), findsOneWidget);
    });
  }
}
