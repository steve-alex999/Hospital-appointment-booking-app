import 'package:flutter_test/flutter_test.dart';
import 'package:leso/data/dates.dart';
import 'package:leso/data/models.dart';
import 'package:leso/data/storage.dart';
import 'package:leso/data/store.dart';
import 'package:leso/screens/patient/calendar_link.dart';

// Friday 18 December 2026, 08:00. Sunday is the 20th.
DateTime _now = DateTime(2026, 12, 18, 8);
final _friday = DateTime(2026, 12, 18);
final _saturday = DateTime(2026, 12, 19);
final _sunday = DateTime(2026, 12, 20);
final _monday = DateTime(2026, 12, 21);

const _profile =
    Profile(name: 'Test Patient', phone: '9000000001', age: 40, gender: 'Other');

Future<HospitalStore> _emptyStore([MemoryStorage? storage]) =>
    HospitalStore.load(storage ?? MemoryStorage(),
        clock: () => _now, seedSamples: false);

Future<HospitalStore> _storeWithPatient() async {
  final store = await _emptyStore();
  await store.signUp('pat@example.com', 'password1', Role.patient);
  await store.saveProfile(_profile);
  return store;
}

Matcher _appError(String containing) => throwsA(
    isA<AppError>().having((e) => e.message, 'message', contains(containing)));

void main() {
  setUp(() => _now = DateTime(2026, 12, 18, 8));

  group('accounts', () {
    test('sign up signs the person in, and sign out ends the session', () async {
      final store = await _emptyStore();
      await store.signUp(' Pat@Example.com ', 'password1', Role.patient);
      expect(store.account?.email, 'pat@example.com');
      await store.signOut();
      expect(store.account, isNull);
    });

    test('rejects bad emails, short passwords and duplicates', () async {
      final store = await _emptyStore();
      expect(store.signUp('nope', 'password1', Role.patient),
          _appError('email address'));
      expect(store.signUp('a@b.co', 'short', Role.patient),
          _appError('8 characters'));
      await store.signUp('a@b.co', 'password1', Role.patient);
      expect(store.signUp('a@b.co', 'password1', Role.patient),
          _appError('already exists'));
    });

    test('sign in checks the password and the role', () async {
      final store = await _emptyStore();
      await store.signUp('a@b.co', 'password1', Role.patient);
      await store.signOut();
      expect(store.signIn('x@b.co', 'password1', Role.patient),
          _appError('No account'));
      expect(store.signIn('a@b.co', 'wrong-one', Role.patient),
          _appError('does not match'));
      expect(store.signIn('a@b.co', 'password1', Role.staff),
          _appError('patient account'));
      await store.signIn('a@b.co', 'password1', Role.patient);
      expect(store.account?.role, Role.patient);
    });

    test('a reset password replaces the old one', () async {
      final store = await _emptyStore();
      await store.signUp('a@b.co', 'password1', Role.patient);
      await store.signOut();
      await store.resetPassword('a@b.co', 'brand-new-pass');
      expect(store.signIn('a@b.co', 'password1', Role.patient),
          _appError('does not match'));
      await store.signIn('a@b.co', 'brand-new-pass', Role.patient);
      expect(store.account, isNotNull);
    });

    test('passwords are never stored as typed', () async {
      final storage = MemoryStorage();
      final store = await _emptyStore(storage);
      await store.signUp('a@b.co', 'password1', Role.patient);
      expect(storage.values.values.join(), isNot(contains('password1')));
    });
  });

  group('booking', () {
    test('needs a profile first', () async {
      final store = await _emptyStore();
      await store.signUp('a@b.co', 'password1', Role.patient);
      expect(store.book('urology', _friday), _appError('Add your details'));
    });

    test('gives tokens in order and blocks a second booking that day',
        () async {
      final store = await _storeWithPatient();
      final first = await store.book('urology', _friday);
      expect(first.token, 1);
      expect(store.availability('urology', _friday).state,
          DayState.alreadyBooked);
      expect(store.book('urology', _friday), _appError('already have'));
      // Another department the same day is fine.
      final other = await store.book('dental', _friday);
      expect(other.token, 1);
    });

    test('Sundays, past days and days beyond the window cannot be booked',
        () async {
      final store = await _storeWithPatient();
      expect(store.availability('urology', _sunday).state, DayState.closed);
      expect(store.availability('urology', DateTime(2026, 12, 17)).state,
          DayState.outOfRange);
      expect(store.availability('urology', DateTime(2027, 1, 16)).state,
          DayState.open);
      expect(store.availability('urology', DateTime(2027, 1, 18)).state,
          DayState.outOfRange);
      expect(store.book('urology', _sunday), _appError('closed on Sundays'));
    });

    test('a full day refuses bookings until the limit is raised', () async {
      final store = await _storeWithPatient();
      await store.signOut();
      await store.signUp('desk@example.com', 'password1', Role.staff);
      await store.setLimit('urology', _saturday, 0);
      await store.signOut();
      await store.signIn('pat@example.com', 'password1', Role.patient);
      expect(store.availability('urology', _saturday).state, DayState.full);
      expect(store.book('urology', _saturday), _appError('fully booked'));
    });

    test('cancelling frees the day but never reuses the token', () async {
      final store = await _storeWithPatient();
      final first = await store.book('urology', _friday);
      await store.cancel(first.id);
      expect(store.upcomingBookings, isEmpty);
      expect(store.pastBookings.single.status, BookingStatus.cancelled);
      final second = await store.book('urology', _friday);
      expect(second.token, 2);
    });

    test('moving a booking gives a new token on the new day', () async {
      final store = await _storeWithPatient();
      final booking = await store.book('urology', _friday);
      expect(store.reschedule(booking.id, _friday), _appError('different day'));
      expect(store.reschedule(booking.id, _sunday), _appError('closed'));
      final moved = await store.reschedule(booking.id, _monday);
      expect(moved.dayKey, dayKeyOf(_monday));
      expect(store.bookingById(booking.id), isNull);
      expect(store.upcomingBookings.single.id, moved.id);
      expect(store.bookedCount('urology', _friday), 0);
    });

    test('a day that has passed turns an unseen booking into a missed one',
        () async {
      final store = await _storeWithPatient();
      final booking = await store.book('urology', _friday);
      _now = DateTime(2026, 12, 19, 8);
      expect(store.wasMissed(booking), isTrue);
      expect(store.upcomingBookings, isEmpty);
      expect(store.canChange(booking), isFalse);
      expect(store.cancel(booking.id), _appError('no longer be changed'));
    });

    test('everything survives a restart', () async {
      final storage = MemoryStorage();
      final store = await _emptyStore(storage);
      await store.signUp('pat@example.com', 'password1', Role.patient);
      await store.saveProfile(_profile);
      final booking = await store.book('urology', _friday);

      final reopened = await _emptyStore(storage);
      expect(reopened.account?.email, 'pat@example.com');
      expect(reopened.profile?.name, 'Test Patient');
      expect(reopened.upcomingBookings.single.id, booking.id);
    });

    test('unreadable saved data is reported, not swallowed', () async {
      final storage = MemoryStorage();
      await storage.write('leso.state.v1', '{not json');
      expect(_emptyStore(storage), throwsA(isA<SavedDataUnreadable>()));
    });
  });

  group('the desk', () {
    late HospitalStore store;
    late List<Booking> tokens;

    // Three patients book Urology for today, then staff sign in.
    setUp(() async {
      store = await _emptyStore();
      tokens = [];
      for (final name in ['one', 'two', 'three']) {
        await store.signUp('$name@example.com', 'password1', Role.patient);
        await store.saveProfile(Profile(
            name: 'Patient $name', phone: '9000000001', age: 30, gender: 'Other'));
        tokens.add(await store.book('urology', _friday));
        await store.signOut();
      }
      await store.signUp('desk@example.com', 'password1', Role.staff);
    });

    test('patients cannot run the desk', () async {
      await store.signOut();
      await store.signIn('one@example.com', 'password1', Role.patient);
      expect(store.callNext('urology'), _appError('Only hospital staff'));
      expect(store.setLimit('urology', _friday, 5),
          _appError('Only hospital staff'));
    });

    test('call next works through the queue in token order', () async {
      expect((await store.callNext('urology'))?.token, 1);
      expect(store.servingToday('urology')?.token, 1);
      expect((await store.callNext('urology'))?.token, 2);
      expect(store.seenToday('urology'), 1);
      expect((await store.callNext('urology'))?.token, 3);
      expect(await store.callNext('urology'), isNull);
      expect(store.seenToday('urology'), 3);
      expect(store.callNext('urology'), _appError('Nobody is waiting'));
    });

    test('a held patient who returns is called before everyone else',
        () async {
      await store.callNext('urology'); // token 1 in
      final next = await store.holdCurrent('urology'); // 1 on hold, 2 in
      expect(next?.token, 2);
      expect(store.heldToday('urology').single.token, 1);
      await store.returnToQueue(tokens[0].id);
      expect(store.waitingToday('urology').map((b) => b.token), [1, 3]);
      expect((await store.callNext('urology'))?.token, 1);
    });

    test('hold needs someone to be in', () async {
      expect(store.holdCurrent('urology'), _appError('Call a patient first'));
    });

    test('the patient sees the queue move and the delay', () async {
      await store.callNext('urology'); // token 1 in at 08:00
      await store.setDelay('urology', 30);
      final info = store.queueInfo(store.bookingById(tokens[2].id)!);
      expect(info.isToday, isTrue);
      expect(info.nowServing, 1);
      expect(info.ahead, 1); // token 2
      expect(info.delayMinutes, 30);
      // Opens 09:00, one in and one ahead at 10 minutes each, plus 30 late.
      expect(info.estimatedTime, DateTime(2026, 12, 18, 9, 50));
    });

    test('limits must be sensible', () async {
      expect(store.setLimit('urology', _friday, -1), _appError('between 0'));
      expect(store.setLimit('urology', _friday, 301), _appError('between 0'));
      await store.setLimit('urology', _friday, 35);
      expect(store.limitFor('urology', _friday), 35);
      expect(store.limitFor('urology', _saturday), kDefaultDailyLimit);
    });
  });

  group('sample data', () {
    test('first run creates the demo accounts and fills the queues', () async {
      final store = await HospitalStore.load(MemoryStorage(), clock: () => _now);
      expect(store.account, isNull);
      await store.signIn(kDemoPatientEmail, kDemoPassword, Role.patient);
      expect(store.hasProfile, isTrue);
      expect(store.upcomingBookings, hasLength(2));
      for (final d in kDepartments) {
        expect(store.servingToday(d.id), isNotNull, reason: d.id);
        expect(store.bookedCount(d.id, _sunday), 0);
        expect(store.bookedCount(d.id, _friday),
            lessThanOrEqualTo(store.limitFor(d.id, _friday)));
      }
    });

    test('opening the app on a later day tops the samples up once', () async {
      final storage = MemoryStorage();
      await HospitalStore.load(storage, clock: () => _now);
      _now = DateTime(2026, 12, 28, 8);
      final later = await HospitalStore.load(storage, clock: () => _now);
      final lastDay = later.lastBookableDay;
      final total = kDepartments
          .map((d) => later.bookedCount(d.id, lastDay))
          .reduce((a, b) => a + b);
      final again = await HospitalStore.load(storage, clock: () => _now);
      final totalAgain = kDepartments
          .map((d) => again.bookedCount(d.id, lastDay))
          .reduce((a, b) => a + b);
      expect(totalAgain, total);
    });
  });

  test('the calendar link carries the appointment and nothing personal', () {
    final booking = Booking(
      id: 'b1',
      email: 'pat@example.com',
      departmentId: 'urology',
      dayKey: '2026-12-21',
      token: 7,
      status: BookingStatus.queued,
      patientName: 'Test Patient',
      patientPhone: '9000000001',
      patientAge: 40,
      patientGender: 'Other',
      createdAt: _now,
    );
    final link = googleCalendarLink(booking, DateTime(2026, 12, 21, 10, 0));
    expect(link.host, 'calendar.google.com');
    expect(link.queryParameters['dates'], '20261221T100000/20261221T103000');
    expect(link.queryParameters['text'], contains('Urology'));
    expect(link.toString(), isNot(contains('Test')));
    expect(link.toString(), isNot(contains('9000000001')));
    expect(link.toString(), isNot(contains('pat%40example.com')));
  });
}
