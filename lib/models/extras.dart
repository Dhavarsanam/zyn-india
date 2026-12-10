import 'car.dart';

class UserProfile {
  UserProfile({
    required this.name,
    this.phone = '',
    this.email = '',
    this.avatarPath,
    DateTime? joinedAt,
  }) : joinedAt = joinedAt ?? DateTime.now();

  String name;
  String phone;
  String email;
  String? avatarPath;
  final DateTime joinedAt;

  Map<String, dynamic> toJson() => {
    'name': name,
    'phone': phone,
    'email': email,
    'avatarPath': avatarPath,
    'joinedAt': joinedAt.toIso8601String(),
  };

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
    name: j['name'] as String,
    phone: j['phone'] as String? ?? '',
    email: j['email'] as String? ?? '',
    avatarPath: j['avatarPath'] as String?,
    joinedAt: DateTime.parse(j['joinedAt'] as String),
  );
}

enum BookingStatus { requested, cancelled }

class SiteVisitBooking {
  SiteVisitBooking({
    required this.id,
    required this.car,
    required this.date,
    required this.slot,
    this.note = '',
    this.status = BookingStatus.requested,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final String id;
  final Car car;
  final DateTime date;
  final String slot;
  final String note;
  BookingStatus status;
  final DateTime createdAt;

  bool get isUpcoming =>
      status == BookingStatus.requested &&
      !date.isBefore(
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day),
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'car': car.toJson(),
    'date': date.toIso8601String(),
    'slot': slot,
    'note': note,
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
  };

  factory SiteVisitBooking.fromJson(Map<String, dynamic> j) => SiteVisitBooking(
    id: j['id'] as String,
    car: Car.fromJson(j['car'] as Map<String, dynamic>),
    date: DateTime.parse(j['date'] as String),
    slot: j['slot'] as String,
    note: j['note'] as String? ?? '',
    status: BookingStatus.values.byName(j['status'] as String),
    createdAt: DateTime.parse(j['createdAt'] as String),
  );
}

class Review {
  Review({
    required this.sellerId,
    required this.rating,
    required this.text,
    required this.author,
    DateTime? date,
  }) : date = date ?? DateTime.now();

  final String sellerId;
  final int rating;
  final String text;
  final String author;
  final DateTime date;

  Map<String, dynamic> toJson() => {
    'sellerId': sellerId,
    'rating': rating,
    'text': text,
    'author': author,
    'date': date.toIso8601String(),
  };

  factory Review.fromJson(Map<String, dynamic> j) => Review(
    sellerId: j['sellerId'] as String,
    rating: j['rating'] as int,
    text: j['text'] as String,
    author: j['author'] as String,
    date: DateTime.parse(j['date'] as String),
  );
}

class AppNotification {
  AppNotification({
    required this.title,
    required this.body,
    required this.kind,
    this.carId,
    DateTime? time,
    this.read = false,
  }) : time = time ?? DateTime.now();

  final String title;
  final String body;

  /// posted / edited / sold / testDrive (site visit) / rent / offer / review
  final String kind;
  final String? carId;
  final DateTime time;
  bool read;

  Map<String, dynamic> toJson() => {
    'title': title,
    'body': body,
    'kind': kind,
    'carId': carId,
    'time': time.toIso8601String(),
    'read': read,
  };

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
    title: j['title'] as String,
    body: j['body'] as String,
    kind: j['kind'] as String,
    carId: j['carId'] as String?,
    time: DateTime.parse(j['time'] as String),
    read: j['read'] as bool? ?? false,
  );
}

/// A renter's request for a rental car or bike, with the details owners
/// need to trust a stranger with their vehicle.
class RentRequest {
  RentRequest({
    required this.id,
    required this.car,
    required this.pickup,
    required this.slot,
    required this.units,
    required this.outstation,
    this.destination = '',
    required this.name,
    required this.phone,
    required this.licence,
    this.licencePhoto,
    required this.idProof,
    this.note = '',
    this.status = BookingStatus.requested,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final String id;
  final Car car;
  final DateTime pickup;
  final String slot;

  /// Days or months, following the ad's rent period.
  final int units;
  final bool outstation;
  final String destination;
  final String name;
  final String phone;
  final String licence;
  final String? licencePhoto;
  final String idProof;
  final String note;
  BookingStatus status;
  final DateTime createdAt;

  bool get monthly => car.rentPeriod == 'month';

  DateTime get returnDate => monthly
      ? DateTime(pickup.year, pickup.month + units, pickup.day)
      : pickup.add(Duration(days: units));

  int get rentTotal => car.price * units;

  bool get isUpcoming =>
      status == BookingStatus.requested &&
      !returnDate.isBefore(
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day),
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'car': car.toJson(),
    'pickup': pickup.toIso8601String(),
    'slot': slot,
    'units': units,
    'outstation': outstation,
    'destination': destination,
    'name': name,
    'phone': phone,
    'licence': licence,
    'licencePhoto': licencePhoto,
    'idProof': idProof,
    'note': note,
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
  };

  factory RentRequest.fromJson(Map<String, dynamic> j) => RentRequest(
    id: j['id'] as String,
    car: Car.fromJson(j['car'] as Map<String, dynamic>),
    pickup: DateTime.parse(j['pickup'] as String),
    slot: j['slot'] as String,
    units: j['units'] as int,
    outstation: j['outstation'] as bool? ?? false,
    destination: j['destination'] as String? ?? '',
    name: j['name'] as String,
    phone: j['phone'] as String,
    licence: j['licence'] as String,
    licencePhoto: j['licencePhoto'] as String?,
    idProof: j['idProof'] as String,
    note: j['note'] as String? ?? '',
    status: BookingStatus.values.byName(j['status'] as String),
    createdAt: DateTime.parse(j['createdAt'] as String),
  );
}

/// Licence numbers look like TN01 20190012345: state, RTO, then digits.
/// Older licences vary a little, so only the overall shape is checked.
String normalizeLicence(String v) =>
    v.toUpperCase().replaceAll(RegExp(r'[\s\-/]'), '');

bool isValidLicence(String v) =>
    RegExp(r'^[A-Z]{2}[0-9]{1,2}[A-Z0-9]{9,13}$').hasMatch(normalizeLicence(v));

/// TN0120190012345 -> TN01•••••••2345, for chat and lists.
String maskLicence(String v) {
  final s = normalizeLicence(v);
  if (s.length < 8) return s;
  return '${s.substring(0, 4)}${'•' * (s.length - 8)}${s.substring(s.length - 4)}';
}

/// ID proofs a renter can show at pickup; only the type is collected.
const idProofTypes = ['Aadhaar', 'Passport', 'Voter ID', 'PAN card'];
