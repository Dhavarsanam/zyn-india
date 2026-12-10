import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zyn/data/dummy_data.dart';
import 'package:zyn/models/car.dart';
import 'package:zyn/models/car_filter.dart';
import 'package:zyn/state/app_state.dart';
import 'package:zyn/utils/calculators.dart';
import 'package:zyn/utils/format.dart';

import 'helpers.dart';

Car myCar({String id = 'ZYN1', int price = 500000}) => Car(
  id: id,
  brand: 'Hyundai',
  model: 'Verna',
  year: 2020,
  price: price,
  kmDriven: 30000,
  fuel: 'Petrol',
  transmission: 'Automatic',
  owners: 1,
  bodyType: 'Sedan',
  location: 'Chennai, Tamil Nadu',
  sellerId: Car.myId,
  sellerName: 'Test User',
  sellerSince: 'Oct 2026',
  postedAt: DateTime(2026, 10, 1),
  color: carColours['Blue']!,
  photos: ['/tmp/a.jpg'],
  registration: 'TN 09',
  insurance: 'Comprehensive',
);

void main() {
  test('formats prices the Indian way', () {
    expect(formatPrice(545000), '₹ 5,45,000');
    expect(formatPrice(31500000), '₹ 3,15,00,000');
    expect(formatLakh(545000), '₹ 5.45 L');
    expect(formatLakh(10000000), '₹ 1 Cr');
  });

  test('filters cars by brand and fuel', () {
    final f = CarFilter(brands: {'Tata'}, fuels: {'Electric'});
    final result = f.apply(buildSampleCars());
    expect(result.single.model, 'Nexon EV');
  });

  test('EMI matches the standard formula', () {
    // ₹5,00,000 at 10% for 60 months ≈ ₹10,624
    expect(emi(principal: 500000, annualRate: 10, months: 60), 10624);
    expect(emi(principal: 120000, annualRate: 0, months: 12), 10000);
  });

  test('ads, favourites, chats and bookings survive a restart', () async {
    final a = await freshState();
    a.signUp(name: 'Test User', phone: '9876543210');
    a.postAd(myCar());
    final sample = a.cars.firstWhere((c) => !c.isMine);
    a.toggleFav(sample);
    a.sendMessage(a.openChat(sample), 'Is it available?');
    final plot = a.cars.firstWhere((c) => c.isLand);
    a.bookSiteVisit(plot, DateTime(2030, 1, 5), '11:00 AM', '');

    final b = AppState(await SharedPreferences.getInstance());
    expect(b.user?.name, 'Test User');
    expect(b.myAds.single.registration, 'TN 09');
    expect(b.isFav(sample), isTrue);
    expect(
      b.conversations
          .firstWhere((c) => c.car.id == sample.id)
          .messages
          .first
          .text,
      'Is it available?',
    );
    expect(b.bookings.single.slot, '11:00 AM');
    expect(b.notifications, isNotEmpty);
  });

  test('phone visibility setting updates my ads', () async {
    final s = await freshState();
    s.signUp(name: 'Test User', phone: '9876543210');
    s.postAd(myCar().copyWith({'sellerPhone': '9876543210'}));
    s.setShowPhone(false);
    expect(s.myAds.single.sellerPhone, isNull);
    s.setShowPhone(true);
    expect(s.myAds.single.sellerPhone, '9876543210');
  });

  test('compare is capped, report and block hide ads', () async {
    final s = await freshState();
    final cars = s.cars;
    for (final c in cars.take(3)) {
      expect(s.toggleCompare(c), isTrue);
    }
    expect(s.toggleCompare(cars[3]), isFalse);

    s.reportAd(cars[0]);
    expect(s.cars.any((c) => c.id == cars[0].id), isFalse);

    final seller = cars[5];
    s.blockSeller(seller.sellerId, seller.sellerName);
    expect(s.cars.any((c) => c.sellerId == seller.sellerId), isFalse);
    s.unblockSeller(seller.sellerId);
    expect(s.cars.any((c) => c.sellerId == seller.sellerId), isTrue);
  });

  test('editing and selling my ad', () async {
    final s = await freshState();
    s.signUp(name: 'Test User');
    s.postAd(myCar());
    s.updateAd(myCar(price: 450000));
    expect(s.myAds.single.price, 450000);
    expect(s.notifications.first.body, contains('₹ 4,50,000'));
    s.markSold(s.myAds.single);
    expect(s.myAds, isEmpty);
  });

  test('delete all data wipes storage', () async {
    final s = await freshState();
    s.signUp(name: 'Test User');
    s.postAd(myCar());
    await s.deleteAllData();
    final again = AppState(await SharedPreferences.getInstance());
    expect(again.loggedIn, isFalse);
    expect(again.myAds, isEmpty);
  });
}
