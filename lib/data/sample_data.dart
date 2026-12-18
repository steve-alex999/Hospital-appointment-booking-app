import 'dart:math';

import 'models.dart';

/// Made-up patients that fill the demo queues. None of them are real people.
/// The names alternate: women at even positions, men at odd ones, so the
/// gender shown beside a name matches it.
const List<String> _firstNames = [
  'Asha', 'Ravi', 'Kavya', 'Imran', 'Lakshmi', 'Arjun', 'Fatima', 'Suresh',
  'Divya', 'Joseph', 'Priya', 'Manoj', 'Anjali', 'Harpreet', 'Sunita', 'Vikram',
  'Neha', 'Rahul', 'Pooja', 'Thomas', 'Deepa', 'Karthik', 'Shabana', 'Gopal',
];

const List<String> _lastNames = [
  'Kumar', 'Sharma', 'Reddy', 'Khan', 'Iyer', 'Singh', 'Das', 'Patel',
  'Menon', 'Verma', 'Pillai', 'Joshi', 'Gill', 'Rao', 'Bose', 'Fernandes',
];

Profile samplePatient(Random random) {
  final pick = random.nextInt(_firstNames.length);
  final first = _firstNames[pick];
  final last = _lastNames[random.nextInt(_lastNames.length)];
  final digits =
      List.generate(7, (_) => random.nextInt(10)).join(); // not a real number
  return Profile(
    name: '$first $last',
    phone: '900$digits',
    age: 4 + random.nextInt(75),
    gender: pick.isEven ? 'Female' : 'Male',
  );
}

/// A hash that gives the same answer on every platform and every run, so the
/// sample queues look the same wherever the app is opened.
int stableHash(String text) {
  // Kept under 2^53 so it also behaves on the web, where ints are doubles.
  var hash = 7;
  for (final unit in text.codeUnits) {
    hash = (hash * 31 + unit) & 0x3fffffff;
  }
  return hash;
}
