import 'package:flutter/material.dart';

/// Marketplace category of a listing.
enum ListingType {
  car('Cars', 'Car', Icons.directions_car_filled),
  bike('Bikes', 'Bike', Icons.two_wheeler),
  phone('Phones', 'Phone', Icons.smartphone),
  electronics('Electronics', 'Electronics', Icons.devices_other),
  land('Properties', 'Property', Icons.landscape);

  const ListingType(this.plural, this.singular, this.icon);
  final String plural;
  final String singular;
  final IconData icon;

  /// Phones and electronics: condition, box, bill and warranty instead of
  /// km, fuel, gears, registration and insurance.
  bool get isGadget => this == phone || this == electronics;

  /// Cars and bikes: km, fuel, gears, registration, insurance.
  bool get isVehicle => this == car || this == bike;
}

class Car {
  Car({
    required this.id,
    required this.brand,
    required this.model,
    this.variant = '',
    this.customTitle,
    required this.year,
    required this.price,
    this.rentPeriod = '',
    this.deposit,
    required this.kmDriven,
    required this.fuel,
    required this.transmission,
    required this.owners,
    required this.bodyType,
    required this.location,
    required this.sellerId,
    required this.sellerName,
    required this.sellerSince,
    required this.postedAt,
    required this.color,
    String? description,
    this.photos = const [],
    this.placeholderPhotos = 5,
    this.registration = '',
    this.colour = '',
    this.insurance = '',
    this.insuranceValidTill,
    this.sellerType = 'Individual',
    this.sellerPhone,
    this.sellerVerified = false,
    this.negotiable = false,
    this.exchange = false,
    this.finance = false,
    this.makeMonth = 0,
    this.review = '',
    this.rejectReason = '',
    this.type = ListingType.car,
    this.engineCc,
    this.storageGb,
    this.ramGb,
    this.condition = '',
    this.batteryHealth,
    this.hasBox = false,
    this.hasBill = false,
    this.warrantyMonths = 0,
    this.screenInches,
    this.areaSqft,
    this.areaUnit = 'sq ft',
    this.approval = '',
    this.facing = '',
    this.roadWidthFt,
    this.cornerPlot = false,
    this.patta = false,
    this.gated = false,
  }) : description =
           description ??
           'Well maintained ${[brand, model, variant].where((s) => s.isNotEmpty).join(' ')} for sale.\n\n'
               '• ${owners == 1 ? 'First owner' : '$owners owners'}, all original documents available\n'
               '• Regular service at authorised service centre with full records\n'
               '• Insurance valid, no accident history\n'
               '• Good tyres, neat interior and exterior\n\n'
               'Genuine buyers only. Price slightly negotiable after inspection.';

  static const myId = 'me';

  final String id;
  final String brand;
  final String model;
  final String variant;
  final String? customTitle;
  final int year;
  final int price;
  final int kmDriven;
  final String fuel;
  final String transmission;
  final int owners;
  final String bodyType;
  final String location;
  final String description;
  final String sellerId;
  final String sellerName;
  final String sellerSince;
  final DateTime postedAt;
  final Color color;

  /// Real photo paths (device files, or blob URLs on web).
  final List<String> photos;

  /// How many placeholder views to show when there are no real photos.
  final int placeholderPhotos;

  /// Registration code, e.g. "TN 09".
  final String registration;
  final String colour;

  /// Comprehensive / Zero Dep / Third Party / Expired — empty if unknown.
  final String insurance;
  final DateTime? insuranceValidTill;

  /// Individual / Dealer.
  final String sellerType;

  /// Null when the seller hasn't shared a number (chat only).
  final String? sellerPhone;

  /// Business seller checked by the ZYN team (shown as "Verified dealer").
  final bool sellerVerified;

  /// Seller is open to bargaining on the price.
  final bool negotiable;

  /// Vehicles: seller takes the buyer's old vehicle in exchange.
  final bool exchange;

  /// Vehicles: seller can arrange a loan.
  final bool finance;

  /// Vehicles: month of manufacture, 1–12 (0 = not given).
  final int makeMonth;

  /// Admin check for the user's own ads: '' = approved and live,
  /// 'pending' = waiting for the ZYN team, 'rejected' = not approved
  /// (see [rejectReason]). Only live ads show in the marketplace.
  final String review;
  final String rejectReason;
  bool get isLive => review.isEmpty;

  final ListingType type;

  /// Engine size for bikes (null for cars / electric).
  final int? engineCc;

  bool get isBike => type == ListingType.bike;
  bool get isPhone => type == ListingType.phone;
  bool get isElectronics => type == ListingType.electronics;
  bool get isGadget => type.isGadget;

  bool get isLand => type == ListingType.land;

  /// Cars and bikes have km, fuel, gears, registration and insurance.
  bool get isVehicle => type.isVehicle;

  // ---- land
  /// Plot size in square feet (always stored in sq ft).
  final int? areaSqft;

  /// Unit the seller entered the area in: sq ft / cents / acres / grounds.
  final String areaUnit;

  /// DTCP approved / CMDA approved / Panchayat approved / Not approved.
  final String approval;

  /// East / West / North / South.
  final String facing;
  final int? roadWidthFt;
  final bool cornerPlot;

  /// Patta / Chitta (land ownership record) available.
  final bool patta;
  final bool gated;

  /// Price per square foot, when the area is known.
  int? get pricePerSqft =>
      areaSqft == null || areaSqft == 0 ? null : (price / areaSqft!).round();

  /// Screen size in inches (TVs, laptops).
  final int? screenInches;

  // ---- phones
  final int? storageGb;
  final int? ramGb;

  /// New (sealed) / Like new / Good / Fair.
  final String condition;

  /// Battery health in percent, if the seller knows it.
  final int? batteryHealth;
  final bool hasBox;
  final bool hasBill;

  /// Months of manufacturer warranty left (0 = none).
  final int warrantyMonths;

  bool get isMine => sellerId == myId;

  /// Returns a copy with the given JSON fields replaced.
  Car copyWith(Map<String, dynamic> changes) =>
      Car.fromJson({...toJson(), ...changes});

  /// '' for sale, else what [price] is charged per: day / month / year.
  final String rentPeriod;

  /// Refundable security deposit for rentals.
  final int? deposit;
  bool get isRent => rentPeriod.isNotEmpty;

  int get photoCount => photos.isNotEmpty ? photos.length : placeholderPhotos;

  String get title {
    if (customTitle != null && customTitle!.trim().isNotEmpty) {
      return customTitle!.trim();
    }
    return variant.isEmpty ? '$brand $model' : '$brand $model $variant';
  }

  String get ownerLabel => switch (owners) {
    1 => '1st',
    2 => '2nd',
    3 => '3rd',
    _ => '${owners}th',
  };

  Map<String, dynamic> toJson() => {
    'id': id,
    'brand': brand,
    'model': model,
    'variant': variant,
    'customTitle': customTitle,
    'year': year,
    'price': price,
    'rentPeriod': rentPeriod,
    'deposit': deposit,
    'kmDriven': kmDriven,
    'fuel': fuel,
    'transmission': transmission,
    'owners': owners,
    'bodyType': bodyType,
    'location': location,
    'description': description,
    'sellerId': sellerId,
    'sellerName': sellerName,
    'sellerSince': sellerSince,
    'postedAt': postedAt.toIso8601String(),
    'color': color.toARGB32(),
    'photos': photos,
    'placeholderPhotos': placeholderPhotos,
    'registration': registration,
    'colour': colour,
    'insurance': insurance,
    'insuranceValidTill': insuranceValidTill?.toIso8601String(),
    'sellerType': sellerType,
    'sellerPhone': sellerPhone,
    'sellerVerified': sellerVerified,
    'negotiable': negotiable,
    'exchange': exchange,
    'finance': finance,
    'makeMonth': makeMonth,
    'review': review,
    'rejectReason': rejectReason,
    'type': type.name,
    'engineCc': engineCc,
    'storageGb': storageGb,
    'ramGb': ramGb,
    'condition': condition,
    'batteryHealth': batteryHealth,
    'hasBox': hasBox,
    'hasBill': hasBill,
    'warrantyMonths': warrantyMonths,
    'screenInches': screenInches,
    'areaSqft': areaSqft,
    'areaUnit': areaUnit,
    'approval': approval,
    'facing': facing,
    'roadWidthFt': roadWidthFt,
    'cornerPlot': cornerPlot,
    'patta': patta,
    'gated': gated,
  };

  factory Car.fromJson(Map<String, dynamic> j) => Car(
    id: j['id'] as String,
    brand: j['brand'] as String,
    model: j['model'] as String,
    variant: j['variant'] as String? ?? '',
    customTitle: j['customTitle'] as String?,
    year: j['year'] as int,
    price: j['price'] as int,
    rentPeriod: j['rentPeriod'] as String? ?? '',
    deposit: j['deposit'] as int?,
    kmDriven: j['kmDriven'] as int,
    fuel: j['fuel'] as String,
    transmission: j['transmission'] as String,
    owners: j['owners'] as int,
    bodyType: j['bodyType'] as String,
    location: j['location'] as String,
    description: j['description'] as String?,
    sellerId: j['sellerId'] as String? ?? myId,
    sellerName: j['sellerName'] as String,
    sellerSince: j['sellerSince'] as String,
    postedAt: DateTime.parse(j['postedAt'] as String),
    color: Color(j['color'] as int),
    photos: [...?(j['photos'] as List?)?.cast<String>()],
    placeholderPhotos: j['placeholderPhotos'] as int? ?? 1,
    registration: j['registration'] as String? ?? '',
    colour: j['colour'] as String? ?? '',
    insurance: j['insurance'] as String? ?? '',
    insuranceValidTill: j['insuranceValidTill'] == null
        ? null
        : DateTime.parse(j['insuranceValidTill'] as String),
    sellerType: j['sellerType'] as String? ?? 'Individual',
    sellerPhone: j['sellerPhone'] as String?,
    sellerVerified: j['sellerVerified'] as bool? ?? false,
    negotiable: j['negotiable'] as bool? ?? false,
    exchange: j['exchange'] as bool? ?? false,
    finance: j['finance'] as bool? ?? false,
    makeMonth: j['makeMonth'] as int? ?? 0,
    review: j['review'] as String? ?? '',
    rejectReason: j['rejectReason'] as String? ?? '',
    type: ListingType.values.asNameMap()[j['type']] ?? ListingType.car,
    engineCc: j['engineCc'] as int?,
    storageGb: j['storageGb'] as int?,
    ramGb: j['ramGb'] as int?,
    condition: j['condition'] as String? ?? '',
    batteryHealth: j['batteryHealth'] as int?,
    hasBox: j['hasBox'] as bool? ?? false,
    hasBill: j['hasBill'] as bool? ?? false,
    warrantyMonths: j['warrantyMonths'] as int? ?? 0,
    screenInches: j['screenInches'] as int?,
    areaSqft: j['areaSqft'] as int?,
    areaUnit: j['areaUnit'] as String? ?? 'sq ft',
    approval: j['approval'] as String? ?? '',
    facing: j['facing'] as String? ?? '',
    roadWidthFt: j['roadWidthFt'] as int?,
    cornerPlot: j['cornerPlot'] as bool? ?? false,
    patta: j['patta'] as bool? ?? false,
    gated: j['gated'] as bool? ?? false,
  );
}

class Brand {
  const Brand(this.name, this.color, {this.type = ListingType.car});

  /// Category this brand is listed under (Honda makes cars and bikes, so the
  /// name alone isn't enough).
  final ListingType type;
  bool get bike => type == ListingType.bike;

  final String name;
  final Color color;

  String get short {
    final parts = name.split(RegExp(r'[\s-]+'));
    if (parts.length > 1) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    if (name.length <= 3) return name.toUpperCase();
    return name[0].toUpperCase();
  }
}
