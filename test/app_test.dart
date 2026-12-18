import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leso/app.dart';
import 'package:leso/data/models.dart';
import 'package:leso/data/storage.dart';
import 'package:leso/data/store.dart';
import 'package:material_ui/material_ui.dart';

// Monday 21 December 2026, 08:00.
DateTime _clock() => DateTime(2026, 12, 21, 8);

Future<HospitalStore> _pumpApp(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final store = await HospitalStore.load(MemoryStorage(), clock: _clock);
  await tester.pumpWidget(LesoApp(store: store));
  await tester.pumpAndSettle();
  return store;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

/// Use the app's real typefaces so the layouts are measured as people see them.
Future<void> _loadFonts() async {
  const families = {
    'Bricolage Grotesque': ['SemiBold', 'Bold', 'ExtraBold'],
    'Atkinson Hyperlegible': ['Regular', 'Italic', 'Bold'],
  };
  for (final MapEntry(key: family, value: styles) in families.entries) {
    final loader = FontLoader(family);
    for (final style in styles) {
      final file = File('assets/fonts/${family.replaceAll(' ', '')}-$style.ttf');
      loader.addFont(
          file.readAsBytes().then((bytes) => ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }
}

void main() {
  setUpAll(_loadFonts);

  for (final (name, size) in [
    ('phone', const Size(390, 844)),
    ('desktop', const Size(1280, 800)),
  ]) {
    group(name, () {
      testWidgets('a new patient signs up, adds details, books and cancels',
          (tester) async {
        final store = await _pumpApp(tester, size);

        // Empty form shows what is wrong instead of doing nothing.
        await _tap(tester, find.widgetWithText(FilledButton, 'Sign in'));
        expect(find.text('Enter your email address'), findsOneWidget);

        await _tap(tester, find.text('Create an account'));
        await tester.enterText(
            find.widgetWithText(TextFormField, 'Email address'), 'new@example.com');
        await tester.enterText(
            find.widgetWithText(TextFormField, 'Password'), 'password1');
        await _tap(tester, find.widgetWithText(FilledButton, 'Create account'));
        expect(find.text('Welcome to Leso'), findsOneWidget);
        expect(find.text('No appointment coming up'), findsOneWidget);

        // Booking without details sends the patient to add them.
        await _tap(tester, find.text('Book an appointment'));
        expect(find.text('Add your details first'), findsOneWidget);
        await _tap(tester, find.widgetWithText(FilledButton, 'Add my details'));
        expect(find.text('My details'), findsWidgets);

        await _tap(tester, find.widgetWithText(FilledButton, 'Save details'));
        expect(find.text('Enter your full name'), findsOneWidget);

        await tester.enterText(
            find.widgetWithText(TextFormField, 'Full name'), 'Nila Thomas');
        await tester.enterText(
            find.widgetWithText(TextFormField, 'Phone number'), '9000000002');
        await tester.enterText(find.widgetWithText(TextFormField, 'Age'), '29');
        await _tap(tester, find.text('Gender'));
        await _tap(tester, find.text('Female').last);
        await _tap(tester, find.widgetWithText(FilledButton, 'Save details'));
        expect(store.profile?.name, 'Nila Thomas');

        // Book: department, day, review.
        await _tap(tester, find.text('Home'));
        await _tap(tester, find.text('Book an appointment'));
        expect(find.text('Which department do you need?'), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'zzzz');
        await tester.pumpAndSettle();
        expect(find.textContaining('No department matches'), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'eyes');
        await tester.pumpAndSettle();
        await _tap(tester, find.text('Ophthalmology'));
        expect(find.text('Pick a day'), findsOneWidget);
        expect(
            tester
                .widget<FilledButton>(
                    find.widgetWithText(FilledButton, 'Pick a day to continue'))
                .onPressed,
            isNull);
        await _tap(tester, find.text('23')); // Wednesday 23 December
        await _tap(tester, find.widgetWithText(FilledButton, 'Continue'));
        expect(find.text('Check and book'), findsOneWidget);
        expect(find.textContaining('Nila Thomas'), findsOneWidget);
        await _tap(tester, find.widgetWithText(FilledButton, 'Book appointment'));
        expect(find.text('Appointment booked'), findsOneWidget);
        expect(store.upcomingBookings, hasLength(1));
        await _tap(tester, find.widgetWithText(FilledButton, 'Done'));

        // It shows on home; open it and cancel.
        expect(find.text('Your next appointment'), findsOneWidget);
        await _tap(tester, find.text('Ophthalmology'));
        expect(find.text('Cancel appointment'), findsOneWidget);
        await _tap(tester, find.text('Cancel appointment'));
        expect(find.text('Cancel this appointment?'), findsOneWidget);
        await _tap(tester, find.widgetWithText(FilledButton, 'Cancel appointment'));
        expect(store.upcomingBookings, isEmpty);
        expect(find.text('No appointment coming up'), findsOneWidget);

        await _tap(tester, find.text('Sign out'));
        expect(find.text('Sign in'), findsWidgets);
        expect(tester.takeException(), isNull);
      });

      testWidgets('the demo patient moves an appointment to another day',
          (tester) async {
        final store = await _pumpApp(tester, size);
        await _tap(tester, find.text('Demo patient'));
        expect(find.text('Hello, Meera'), findsOneWidget);
        final before = store.upcomingBookings.first;

        await _tap(tester, find.text('Internal Medicine'));
        await _tap(tester, find.text('Move to another day'));
        expect(find.text('Pick a new day'), findsOneWidget);
        await _tap(tester, find.text('30')); // Wednesday 30 December
        await _tap(tester, find.textContaining('Move to Wed 30 Dec'));
        expect(store.bookingById(before.id), isNull);
        expect(
            store.upcomingBookings.map((b) => b.dayKey), contains('2026-12-30'));
        expect(find.text('Appointment'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('staff run the queue, hold a patient and change a limit',
          (tester) async {
        final store = await _pumpApp(tester, size);
        await _tap(tester, find.text('Demo staff'));
        expect(find.text("Today's queue"), findsOneWidget);

        const dept = 'internal-medicine';
        final servingBefore = store.servingToday(dept)!;
        final waitingBefore = store.waitingToday(dept);
        await _tap(tester, find.text('Call next patient'));
        expect(store.servingToday(dept)!.id, waitingBefore.first.id);
        expect(store.bookingById(servingBefore.id)!.status, BookingStatus.seen);

        await _tap(tester, find.text('Not here, put on hold'));
        expect(store.bookingById(waitingBefore.first.id)!.status,
            BookingStatus.held);
        await _tap(tester, find.text('Return to queue'));
        expect(store.heldToday(dept).length, lessThan(2));

        await _tap(tester, find.text('30 min'));
        expect(store.delayFor(dept, store.today), 30);

        // Switch department.
        await _tap(tester, find.text('Change'));
        await tester.scrollUntilVisible(find.text('Urology'), 200,
            scrollable: find.byType(Scrollable).last);
        await _tap(tester, find.text('Urology'));
        expect(find.text('Urology'), findsWidgets);

        // Look at another day's bookings.
        await _tap(tester, find.text('Bookings'));
        expect(find.textContaining('booked'), findsWidgets);

        // Change a limit.
        await _tap(tester, find.text('Limits'));
        expect(find.text('Pick a day'), findsOneWidget);
        await _tap(tester, find.text('24'));
        await tester.enterText(
            find.widgetWithText(TextFormField, 'Patients per day'), '33');
        await _tap(tester, find.widgetWithText(FilledButton, 'Save limit'));
        expect(store.limitFor('urology', DateTime(2026, 12, 24)), 33);

        await _tap(tester, find.text('Sign out'));
        expect(find.text('Sign in'), findsWidgets);
        expect(tester.takeException(), isNull);
      });
    });
  }
}
