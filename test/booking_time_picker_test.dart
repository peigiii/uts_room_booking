import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uts_room_booking/core/theme/app_theme.dart';
import 'package:uts_room_booking/core/widgets/booking_time_picker.dart';

class _TimeCaptureBinding extends AutomatedTestWidgetsFlutterBinding {
  @override
  bool get disableShadows => false;
}

void main() {
  _TimeCaptureBinding();
  setUpAll(() async {
    final font = FontLoader('PlusJakartaSans');
    for (final weight in [400, 500, 600]) {
      font.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$weight.ttf'));
    }
    await font.load();
    await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  final captureKey = GlobalKey();
  Future<void> open(WidgetTester tester, {double scale = 1, ValueChanged<TimeOfDay?>? result}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => RepaintBoundary(
          key: captureKey,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                final time = await showBookingTimePicker(
                  context: context,
                  initialTime: const TimeOfDay(hour: 10, minute: 30),
                  title: 'Start time',
                );
                result?.call(time);
              },
              child: const Text('Choose time'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Choose time'));
    await tester.pumpAndSettle();
  }

  Future<void> capture(WidgetTester tester, String name) async {
    const directory = String.fromEnvironment('SMARTROOM_CAPTURE_DIR');
    if (directory.isEmpty) return;
    await tester.runAsync(() async {
      final boundary = captureKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final rendered = await boundary.toImage(pixelRatio: 2);
      final bytes = await rendered.toByteData(format: ui.ImageByteFormat.png);
      final folder = Directory(directory)..createSync(recursive: true);
      File('${folder.path}/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      rendered.dispose();
    });
  }

  testWidgets('time wheels retain exact minute selection and commit only on confirmation', (tester) async {
    TimeOfDay? result;
    await open(tester, result: (value) => result = value);
    await tester.timedDrag(find.byType(CupertinoPicker).last, const Offset(0, -52), const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(result, isNull);
    await tester.tap(find.text('Use time'));
    await tester.pumpAndSettle();
    expect(result, const TimeOfDay(hour: 10, minute: 31));
  });

  testWidgets('manual time input rejects invalid hours and minutes without closing', (tester) async {
    TimeOfDay? result;
    await open(tester, result: (value) => result = value);
    await tester.tap(find.byTooltip('Enter time'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '24');
    await tester.enterText(fields.at(1), '60');
    await tester.tap(find.text('Use time'));
    await tester.pumpAndSettle();
    expect(find.text('Use 00–23'), findsOneWidget);
    expect(find.text('Use 00–59'), findsOneWidget);
    expect(result, isNull);
    await tester.enterText(fields.at(0), '14');
    await tester.enterText(fields.at(1), '37');
    await tester.tap(find.text('Use time'));
    await tester.pumpAndSettle();
    expect(result, const TimeOfDay(hour: 14, minute: 37));
  });

  testWidgets('cancelling time changes returns no replacement time', (tester) async {
    TimeOfDay? result = const TimeOfDay(hour: 10, minute: 30);
    await open(tester, result: (value) => result = value);
    await tester.timedDrag(find.byType(CupertinoPicker).first, const Offset(0, -52), const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(result, isNull);
  });

  for (final config in [
    (name: 'time-picker', size: const Size(390, 844), scale: 1.0),
    (name: 'time-picker-large-text', size: const Size(375, 812), scale: 1.6),
    (name: 'time-picker-landscape', size: const Size(844, 390), scale: 1.6),
  ]) {
    testWidgets('time controls and confirmation fit ${config.name}', (tester) async {
      tester.view.physicalSize = config.size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await open(tester, scale: config.scale);
      expect(tester.takeException(), isNull);
      await capture(tester, config.name);
      await tester.tap(find.byTooltip('Enter time'));
      await tester.pumpAndSettle();
      tester.view.viewInsets = FakeViewPadding(bottom: config.size.height > 500 ? 280 : 160);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Use time').hitTestable(), findsOneWidget);
      await tester.tap(find.text('Use time'));
      await tester.pumpAndSettle();
      expect(find.byType(BookingTimePickerSheet), findsNothing);
    });
  }
}
