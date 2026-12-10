import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zyn/l10n/tr.dart';
import 'package:zyn/main.dart';
import 'package:zyn/models/car.dart';
import 'package:zyn/models/car_filter.dart';
import 'package:zyn/screens/account_screen.dart';
import 'package:zyn/screens/brands_screen.dart';
import 'package:zyn/screens/car_detail_screen.dart';
import 'package:zyn/screens/category_screen.dart';
import 'package:zyn/screens/chat_detail_screen.dart';
import 'package:zyn/screens/chats_screen.dart';
import 'package:zyn/screens/compare_screen.dart';
import 'package:zyn/screens/filter_screen.dart';
import 'package:zyn/screens/help_screen.dart';
import 'package:zyn/screens/login_screen.dart';
import 'package:zyn/screens/my_ads_screen.dart';
import 'package:zyn/screens/notifications_screen.dart';
import 'package:zyn/screens/profile_edit_screen.dart';
import 'package:zyn/screens/results_screen.dart';
import 'package:zyn/screens/saved_searches_screen.dart';
import 'package:zyn/screens/search_screen.dart';
import 'package:zyn/screens/sell_screen.dart';
import 'package:zyn/screens/seller_profile_screen.dart';
import 'package:zyn/screens/settings_screen.dart';
import 'package:zyn/screens/site_visits_screen.dart';

import 'helpers.dart';

/// Opens every screen in Tamil at phone size and scrolls through it. Longer
/// Tamil text must not overflow anywhere.
void main() {
  tearDown(() => currentLanguage = AppLanguage.english);

  testWidgets('all screens render in Tamil without overflow', (tester) async {
    tester.view.physicalSize = const Size(360 * 3, 740 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final state = await freshState();
    state
      ..signUp(name: 'Test User', phone: '9876543210')
      ..setLanguage(AppLanguage.tamil);
    final cars = state.cars;
    final car = cars.firstWhere((c) => !c.isBike);
    final bike = cars.firstWhere((c) => c.isBike);
    for (final c in cars.take(3)) {
      state.toggleCompare(c);
    }
    state.bookSiteVisit(
      cars.firstWhere((c) => c.isLand),
      DateTime.now().add(const Duration(days: 2)),
      '11:00 AM',
      'Evening is better',
    );
    state.saveSearch(
      'Hyundai',
      CarFilter(brands: {'Hyundai'}, maxPrice: 1500000),
    );
    state.addReview(car.sellerId, 4, 'Good seller');
    final conv = state.conversations.first;

    await tester.pumpWidget(ZynApp(state: state));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('பைக்குகள்'), findsOneWidget);

    final screens = <String, Widget>{
      'detail': CarDetailScreen(car: car),
      'cars page': const CategoryScreen(),
      'bikes page': const CategoryScreen(type: ListingType.bike),
      'phones page': const CategoryScreen(type: ListingType.phone),
      'electronics page': const CategoryScreen(type: ListingType.electronics),
      'properties page': const CategoryScreen(type: ListingType.land),
      'sell': const SellScreen(),
      'bike detail': CarDetailScreen(car: bike),
      'phone detail': CarDetailScreen(car: cars.firstWhere((c) => c.isPhone)),
      'sell phone': const SellScreen(initialType: ListingType.phone),
      'phone filters': FilterScreen(filter: CarFilter(type: ListingType.phone)),
      'phone brands': const BrandsScreen(type: ListingType.phone),
      'electronics detail': CarDetailScreen(
        car: cars.firstWhere((c) => c.isElectronics),
      ),
      'sell electronics': const SellScreen(
        initialType: ListingType.electronics,
      ),
      'electronics filters': FilterScreen(
        filter: CarFilter(type: ListingType.electronics),
      ),
      'electronics brands': const BrandsScreen(type: ListingType.electronics),
      'land detail': CarDetailScreen(car: cars.firstWhere((c) => c.isLand)),
      'sell land': const SellScreen(initialType: ListingType.land),
      'land filters': FilterScreen(filter: CarFilter(type: ListingType.land)),
      'land results': ResultsScreen(filter: CarFilter(type: ListingType.land)),
      'sell bike': const SellScreen(initialType: ListingType.bike),
      'bike filters': FilterScreen(filter: CarFilter(type: ListingType.bike)),
      'results': ResultsScreen(filter: CarFilter()),
      'filters': FilterScreen(filter: CarFilter()),
      'search': const SearchScreen(),
      'chats': const ChatsScreen(),
      'chat': ChatDetailScreen(conversation: conv),
      'my ads': const MyAdsScreen(),
      'account': const AccountScreen(),
      'settings': const SettingsScreen(),
      'help': const HelpScreen(),
      'credits': const PhotoCreditsScreen(),
      'compare': const CompareScreen(),
      'seller': SellerProfileScreen(
        sellerId: car.sellerId,
        sellerName: car.sellerName,
        sellerSince: car.sellerSince,
        sellerType: car.sellerType,
      ),
      'test drives': const SiteVisitsScreen(),
      'saved': const SavedSearchesScreen(),
      'notifications': const NotificationsScreen(),
      'profile': const ProfileEditScreen(),
      'brands': const BrandsScreen(),
      'bike brands': const BrandsScreen(type: ListingType.bike),
      'login': const LoginScreen(),
      'profile setup': const ProfileSetupScreen(),
    };

    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    final failures = <String>[];
    for (final MapEntry(key: name, value: screen) in screens.entries) {
      nav.push(MaterialPageRoute(builder: (_) => screen));
      await tester.pumpAndSettle();
      // Scroll through whatever scrolls vertically on this screen.
      final scrollables = find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      );
      if (scrollables.evaluate().isNotEmpty) {
        for (var i = 0; i < 6; i++) {
          await tester.drag(
            scrollables.last,
            const Offset(0, -500),
            warnIfMissed: false,
          );
          await tester.pumpAndSettle();
        }
      }
      final error = tester.takeException();
      if (error != null) failures.add('$name: $error');
      nav.pop();
      await tester.pumpAndSettle();
    }
    expect(failures, isEmpty);
  });
}
