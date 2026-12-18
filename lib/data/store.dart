import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import 'dates.dart';
import 'models.dart';
import 'sample_data.dart';
import 'storage.dart';

/// Patients a department sees per day unless staff set another limit.
const int kDefaultDailyLimit = 20;

/// Used for the "about 10:20 am" estimate on a token.
const int kMinutesPerPatient = 10;

/// Outpatient desks open at 9 am.
const int kOpeningHour = 9;

/// Bookings can be made for today and the 29 days after it.
const int kBookingWindowDays = 30;

const String kDemoPatientEmail = 'patient@leso.demo';
const String kDemoStaffEmail = 'staff@leso.demo';
const String kDemoPassword = 'demo1234';

const String _storageKey = 'leso.state.v1';

/// Thrown by [HospitalStore.load] when the saved data cannot be read.
class SavedDataUnreadable implements Exception {
  const SavedDataUnreadable(this.cause);
  final Object cause;
}

/// Everything Leso knows and every rule it enforces: accounts, profiles,
/// bookings, queue tokens, daily limits and delays.
///
/// The original app sent these jobs to a Firebase Cloud Function. They now
/// run here, on the device, and are saved through [KeyValueStorage].
class HospitalStore extends ChangeNotifier {
  HospitalStore._(this._storage, this._clock, this._seedSamples);

  final KeyValueStorage _storage;
  final DateTime Function() _clock;
  final bool _seedSamples;

  final Map<String, Account> _accounts = {};
  final Map<String, Profile> _profiles = {};
  final List<Booking> _bookings = [];
  final Map<String, int> _limits = {};
  final Map<String, int> _delays = {};
  final Map<String, int> _tokenCounters = {};
  final Set<String> _seededDays = {};
  String? _sessionEmail;
  int _nextId = 1;

  static Future<HospitalStore> load(
    KeyValueStorage storage, {
    DateTime Function()? clock,
    bool seedSamples = true,
  }) async {
    final store = HospitalStore._(storage, clock ?? DateTime.now, seedSamples);
    final raw = await storage.read(_storageKey);
    if (raw != null) {
      try {
        store._readJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (e) {
        throw SavedDataUnreadable(e);
      }
    }
    if (store._refreshSamples()) await store._save();
    return store;
  }

  /// Wipes everything saved on this device.
  static Future<void> erase(KeyValueStorage storage) =>
      storage.remove(_storageKey);

  // ───────────────────────────── time ─────────────────────────────

  DateTime get now => _clock();
  DateTime get today => dayOnly(now);
  DateTime get lastBookableDay => addDays(today, kBookingWindowDays - 1);

  // ─────────────────────────── accounts ───────────────────────────

  Account? get account => _sessionEmail == null ? null : _accounts[_sessionEmail];
  Profile? get profile => _sessionEmail == null ? null : _profiles[_sessionEmail];
  bool get hasProfile => profile != null;

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? emailProblem(String value) {
    final email = value.trim();
    if (email.isEmpty) return 'Enter your email address';
    if (!_emailPattern.hasMatch(email)) {
      return 'Enter an email address like name@example.com';
    }
    return null;
  }

  static String? passwordProblem(String value) {
    if (value.isEmpty) return 'Enter a password';
    if (value.length < 8) return 'Use at least 8 characters';
    return null;
  }

  bool accountExists(String email) => _accounts.containsKey(_clean(email));

  Future<void> signUp(String email, String password, Role role) async {
    final clean = _clean(email);
    final problem = emailProblem(clean) ?? passwordProblem(password);
    if (problem != null) throw AppError(problem);
    if (_accounts.containsKey(clean)) {
      throw const AppError(
          'An account with this email already exists. Sign in instead.');
    }
    final salt = _newSalt();
    _accounts[clean] = Account(
      email: clean,
      role: role,
      salt: salt,
      passwordHash: _hash(salt, password),
    );
    _sessionEmail = clean;
    await _commit();
  }

  Future<void> signIn(String email, String password, Role role) async {
    final clean = _clean(email);
    final found = _accounts[clean];
    if (found == null) {
      throw const AppError(
          'No account uses this email on this device. Create one to continue.');
    }
    if (_hash(found.salt, password) != found.passwordHash) {
      throw const AppError(
          'That password does not match. Try again or reset it.');
    }
    if (found.role != role) {
      throw AppError(found.role == Role.patient
          ? 'This is a patient account. Choose Patient above to sign in.'
          : 'This is a hospital staff account. Choose Hospital staff above to sign in.');
    }
    _sessionEmail = clean;
    await _commit();
  }

  Future<void> signOut() async {
    _sessionEmail = null;
    await _commit();
  }

  /// Sets a new password. Accounts live only on this device, so there is no
  /// email step to confirm who is asking.
  Future<void> resetPassword(String email, String newPassword) async {
    final clean = _clean(email);
    final found = _accounts[clean];
    if (found == null) {
      throw const AppError('No account uses this email on this device.');
    }
    final problem = passwordProblem(newPassword);
    if (problem != null) throw AppError(problem);
    final salt = _newSalt();
    _accounts[clean] =
        found.copyWith(salt: salt, passwordHash: _hash(salt, newPassword));
    await _commit();
  }

  Future<void> saveProfile(Profile profile) async {
    final me = _requireRole(Role.patient);
    if (profile.name.trim().length < 2) {
      throw const AppError('Enter your full name');
    }
    if (!RegExp(r'^\+?[0-9]{10,13}$')
        .hasMatch(profile.phone.replaceAll(RegExp(r'[\s-]'), ''))) {
      throw const AppError('Enter a phone number with 10 digits');
    }
    if (profile.age < 0 || profile.age > 120) {
      throw const AppError('Enter an age between 0 and 120');
    }
    _profiles[me.email] = Profile(
      name: profile.name.trim(),
      phone: profile.phone.trim(),
      age: profile.age,
      gender: profile.gender,
    );
    await _commit();
  }

  // ─────────────────────────── bookings ───────────────────────────

  int limitFor(String departmentId, DateTime day) =>
      _limits[_slot(departmentId, dayKeyOf(day))] ?? kDefaultDailyLimit;

  int delayFor(String departmentId, DateTime day) =>
      _delays[_slot(departmentId, dayKeyOf(day))] ?? 0;

  int bookedCount(String departmentId, DateTime day) {
    final key = dayKeyOf(day);
    return _bookings
        .where((b) =>
            b.departmentId == departmentId && b.dayKey == key && b.isActive)
        .length;
  }

  /// Whether the signed-in patient can book [departmentId] on [day].
  DayAvailability availability(String departmentId, DateTime day) {
    final d = dayOnly(day);
    final limit = limitFor(departmentId, d);
    final booked = bookedCount(departmentId, d);
    DayState state;
    if (d.isBefore(today) || d.isAfter(lastBookableDay)) {
      state = DayState.outOfRange;
    } else if (d.weekday == DateTime.sunday) {
      state = DayState.closed;
    } else if (_myBookingOn(departmentId, dayKeyOf(d)) != null) {
      state = DayState.alreadyBooked;
    } else if (booked >= limit) {
      state = DayState.full;
    } else {
      state = DayState.open;
    }
    return DayAvailability(state: state, limit: limit, booked: booked);
  }

  /// Books the signed-in patient and returns their token.
  Future<Booking> book(String departmentId, DateTime day) async {
    final me = _requireRole(Role.patient);
    final details = _profiles[me.email];
    if (details == null) {
      throw const AppError('Add your details before you book.');
    }
    final d = dayOnly(day);
    _throwIfUnavailable(availability(departmentId, d), d);
    final booking = _addBooking(
      email: me.email,
      departmentId: departmentId,
      dayKey: dayKeyOf(d),
      details: details,
    );
    await _commit();
    return booking;
  }

  Future<void> cancel(String bookingId) async {
    final booking = _myChangeableBooking(bookingId);
    _replace(booking.copyWith(status: BookingStatus.cancelled));
    await _commit();
  }

  /// Moves a booking to another day in the same department. The patient
  /// gets a new token for the new day.
  Future<Booking> reschedule(String bookingId, DateTime newDay) async {
    final old = _myChangeableBooking(bookingId);
    final d = dayOnly(newDay);
    if (dayKeyOf(d) == old.dayKey) {
      throw const AppError('Pick a different day to move this appointment.');
    }
    _throwIfUnavailable(availability(old.departmentId, d), d);
    final details = _profiles[old.email]!;
    _bookings.removeWhere((b) => b.id == old.id);
    final moved = _addBooking(
      email: old.email,
      departmentId: old.departmentId,
      dayKey: dayKeyOf(d),
      details: details,
    );
    await _commit();
    return moved;
  }

  Booking? bookingById(String id) {
    for (final b in _bookings) {
      if (b.id == id) return b;
    }
    return null;
  }

  /// True while the patient can still cancel or move the booking.
  bool canChange(Booking b) =>
      (b.status == BookingStatus.queued || b.status == BookingStatus.held) &&
      !parseDayKey(b.dayKey).isBefore(today);

  /// Upcoming bookings for the signed-in patient, soonest first.
  List<Booking> get upcomingBookings {
    final email = _sessionEmail;
    final list = _bookings
        .where((b) =>
            b.email == email &&
            !parseDayKey(b.dayKey).isBefore(today) &&
            (b.status == BookingStatus.queued ||
                b.status == BookingStatus.serving ||
                b.status == BookingStatus.held))
        .toList();
    list.sort((a, b) => a.dayKey.compareTo(b.dayKey));
    return list;
  }

  /// Finished, missed and cancelled bookings, newest first.
  List<Booking> get pastBookings {
    final email = _sessionEmail;
    final upcomingIds = upcomingBookings.map((b) => b.id).toSet();
    final list = _bookings
        .where((b) => b.email == email && !upcomingIds.contains(b.id))
        .toList();
    list.sort((a, b) => b.dayKey.compareTo(a.dayKey));
    return list;
  }

  /// True when the day has gone and the patient was never seen.
  bool wasMissed(Booking b) =>
      parseDayKey(b.dayKey).isBefore(today) &&
      (b.status == BookingStatus.queued || b.status == BookingStatus.held);

  QueueInfo queueInfo(Booking booking) {
    final day = parseDayKey(booking.dayKey);
    final isToday = day == today;
    final order = _callOrder(booking.departmentId, booking.dayKey);
    final index = order.indexWhere((b) => b.id == booking.id);
    final ahead = index < 0 ? 0 : index;
    final serving = _serving(booking.departmentId, booking.dayKey);
    final delay = delayFor(booking.departmentId, day);
    final opening = DateTime(day.year, day.month, day.day, kOpeningHour);

    DateTime estimate;
    if (isToday) {
      final start = now.isAfter(opening) ? now : opening;
      final waits = ahead + (serving == null ? 0 : 1);
      estimate = start.add(Duration(minutes: waits * kMinutesPerPatient + delay));
    } else {
      estimate = opening.add(Duration(minutes: ahead * kMinutesPerPatient + delay));
    }
    return QueueInfo(
      isToday: isToday,
      nowServing: isToday ? serving?.token : null,
      ahead: ahead,
      estimatedTime: estimate,
      delayMinutes: delay,
    );
  }

  // ───────────────────────── hospital desk ─────────────────────────

  /// Every booking for a department and day, in token order.
  List<Booking> dayBookings(String departmentId, DateTime day) {
    final key = dayKeyOf(day);
    final list = _bookings
        .where((b) => b.departmentId == departmentId && b.dayKey == key)
        .toList();
    list.sort((a, b) => a.token.compareTo(b.token));
    return list;
  }

  /// Patients still to be called today, in the order they will be called.
  List<Booking> waitingToday(String departmentId) =>
      _callOrder(departmentId, dayKeyOf(today));

  List<Booking> heldToday(String departmentId) =>
      dayBookings(departmentId, today)
          .where((b) => b.status == BookingStatus.held)
          .toList();

  Booking? servingToday(String departmentId) =>
      _serving(departmentId, dayKeyOf(today));

  int seenToday(String departmentId) => dayBookings(departmentId, today)
      .where((b) => b.status == BookingStatus.seen)
      .length;

  /// Finishes the current visit and calls the next patient in.
  /// Returns the patient who was called, or null when nobody is waiting.
  Future<Booking?> callNext(String departmentId) async {
    _requireRole(Role.staff);
    final current = servingToday(departmentId);
    if (current != null) {
      _replace(current.copyWith(status: BookingStatus.seen));
    }
    final next = _startNext(departmentId);
    if (current == null && next == null) {
      throw const AppError('Nobody is waiting in this queue.');
    }
    await _commit();
    return next;
  }

  /// Parks the patient who was called but is not there, then calls the next.
  Future<Booking?> holdCurrent(String departmentId) async {
    _requireRole(Role.staff);
    final current = servingToday(departmentId);
    if (current == null) {
      throw const AppError('Call a patient first.');
    }
    _replace(current.copyWith(status: BookingStatus.held));
    final next = _startNext(departmentId);
    await _commit();
    return next;
  }

  /// Puts a held patient back at the front of the queue.
  Future<void> returnToQueue(String bookingId) async {
    _requireRole(Role.staff);
    final booking = bookingById(bookingId);
    if (booking == null || booking.status != BookingStatus.held) {
      throw const AppError('This patient is no longer on the hold list.');
    }
    _replace(booking.copyWith(status: BookingStatus.queued, returnedAt: now));
    await _commit();
  }

  Future<void> setLimit(String departmentId, DateTime day, int limit) async {
    _requireRole(Role.staff);
    if (limit < 0 || limit > 300) {
      throw const AppError('Enter a limit between 0 and 300.');
    }
    _limits[_slot(departmentId, dayKeyOf(day))] = limit;
    await _commit();
  }

  /// Tells today's patients the desk is running late.
  Future<void> setDelay(String departmentId, int minutes) async {
    _requireRole(Role.staff);
    if (minutes < 0 || minutes > 240) {
      throw const AppError('Enter a delay between 0 and 240 minutes.');
    }
    _delays[_slot(departmentId, dayKeyOf(today))] = minutes;
    await _commit();
  }

  // ─────────────────────────── internals ───────────────────────────

  String _clean(String email) => email.trim().toLowerCase();
  String _slot(String departmentId, String dayKey) => '$departmentId|$dayKey';

  String _newSalt() {
    final random = Random.secure();
    return List.generate(16, (_) => random.nextInt(256))
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
  }

  String _hash(String salt, String password) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();

  Account _requireRole(Role role) {
    final me = account;
    if (me == null) throw const AppError('Sign in to continue.');
    if (me.role != role) {
      throw AppError(role == Role.staff
          ? 'Only hospital staff can do this.'
          : 'Only patients can do this.');
    }
    return me;
  }

  Booking? _myBookingOn(String departmentId, String dayKey) {
    final email = _sessionEmail;
    if (email == null) return null;
    for (final b in _bookings) {
      if (b.email == email &&
          b.departmentId == departmentId &&
          b.dayKey == dayKey &&
          b.isActive) {
        return b;
      }
    }
    return null;
  }

  Booking _myChangeableBooking(String bookingId) {
    final me = _requireRole(Role.patient);
    final booking = bookingById(bookingId);
    if (booking == null || booking.email != me.email) {
      throw const AppError('This appointment could not be found.');
    }
    if (!canChange(booking)) {
      throw const AppError('This appointment can no longer be changed.');
    }
    return booking;
  }

  void _throwIfUnavailable(DayAvailability availability, DateTime day) {
    switch (availability.state) {
      case DayState.open:
        return;
      case DayState.full:
        throw AppError(
            '${shortDay(day)} is fully booked. Pick another day.');
      case DayState.closed:
        throw const AppError('Outpatient desks are closed on Sundays.');
      case DayState.alreadyBooked:
        throw AppError(
            'You already have an appointment in this department on ${shortDay(day)}.');
      case DayState.outOfRange:
        throw const AppError('Pick a day within the next 30 days.');
    }
  }

  Booking _addBooking({
    required String email,
    required String departmentId,
    required String dayKey,
    required Profile details,
    BookingStatus status = BookingStatus.queued,
    bool sample = false,
  }) {
    final slot = _slot(departmentId, dayKey);
    final token = (_tokenCounters[slot] ?? 0) + 1;
    _tokenCounters[slot] = token;
    final booking = Booking(
      id: 'b${_nextId++}',
      email: email,
      departmentId: departmentId,
      dayKey: dayKey,
      token: token,
      status: status,
      patientName: details.name,
      patientPhone: details.phone,
      patientAge: details.age,
      patientGender: details.gender,
      createdAt: now,
      sample: sample,
    );
    _bookings.add(booking);
    return booking;
  }

  void _replace(Booking updated) {
    final i = _bookings.indexWhere((b) => b.id == updated.id);
    if (i >= 0) _bookings[i] = updated;
  }

  Booking? _serving(String departmentId, String dayKey) {
    for (final b in _bookings) {
      if (b.departmentId == departmentId &&
          b.dayKey == dayKey &&
          b.status == BookingStatus.serving) {
        return b;
      }
    }
    return null;
  }

  /// Returned patients first (in the order they came back), then by token.
  List<Booking> _callOrder(String departmentId, String dayKey) {
    final waiting = _bookings
        .where((b) =>
            b.departmentId == departmentId &&
            b.dayKey == dayKey &&
            b.status == BookingStatus.queued)
        .toList();
    waiting.sort((a, b) {
      final ar = a.returnedAt, br = b.returnedAt;
      if (ar != null && br != null) return ar.compareTo(br);
      if (ar != null) return -1;
      if (br != null) return 1;
      return a.token.compareTo(b.token);
    });
    return waiting;
  }

  Booking? _startNext(String departmentId) {
    final order = waitingToday(departmentId);
    if (order.isEmpty) return null;
    final next = order.first.copyWith(status: BookingStatus.serving);
    _replace(next);
    return next;
  }

  Future<void> _commit() async {
    notifyListeners();
    await _save();
  }

  Future<void> _save() => _storage.write(_storageKey, jsonEncode(_toJson()));

  Map<String, dynamic> _toJson() => {
        'v': 1,
        'accounts': _accounts.values.map((a) => a.toJson()).toList(),
        'profiles': _profiles.map((k, v) => MapEntry(k, v.toJson())),
        'bookings': _bookings.map((b) => b.toJson()).toList(),
        'limits': _limits,
        'delays': _delays,
        'counters': _tokenCounters,
        'seeded': _seededDays.toList(),
        'session': _sessionEmail,
        'nextId': _nextId,
      };

  void _readJson(Map<String, dynamic> j) {
    for (final a in j['accounts'] as List) {
      final account = Account.fromJson(a as Map<String, dynamic>);
      _accounts[account.email] = account;
    }
    (j['profiles'] as Map<String, dynamic>).forEach((email, p) {
      _profiles[email] = Profile.fromJson(p as Map<String, dynamic>);
    });
    for (final b in j['bookings'] as List) {
      _bookings.add(Booking.fromJson(b as Map<String, dynamic>));
    }
    (j['limits'] as Map<String, dynamic>)
        .forEach((k, v) => _limits[k] = (v as num).toInt());
    (j['delays'] as Map<String, dynamic>)
        .forEach((k, v) => _delays[k] = (v as num).toInt());
    (j['counters'] as Map<String, dynamic>)
        .forEach((k, v) => _tokenCounters[k] = (v as num).toInt());
    _seededDays.addAll((j['seeded'] as List).cast<String>());
    final session = j['session'] as String?;
    _sessionEmail = _accounts.containsKey(session) ? session : null;
    _nextId = (j['nextId'] as num).toInt();
  }

  // ─────────────────────────── sample data ───────────────────────────

  /// Keeps the demo alive: makes sure the two demo accounts exist and that
  /// every bookable day has sample patients in its queues. Returns true when
  /// anything was added.
  bool _refreshSamples() {
    if (!_seedSamples) return false;
    var changed = false;
    final firstRun = _accounts.isEmpty;

    if (firstRun) {
      for (final (email, role) in [
        (kDemoPatientEmail, Role.patient),
        (kDemoStaffEmail, Role.staff),
      ]) {
        final salt = _newSalt();
        _accounts[email] = Account(
          email: email,
          role: role,
          salt: salt,
          passwordHash: _hash(salt, kDemoPassword),
        );
      }
      _profiles[kDemoPatientEmail] = const Profile(
        name: 'Meera Nair',
        phone: '9876543210',
        age: 34,
        gender: 'Female',
      );
      changed = true;
    }

    // Old sample patients are of no use to anyone.
    final cutoff = dayKeyOf(addDays(today, -7));
    final before = _bookings.length;
    _bookings.removeWhere((b) => b.sample && b.dayKey.compareTo(cutoff) < 0);
    _seededDays.removeWhere((k) => k.compareTo(cutoff) < 0);
    changed = changed || _bookings.length != before;

    for (var offset = 0; offset < kBookingWindowDays; offset++) {
      final day = addDays(today, offset);
      final key = dayKeyOf(day);
      if (_seededDays.contains(key)) continue;
      _seededDays.add(key);
      changed = true;
      if (day.weekday == DateTime.sunday) continue;
      for (var i = 0; i < kDepartments.length; i++) {
        _seedQueue(kDepartments[i].id, key, started: offset == 0);
      }
    }

    if (firstRun) _seedDemoPatientBookings();
    return changed;
  }

  void _seedQueue(String departmentId, String dayKey, {required bool started}) {
    final random = Random(stableHash('$departmentId|$dayKey'));
    int count;
    if (started) {
      count = 6 + random.nextInt(6);
    } else if (random.nextInt(9) == 0) {
      count = kDefaultDailyLimit; // a fully booked day now and then
    } else {
      count = random.nextInt(9);
    }
    final seenCount = started ? 2 + random.nextInt(3) : 0;
    for (var n = 0; n < count; n++) {
      var status = BookingStatus.queued;
      if (started) {
        if (n == 1) {
          status = BookingStatus.held;
        } else if (n < seenCount) {
          status = BookingStatus.seen;
        } else if (n == seenCount) {
          status = BookingStatus.serving;
        }
      }
      _addBooking(
        email: '',
        departmentId: departmentId,
        dayKey: dayKey,
        details: samplePatient(random),
        status: status,
        sample: true,
      );
    }
  }

  void _seedDemoPatientBookings() {
    final details = _profiles[kDemoPatientEmail]!;
    DateTime openDayFrom(DateTime start) {
      var day = start;
      while (day.weekday == DateTime.sunday) {
        day = addDays(day, 1);
      }
      return day;
    }

    final first = openDayFrom(today);
    final second = openDayFrom(addDays(today, 5));
    for (final (departmentId, day) in [
      ('internal-medicine', first),
      ('dental', second),
    ]) {
      if (bookedCount(departmentId, day) >= limitFor(departmentId, day)) {
        continue;
      }
      _addBooking(
        email: kDemoPatientEmail,
        departmentId: departmentId,
        dayKey: dayKeyOf(day),
        details: details,
      );
    }
  }
}
