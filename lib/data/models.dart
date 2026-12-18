/// Plain data classes for Leso. Nothing here talks to storage or the UI.
library;

enum Role { patient, staff }

/// Where a booking is in its life.
///
/// queued  – has a token and is waiting to be called
/// serving – called in, with the doctor now
/// seen    – visit finished
/// held    – was called but was not there; parked on the hold list
/// cancelled – cancelled by the patient
enum BookingStatus { queued, serving, seen, held, cancelled }

class Department {
  const Department({
    required this.id,
    required this.name,
    required this.treats,
    required this.room,
  });

  final String id;
  final String name;

  /// Plain-language hint about what the department looks after.
  final String treats;

  /// Where the outpatient desk is.
  final String room;
}

/// The thirteen outpatient departments the original app listed.
const List<Department> kDepartments = [
  Department(
    id: 'internal-medicine',
    name: 'Internal Medicine',
    treats: 'Fever, diabetes, blood pressure, general illness',
    room: 'Block A, ground floor',
  ),
  Department(
    id: 'general-surgery',
    name: 'General Surgery',
    treats: 'Hernia, gallbladder, appendix, lumps',
    room: 'Block B, first floor',
  ),
  Department(
    id: 'dermatology',
    name: 'Dermatology, Venereology and Leprology',
    treats: 'Skin, hair and nails',
    room: 'Block C, ground floor',
  ),
  Department(
    id: 'gynaecology',
    name: 'Gynaecology',
    treats: "Women's health",
    room: 'Block D, first floor',
  ),
  Department(
    id: 'obstetrics',
    name: 'Obstetrics',
    treats: 'Pregnancy and antenatal care',
    room: 'Block D, ground floor',
  ),
  Department(
    id: 'ophthalmology',
    name: 'Ophthalmology',
    treats: 'Eyes and vision',
    room: 'Eye Centre, ground floor',
  ),
  Department(
    id: 'dental',
    name: 'Oral Health Sciences Centre',
    treats: 'Teeth, gums and jaw',
    room: 'Dental Centre, first floor',
  ),
  Department(
    id: 'orthopaedics',
    name: 'Orthopaedics',
    treats: 'Bones, joints and fractures',
    room: 'Block B, ground floor',
  ),
  Department(
    id: 'paediatric-orthopaedics',
    name: 'Paediatric Orthopaedics',
    treats: "Children's bones and joints",
    room: 'Children’s Centre, second floor',
  ),
  Department(
    id: 'paediatric-surgery',
    name: 'Paediatric Surgery',
    treats: 'Operations for children',
    room: 'Children’s Centre, first floor',
  ),
  Department(
    id: 'paediatric-medicine',
    name: 'Paediatric Medicine',
    treats: 'General care for children',
    room: 'Children’s Centre, ground floor',
  ),
  Department(
    id: 'plastic-surgery',
    name: 'Plastic Surgery',
    treats: 'Burns, scars and reconstruction',
    room: 'Block C, second floor',
  ),
  Department(
    id: 'urology',
    name: 'Urology',
    treats: 'Kidneys, bladder and prostate',
    room: 'Block A, second floor',
  ),
];

Department departmentById(String id) =>
    kDepartments.firstWhere((d) => d.id == id, orElse: () => kDepartments.first);

class Account {
  const Account({
    required this.email,
    required this.role,
    required this.salt,
    required this.passwordHash,
  });

  final String email;
  final Role role;
  final String salt;
  final String passwordHash;

  Account copyWith({String? salt, String? passwordHash}) => Account(
        email: email,
        role: role,
        salt: salt ?? this.salt,
        passwordHash: passwordHash ?? this.passwordHash,
      );

  Map<String, dynamic> toJson() => {
        'email': email,
        'role': role.name,
        'salt': salt,
        'hash': passwordHash,
      };

  factory Account.fromJson(Map<String, dynamic> j) => Account(
        email: j['email'] as String,
        role: Role.values.byName(j['role'] as String),
        salt: j['salt'] as String,
        passwordHash: j['hash'] as String,
      );
}

class Profile {
  const Profile({
    required this.name,
    required this.phone,
    required this.age,
    required this.gender,
  });

  final String name;
  final String phone;
  final int age;
  final String gender;

  Map<String, dynamic> toJson() =>
      {'name': name, 'phone': phone, 'age': age, 'gender': gender};

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
        name: j['name'] as String,
        phone: j['phone'] as String,
        age: (j['age'] as num).toInt(),
        gender: j['gender'] as String,
      );
}

class Booking {
  const Booking({
    required this.id,
    required this.email,
    required this.departmentId,
    required this.dayKey,
    required this.token,
    required this.status,
    required this.patientName,
    required this.patientPhone,
    required this.patientAge,
    required this.patientGender,
    required this.createdAt,
    this.returnedAt,
    this.sample = false,
  });

  final String id;

  /// Owner's email. Empty for sample patients.
  final String email;
  final String departmentId;

  /// The appointment day as `yyyy-MM-dd`.
  final String dayKey;

  /// Queue token for that department and day. Never reused.
  final int token;
  final BookingStatus status;

  // Patient details as they were when the booking was made.
  final String patientName;
  final String patientPhone;
  final int patientAge;
  final String patientGender;

  final DateTime createdAt;

  /// Set when staff put a held patient back in the queue; these patients are
  /// called before everyone else who is still waiting.
  final DateTime? returnedAt;

  /// True for the sample patients that fill the demo queues.
  final bool sample;

  bool get isActive => status != BookingStatus.cancelled;

  Booking copyWith({BookingStatus? status, DateTime? returnedAt}) => Booking(
        id: id,
        email: email,
        departmentId: departmentId,
        dayKey: dayKey,
        token: token,
        status: status ?? this.status,
        patientName: patientName,
        patientPhone: patientPhone,
        patientAge: patientAge,
        patientGender: patientGender,
        createdAt: createdAt,
        returnedAt: returnedAt ?? this.returnedAt,
        sample: sample,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'dept': departmentId,
        'day': dayKey,
        'token': token,
        'status': status.name,
        'name': patientName,
        'phone': patientPhone,
        'age': patientAge,
        'gender': patientGender,
        'created': createdAt.toIso8601String(),
        if (returnedAt != null) 'returned': returnedAt!.toIso8601String(),
        if (sample) 'sample': true,
      };

  factory Booking.fromJson(Map<String, dynamic> j) => Booking(
        id: j['id'] as String,
        email: j['email'] as String,
        departmentId: j['dept'] as String,
        dayKey: j['day'] as String,
        token: (j['token'] as num).toInt(),
        status: BookingStatus.values.byName(j['status'] as String),
        patientName: j['name'] as String,
        patientPhone: j['phone'] as String,
        patientAge: (j['age'] as num).toInt(),
        patientGender: j['gender'] as String,
        createdAt: DateTime.parse(j['created'] as String),
        returnedAt: j['returned'] == null
            ? null
            : DateTime.parse(j['returned'] as String),
        sample: j['sample'] == true,
      );
}

/// Why a day can or cannot be booked.
enum DayState { open, full, closed, alreadyBooked, outOfRange }

class DayAvailability {
  const DayAvailability({
    required this.state,
    required this.limit,
    required this.booked,
  });

  final DayState state;
  final int limit;
  final int booked;

  int get left => (limit - booked).clamp(0, limit);
  bool get canBook => state == DayState.open;
}

/// What a patient sees about the queue for one of their bookings.
class QueueInfo {
  const QueueInfo({
    required this.isToday,
    required this.nowServing,
    required this.ahead,
    required this.estimatedTime,
    required this.delayMinutes,
  });

  final bool isToday;

  /// Token being seen right now, if the desk has started.
  final int? nowServing;

  /// Patients who will be called before this one.
  final int ahead;

  /// Rough time this patient will be called.
  final DateTime estimatedTime;

  /// Delay announced by the desk for today, in minutes.
  final int delayMinutes;
}

/// A problem the person can fix, with a message written for them.
class AppError implements Exception {
  const AppError(this.message);
  final String message;

  @override
  String toString() => message;
}
