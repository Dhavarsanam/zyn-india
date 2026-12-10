import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:latlong2/latlong.dart';

import '../data/dummy_data.dart';
import '../data/locations.dart';
import '../models/car.dart';
import '../models/car_filter.dart';
import '../models/chat.dart';
import '../payments/ad_pricing.dart';
import '../payments/payment_models.dart';
import '../models/extras.dart';
import '../services/photo_service.dart';
import '../utils/format.dart';
import '../l10n/tr.dart';

/// All app data. Everything is saved on the device (shared_preferences);
/// there is no backend yet.
class AppState extends ChangeNotifier {
  AppState(this._prefs) {
    _load();
  }

  static const _key = 'zyn_state_v1';

  static const maxCompare = 3;

  final SharedPreferences _prefs;

  final List<Car> _samples = buildSampleListings();
  final List<Car> _myAds = [];

  /// Edits to live ads, waiting for admin approval. The live ad keeps
  /// showing the old details until then.
  final Map<String, Car> _pendingEdits = {};

  /// Name / phone change waiting for admin approval.
  Map<String, String>? pendingProfile;
  final Set<String> _favIds = {};

  /// Unfinished "Sell" form (raw field values), or null.
  Map<String, dynamic>? sellDraft;

  final List<String> _recentIds = [];
  final List<String> _compareIds = [];
  final Set<String> _reportedIds = {};
  final Map<String, String> blockedSellers = {}; // id -> name
  final List<Conversation> conversations = [];
  final List<SiteVisitBooking> bookings = [];
  final List<RentRequest> rentRequests = [];

  /// The renter's last name / phone / licence / ID type, so the next rent
  /// request is filled in already.
  Map<String, dynamic>? renterInfo;
  final List<Review> reviews = [];
  final List<AppNotification> notifications = [];
  final List<String> recentSearches = [];
  final List<SavedSearch> savedSearches = [];

  /// The signed-in profile; null after logout.
  UserProfile? user;

  /// The account registered on this phone. Kept after logout so the user
  /// can log back in with their phone number and password.
  UserProfile? account;

  /// SHA-256 of the password (never the password itself). Null for
  /// profiles made before passwords existed — their first login sets one.
  String? _passwordHash;
  bool showPhoneOnAds = true;

  /// Subscribers see sellers' phone numbers; everyone else uses chat.
  /// A paid plan counts only until [planUntil], so it also ends while the
  /// app stays open, not just on the next launch.
  bool get subscribed =>
      _subscribed && (planUntil == null || planUntil!.isAfter(DateTime.now()));
  bool _subscribed = false;

  /// Plan paid through Razorpay and when it ends. Null [planUntil] with
  /// [subscribed] on = the old demo switch (no end date).
  String? planId;
  DateTime? planUntil;

  /// Every plan payment, newest first.
  final List<PaymentRecord> payments = [];

  /// Ads posted, for the free-ads-per-month limit: {type, at, paid}.
  /// Deleting an ad does not give its free slot back (as on OLX).
  final List<Map<String, dynamic>> _adPosts = [];

  /// Featured ads: id → end of the featured days.
  final Map<String, DateTime> _featuredUntil = {};

  /// Featured days bought for ads still in review; they start when the ad
  /// goes live.
  final Map<String, int> _featurePending = {};

  /// Light, dark, or follow the phone.
  ThemeMode themeMode = ThemeMode.light;

  /// True once the user picks a theme in Settings. Older saves stored the
  /// automatic "system" default, which should now open in light.
  bool _themePicked = false;
  AppLanguage language = AppLanguage.english;

  /// Category shown on Home (Cars / Bikes).
  ListingType homeType = ListingType.car;
  String city = cities.first;

  /// Last GPS fix from "Use current location"; null = use the city centre.
  LatLng? gpsPoint;

  /// Bottom navigation tab — not persisted.
  int currentTab = 0;

  // ---------------------------------------------------------------- storage

  void _load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      List<Map<String, dynamic>> list(String k) => [
        ...?(j[k] as List?)?.cast<Map<String, dynamic>>(),
      ];
      List<String> strings(String k) => [...?(j[k] as List?)?.cast<String>()];

      // One object for both, so profile edits reach the saved account.
      final acc = j['account'] ?? j['user'];
      if (acc != null) {
        account = UserProfile.fromJson(acc as Map<String, dynamic>);
      }
      if (j['user'] != null) user = account;
      _passwordHash = j['passHash'] as String?;
      for (final MapEntry(:key, :value)
          in ((j['pendingEdits'] as Map?) ?? {}).entries) {
        _pendingEdits[key as String] = Car.fromJson(
          value as Map<String, dynamic>,
        );
      }
      if (j['pendingProfile'] case final Map p) {
        pendingProfile = p.cast<String, String>();
      }
      // Ads are always posted as an individual (owner for land) now.
      _myAds.addAll(
        list('myAds')
            .map(Car.fromJson)
            .map(
              (c) =>
                  c.copyWith({'sellerType': c.isLand ? 'Owner' : 'Individual'}),
            ),
      );
      _favIds.addAll(strings('favs'));
      sellDraft = j['sellDraft'] as Map<String, dynamic>?;
      _recentIds.addAll(strings('recent'));
      _compareIds.addAll(strings('compare'));
      _reportedIds.addAll(strings('reported'));
      blockedSellers.addAll(
        (j['blocked'] as Map<String, dynamic>? ?? {}).cast<String, String>(),
      );
      conversations.addAll(list('chats').map(Conversation.fromJson));
      bookings.addAll(list('bookings').map(SiteVisitBooking.fromJson));
      // Test drives were removed; only property site visits remain.
      bookings.removeWhere((b) => !b.car.isLand);
      rentRequests.addAll(list('rentRequests').map(RentRequest.fromJson));
      renterInfo = j['renter'] as Map<String, dynamic>?;
      reviews.addAll(list('reviews').map(Review.fromJson));
      notifications.addAll(list('notifications').map(AppNotification.fromJson));
      // Price-drop alerts were removed from the app.
      notifications.removeWhere((n) => n.kind == 'priceDrop');
      recentSearches.addAll(strings('searches'));
      savedSearches.addAll(list('savedSearches').map(SavedSearch.fromJson));
      showPhoneOnAds = j['showPhone'] as bool? ?? true;
      _subscribed = j['subscribed'] as bool? ?? false;
      planId = j['planId'] as String?;
      planUntil = DateTime.tryParse(j['planUntil'] as String? ?? '');
      payments.addAll(list('payments').map(PaymentRecord.fromJson));
      _adPosts.addAll(list('adPosts'));
      if (j['featured'] case final Map m) {
        m.forEach((k, v) => _featuredUntil[k as String] = DateTime.parse(v));
      }
      if (j['featurePending'] case final Map m) {
        m.forEach((k, v) => _featurePending[k as String] = v as int);
      }
      // A paid plan that ran out.
      if (planUntil != null && planUntil!.isBefore(DateTime.now())) {
        _subscribed = false;
      }
      _themePicked = j['themePicked'] as bool? ?? false;
      if (_themePicked) {
        themeMode = ThemeMode.values.asNameMap()[j['theme']] ?? themeMode;
      }
      language =
          AppLanguage.values.where((l) => l.code == j['lang']).firstOrNull ??
          language;
      currentLanguage = language;
      homeType = ListingType.values.asNameMap()[j['homeType']] ?? homeType;
      city = j['city'] as String? ?? city;
      if (j['gps'] case [final num lat, final num lng]) {
        gpsPoint = LatLng(lat.toDouble(), lng.toDouble());
      }
    } catch (e) {
      debugPrint('ZYN: could not read saved data, starting fresh ($e)');
    }
  }

  void _save() {
    _prefs.setString(
      _key,
      jsonEncode({
        'user': user?.toJson(),
        'account': account?.toJson(),
        'passHash': _passwordHash,
        'myAds': [for (final c in _myAds) c.toJson()],
        'pendingEdits': {
          for (final e in _pendingEdits.entries) e.key: e.value.toJson(),
        },
        'pendingProfile': pendingProfile,
        'favs': [..._favIds],
        'sellDraft': sellDraft,
        'recent': _recentIds,
        'compare': _compareIds,
        'reported': [..._reportedIds],
        'blocked': blockedSellers,
        'chats': [for (final c in conversations) c.toJson()],
        'bookings': [for (final b in bookings) b.toJson()],
        'rentRequests': [for (final r in rentRequests) r.toJson()],
        'renter': renterInfo,
        'reviews': [for (final r in reviews) r.toJson()],
        'notifications': [for (final n in notifications) n.toJson()],
        'searches': recentSearches,
        'savedSearches': [for (final s in savedSearches) s.toJson()],
        'showPhone': showPhoneOnAds,
        'subscribed': _subscribed,
        'planId': planId,
        'planUntil': planUntil?.toIso8601String(),
        'payments': [for (final p in payments) p.toJson()],
        'adPosts': _adPosts,
        'featured': {
          for (final e in _featuredUntil.entries)
            e.key: e.value.toIso8601String(),
        },
        'featurePending': _featurePending,
        'lang': language.code,
        'theme': themeMode.name,
        'themePicked': _themePicked,
        'homeType': homeType.name,
        'city': city,
        'gps': gpsPoint == null
            ? null
            : [gpsPoint!.latitude, gpsPoint!.longitude],
      }),
    );
  }

  @override
  void notifyListeners() {
    _save();
    super.notifyListeners();
  }

  // ---------------------------------------------------------------- listings

  Iterable<Car> get _all => [..._samples, ..._myAds];

  /// Everything visible in the marketplace, newest first.
  List<Car> get cars =>
      _all
          .where(
            (c) =>
                c.isLive &&
                !_reportedIds.contains(c.id) &&
                !blockedSellers.containsKey(c.sellerId),
          )
          .toList()
        ..sort((a, b) {
          final fa = isFeatured(a), fb = isFeatured(b);
          if (fa != fb) return fa ? -1 : 1;
          return b.postedAt.compareTo(a.postedAt);
        });

  Car? carById(String id) => _all.where((c) => c.id == id).firstOrNull;

  List<Car> get myAds => List.unmodifiable(_myAds);
  bool isMine(Car c) => c.isMine;

  List<Car> sellerCars(String sellerId) =>
      cars.where((c) => c.sellerId == sellerId).toList();

  // ---------------------------------------------------------------- account

  bool get loggedIn => user != null;

  void signUp({
    required String name,
    String phone = '',
    String email = '',
    String? password,
  }) {
    user = account = UserProfile(name: name, phone: phone, email: email);
    _passwordHash = password == null ? null : _hash(phone, password);
    currentTab = 0;
    _refreshMyAdsSeller();
    notifyListeners();
  }

  /// Email and photo change at once; a new name or phone number waits for
  /// admin approval. Returns true when something was sent for review.
  bool updateProfile({
    required String name,
    required String phone,
    required String email,
    String? avatarPath,
  }) {
    final u = user;
    if (u == null) return false;
    u
      ..email = email
      ..avatarPath = avatarPath;
    final changed = name != u.name || phone != u.phone;
    pendingProfile = changed ? {'name': name, 'phone': phone} : null;
    if (changed) {
      _addNotification(
        tr('Profile change sent for review'),
        tr(
          'Your new name or phone number shows once the ZYN team approves it.',
        ),
        'approval',
        null,
      );
    }
    _refreshMyAdsSeller();
    notifyListeners();
    return changed;
  }

  void approveProfile() {
    final p = pendingProfile;
    final u = user;
    if (p == null || u == null) return;
    u
      ..name = p['name']!
      ..phone = p['phone']!;
    pendingProfile = null;
    _addNotification(
      tr('Profile change approved'),
      tr('Your profile now shows {name}.', {'name': u.name}),
      'approval',
      null,
    );
    _refreshMyAdsSeller();
    notifyListeners();
  }

  void rejectProfile(String reason) {
    if (pendingProfile == null) return;
    pendingProfile = null;
    _addNotification(
      tr('Profile change not approved'),
      tr('Reason: {reason}', {'reason': tr(reason)}),
      'approval',
      null,
    );
    notifyListeners();
  }

  void setSubscribed(bool v) {
    _subscribed = v;
    if (!v) planUntil = null;
    notifyListeners();
  }

  /// Free ads of [t] used in the last 30 days.
  int freeAdsUsed(ListingType t) {
    final since = DateTime.now().subtract(const Duration(days: adDays));
    return _adPosts
        .where(
          (p) =>
              p['type'] == t.name &&
              p['paid'] != true &&
              DateTime.parse(p['at'] as String).isAfter(since),
        )
        .length;
  }

  int freeAdsLeft(ListingType t) =>
      (freeAdsPerMonth[t]! - freeAdsUsed(t)).clamp(0, freeAdsPerMonth[t]!);

  /// Counts a new ad against the free limit, or as a paid post.
  void logAdPost(ListingType t, {required bool paid}) {
    _adPosts.add({
      'type': t.name,
      'at': DateTime.now().toIso8601String(),
      'paid': paid,
    });
    // Old entries no longer matter.
    final cut = DateTime.now().subtract(const Duration(days: 60));
    _adPosts.removeWhere(
      (p) => DateTime.parse(p['at'] as String).isBefore(cut),
    );
    notifyListeners();
  }

  /// Makes [id] Featured for [days]: from now if it is live, otherwise from
  /// when the ZYN team approves it.
  void featureAd(String id, int days) {
    final live = _myAds.any((c) => c.id == id && c.isLive);
    if (live) {
      final now = DateTime.now();
      final from = (_featuredUntil[id]?.isAfter(now) ?? false)
          ? _featuredUntil[id]!
          : now;
      _featuredUntil[id] = from.add(Duration(days: days));
    } else {
      _featurePending[id] = (_featurePending[id] ?? 0) + days;
    }
    notifyListeners();
  }

  bool isFeatured(Car c) =>
      _featuredUntil[c.id]?.isAfter(DateTime.now()) ?? false;

  DateTime? featuredUntil(String id) => _featuredUntil[id];

  /// Featured days waiting for the ad to go live.
  int featurePendingDays(String id) => _featurePending[id] ?? 0;

  /// Saves a Razorpay payment; a paid one turns the subscription on until
  /// its [PaymentRecord.validUntil].
  void recordPayment(PaymentRecord p) {
    payments.insert(0, p);
    if (p.paid && p.planId.startsWith('sub_')) {
      // A renewal is added on to the days still left, so the end date can
      // be later than the plan length — say so instead of implying the
      // "1 month" plan alone runs till then.
      final renewed = subscribed && planUntil != null;
      _subscribed = true;
      planId = p.planId;
      planUntil = p.validUntil;
      _addNotification(
        tr('Payment successful'),
        tr(
          renewed
              ? '{plan} added to your plan. Subscription is active till {date}.'
              : '{plan} plan is active till {date}.',
          {'plan': tr(p.planTitle), 'date': formatDate(p.validUntil!)},
        ),
        'payment',
        null,
      );
    }
    notifyListeners();
  }

  /// Whether this user may see [car]'s seller number: subscribers, or
  /// their own ads.
  bool canSeePhone(Car car) => subscribed || car.isMine;

  void setShowPhone(bool v) {
    showPhoneOnAds = v;
    _refreshMyAdsSeller();
    notifyListeners();
  }

  String? get _publicPhone {
    final p = user?.phone ?? '';
    return showPhoneOnAds && p.isNotEmpty ? p : null;
  }

  String get memberSince {
    final d = user?.joinedAt ?? DateTime.now();
    return formatMonthYear(d);
  }

  /// Keeps the seller name / phone on my ads in sync with the profile.
  void _refreshMyAdsSeller() {
    for (var i = 0; i < _myAds.length; i++) {
      _myAds[i] = _myAds[i].copyWith({
        'sellerName': user?.name ?? _myAds[i].sellerName,
        'sellerPhone': _publicPhone,
      });
    }
  }

  String _hash(String phone, String password) =>
      sha256.convert(utf8.encode('zyn:$phone:$password')).toString();

  /// Whether [phone] is the account registered on this phone.
  bool hasAccount(String phone) => account != null && account!.phone == phone;

  /// Logs back in to the account on this phone. Returns an error message,
  /// or null on success.
  String? login({required String phone, required String password}) {
    final acc = account;
    if (acc == null || acc.phone != phone) {
      return tr('No account with this number on this phone. Create one first.');
    }
    final hash = _hash(phone, password);
    // Older profiles had no password: the first login sets it.
    _passwordHash ??= hash;
    if (_passwordHash != hash) return tr('Wrong password. Try again.');
    user = acc;
    currentTab = 0;
    _refreshMyAdsSeller();
    notifyListeners();
    return null;
  }

  /// Sets a new password, e.g. from "Forgot password?" after confirming the
  /// account's name.
  void resetPassword(String phone, String password) {
    _passwordHash = _hash(phone, password);
    notifyListeners();
  }

  void logout() {
    user = null;
    currentTab = 0;
    notifyListeners();
  }

  /// Wipes everything saved on this device.
  Future<void> deleteAllData() async {
    for (final c in _myAds) {
      for (final p in c.photos) {
        await PhotoService.delete(p);
      }
    }
    final avatar = user?.avatarPath;
    if (avatar != null) await PhotoService.delete(avatar);
    _myAds.clear();
    _pendingEdits.clear();
    pendingProfile = null;
    _favIds.clear();
    _recentIds.clear();
    _compareIds.clear();
    _reportedIds.clear();
    blockedSellers.clear();
    conversations.clear();
    bookings.clear();
    rentRequests.clear();
    renterInfo = null;
    reviews.clear();
    notifications.clear();
    recentSearches.clear();
    savedSearches.clear();
    user = null;
    account = null;
    _passwordHash = null;
    showPhoneOnAds = true;
    _subscribed = false;
    planId = null;
    planUntil = null;
    payments.clear();
    _adPosts.clear();
    _featuredUntil.clear();
    _featurePending.clear();
    city = cities.first;
    gpsPoint = null;
    currentTab = 0;
    await _prefs.remove(_key);
    super.notifyListeners();
  }

  // ---------------------------------------------------------------- simple prefs

  void setHomeType(ListingType t) {
    homeType = t;
    notifyListeners();
  }

  void setLanguage(AppLanguage l) {
    language = l;
    currentLanguage = l;
    notifyListeners();
  }

  void setThemeMode(ThemeMode m) {
    themeMode = m;
    _themePicked = true;
    notifyListeners();
  }

  void setTab(int i) {
    currentTab = i;
    super.notifyListeners(); // nothing to save
  }

  /// Where distances are measured from: GPS if known, else the city centre.
  LatLng? get origin => gpsPoint ?? cityPoint(city);

  /// Distance from [origin] to a car's locality, if both are known.
  double? distanceTo(Car c) {
    final from = origin;
    final to = locate(c.location)?.point;
    if (from == null || to == null) return null;
    return distanceKm(from, to);
  }

  void setGpsLocation(LatLng p) {
    gpsPoint = p;
    city = nearestCity(p, cities);
    notifyListeners();
  }

  void setCity(String c) {
    if (c != city) gpsPoint = null;
    city = c;
    notifyListeners();
  }

  bool isFav(Car c) => _favIds.contains(c.id);

  List<Car> get favourites =>
      cars.where((c) => _favIds.contains(c.id)).toList();

  void toggleFav(Car c) {
    if (!_favIds.remove(c.id)) _favIds.add(c.id);
    notifyListeners();
  }

  void addRecentSearch(String q) {
    recentSearches
      ..remove(q)
      ..insert(0, q);
    if (recentSearches.length > 8) recentSearches.removeLast();
    notifyListeners();
  }

  // ---------------------------------------------------------------- saved searches

  static String _filterKey(CarFilter f) =>
      jsonEncode({...f.toJson(), 'sort': null});

  SavedSearch? findSavedSearch(CarFilter f) {
    final key = _filterKey(f);
    return savedSearches.where((s) => _filterKey(s.filter) == key).firstOrNull;
  }

  SavedSearch saveSearch(String name, CarFilter filter) {
    final s = SavedSearch(
      id: 'S${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      filter: filter.copy(),
    );
    savedSearches.insert(0, s);
    notifyListeners();
    return s;
  }

  void deleteSavedSearch(SavedSearch s) {
    savedSearches.remove(s);
    notifyListeners();
  }

  List<Car> matchesFor(SavedSearch s) => cars
      .where((c) => !c.isMine && s.filter.matches(c, origin: origin))
      .toList();

  /// Matching ads posted since the search was last opened.
  int newMatches(SavedSearch s) =>
      matchesFor(s).where((c) => c.postedAt.isAfter(s.lastSeen)).length;

  int get totalNewMatches =>
      savedSearches.fold<int>(0, (n, s) => n + newMatches(s));

  void markSearchSeen(SavedSearch s) {
    s.lastSeen = DateTime.now();
    notifyListeners();
  }

  void clearRecentSearches() {
    recentSearches.clear();
    notifyListeners();
  }

  // ---------------------------------------------------------------- recently viewed

  List<Car> get recentlyViewed {
    final visible = {for (final c in cars) c.id: c};
    return [for (final id in _recentIds) ?visible[id]];
  }

  void markViewed(Car c) {
    if (_recentIds.isNotEmpty && _recentIds.first == c.id) return;
    _recentIds
      ..remove(c.id)
      ..insert(0, c.id);
    if (_recentIds.length > 12) _recentIds.removeLast();
    notifyListeners();
  }

  void clearRecentlyViewed() {
    _recentIds.clear();
    notifyListeners();
  }

  // ---------------------------------------------------------------- compare

  List<Car> get compareCars => [for (final id in _compareIds) ?carById(id)];

  bool inCompare(Car c) => _compareIds.contains(c.id);

  /// Returns false when the compare list is already full.
  bool toggleCompare(Car c) {
    if (_compareIds.remove(c.id)) {
      notifyListeners();
      return true;
    }
    if (_compareIds.length >= maxCompare) return false;
    _compareIds.add(c.id);
    notifyListeners();
    return true;
  }

  void clearCompare() {
    _compareIds.clear();
    notifyListeners();
  }

  // ---------------------------------------------------------------- safety

  void reportAd(Car c) {
    _reportedIds.add(c.id);
    _favIds.remove(c.id);
    _compareIds.remove(c.id);
    notifyListeners();
  }

  void blockSeller(String sellerId, String name) {
    blockedSellers[sellerId] = name;
    conversations.removeWhere((c) => c.otherId == sellerId);
    notifyListeners();
  }

  void unblockSeller(String sellerId) {
    blockedSellers.remove(sellerId);
    notifyListeners();
  }

  // ---------------------------------------------------------------- my ads

  void saveSellDraft(Map<String, dynamic> draft) {
    sellDraft = draft;
    notifyListeners();
  }

  /// Forgets the draft. Its photos are deleted only when the user discards
  /// it (after posting they belong to the ad).
  void clearSellDraft({bool deletePhotos = false}) {
    final d = sellDraft;
    if (d == null) return;
    if (deletePhotos) {
      for (final p in [...?(d['photos'] as List?)?.cast<String>()]) {
        PhotoService.delete(p);
      }
    }
    sellDraft = null;
    notifyListeners();
  }

  /// New ads wait for the ZYN team before buyers can see them.
  void postAd(Car car) {
    _myAds.insert(0, car.copyWith({'review': 'pending', 'rejectReason': ''}));
    _addNotification(
      tr('Ad sent for review'),
      tr('"{title}" goes live once the ZYN team approves it.', {
        'title': car.title,
      }),
      'posted',
      car.id,
    );
    notifyListeners();
  }

  /// Edits to a live ad wait for approval while the old version stays up.
  /// An ad that isn't live yet (in review or rejected) is simply replaced
  /// and sent for review again.
  void updateAd(Car car) {
    final i = _myAds.indexWhere((c) => c.id == car.id);
    if (i < 0) return;
    final old = _myAds[i];
    final body = old.price != car.price
        ? tr('Price changed from {old} to {new}.', {
            'old': formatPrice(old.price),
            'new': formatPrice(car.price),
          })
        : tr('"{title}" was updated.', {'title': car.title});
    if (old.isLive) {
      final previous = _pendingEdits[car.id];
      if (previous != null) _dropUnusedPhotos(previous, keep: [old, car]);
      _pendingEdits[car.id] = car.copyWith({'review': ''});
      _addNotification(
        tr('Changes sent for review'),
        '$body ${tr('Buyers see the change once it is approved.')}',
        'edited',
        car.id,
      );
    } else {
      _dropUnusedPhotos(old, keep: [car]);
      _myAds[i] = car.copyWith({'review': 'pending', 'rejectReason': ''});
      _addNotification(tr('Ad sent for review'), body, 'edited', car.id);
    }
    notifyListeners();
  }

  /// Deletes [from]'s photos that none of [keep] uses.
  void _dropUnusedPhotos(Car from, {required List<Car> keep}) {
    for (final p in from.photos) {
      if (!keep.any((k) => k.photos.contains(p))) PhotoService.delete(p);
    }
  }

  Car? pendingEditFor(String id) => _pendingEdits[id];

  /// My ads and edits waiting for the admin.
  List<Car> get adsInReview => [..._myAds.where((c) => c.review == 'pending')];
  List<Car> get editsInReview => _pendingEdits.values.toList();

  // Admin decisions. Today they come from the demo screen in Settings; with
  // the ZYN server, the admin panel's Approvals page sends them.

  void approveAd(String id) {
    final i = _myAds.indexWhere((c) => c.id == id);
    if (i < 0) return;
    final car = _myAds[i] = _myAds[i].copyWith({
      'review': '',
      'rejectReason': '',
      'postedAt': DateTime.now().toIso8601String(),
    });
    final days = _featurePending.remove(id);
    if (days != null) {
      _featuredUntil[id] = DateTime.now().add(Duration(days: days));
    }
    _addNotification(
      tr('Your ad is live'),
      tr('"{title}" is now listed for {price}.', {
        'title': car.title,
        'price': formatPrice(car.price),
      }),
      'approval',
      id,
    );
    notifyListeners();
  }

  void rejectAd(String id, String reason) {
    final i = _myAds.indexWhere((c) => c.id == id);
    if (i < 0) return;
    final car = _myAds[i] = _myAds[i].copyWith({
      'review': 'rejected',
      'rejectReason': reason,
    });
    _addNotification(
      tr('Ad not approved'),
      tr('"{title}": {reason}. Edit the ad and send it again.', {
        'title': car.title,
        'reason': tr(reason),
      }),
      'approval',
      id,
    );
    notifyListeners();
  }

  void approveEdit(String id) {
    final edit = _pendingEdits.remove(id);
    final i = _myAds.indexWhere((c) => c.id == id);
    if (edit == null || i < 0) return;
    _dropUnusedPhotos(_myAds[i], keep: [edit]);
    _myAds[i] = edit;
    for (final conv in conversations.where((c) => c.car.id == id)) {
      conv.car = edit;
    }
    _addNotification(
      tr('Ad updated'),
      tr('Your changes to "{title}" are live.', {'title': edit.title}),
      'approval',
      id,
    );
    notifyListeners();
  }

  void rejectEdit(String id, String reason) {
    final edit = _pendingEdits.remove(id);
    final i = _myAds.indexWhere((c) => c.id == id);
    if (edit == null) return;
    if (i >= 0) _dropUnusedPhotos(edit, keep: [_myAds[i]]);
    _addNotification(
      tr('Changes not approved'),
      tr('"{title}": {reason}. The ad stays as it was.', {
        'title': edit.title,
        'reason': tr(reason),
      }),
      'approval',
      id,
    );
    notifyListeners();
  }

  void markSold(Car car) {
    _myAds.removeWhere((c) => c.id == car.id);
    if (_pendingEdits.remove(car.id) case final edit?) {
      _dropUnusedPhotos(edit, keep: const []);
    }
    _favIds.remove(car.id);
    _compareIds.remove(car.id);
    _recentIds.remove(car.id);
    for (final p in car.photos) {
      PhotoService.delete(p);
    }
    _addNotification(
      tr('Marked as sold'),
      tr('Congrats on selling your {title}! The ad has been removed.', {
        'title': car.title,
      }),
      'sold',
      null,
    );
    notifyListeners();
  }

  // ---------------------------------------------------------------- chat

  int get unreadCount => conversations.fold<int>(0, (s, c) => s + c.unread);

  Conversation openChat(Car car) {
    final existing = conversations
        .where((c) => c.car.id == car.id && c.isBuying)
        .firstOrNull;
    if (existing != null) return existing;
    final conv = Conversation(
      id: 'C${DateTime.now().microsecondsSinceEpoch}',
      car: car,
      otherName: car.sellerName,
      otherId: car.sellerId,
      isBuying: true,
    );
    conversations.insert(0, conv);
    notifyListeners();
    return conv;
  }

  void sendMessage(Conversation conv, String text) {
    conv.messages.add(ChatMessage(text: text, mine: true));
    conversations
      ..remove(conv)
      ..insert(0, conv);
    notifyListeners();
  }

  void deleteConversation(Conversation conv) {
    conversations.remove(conv);
    notifyListeners();
  }

  void markRead(Conversation conv) {
    if (conv.unread == 0) return;
    conv.unread = 0;
    notifyListeners();
  }

  // ---------------------------------------------------------------- site visits

  SiteVisitBooking bookSiteVisit(
    Car car,
    DateTime date,
    String slot,
    String note,
  ) {
    final b = SiteVisitBooking(
      id: 'TD${DateTime.now().millisecondsSinceEpoch}',
      car: car,
      date: date,
      slot: slot,
      note: note,
    );
    bookings.insert(0, b);
    final conv = openChat(car);
    sendMessage(
      conv,
      tr('📅 Site visit request: {date} at {slot}.', {
            'date': formatDate(date),
            'slot': slot,
          }) +
          (note.isEmpty ? '' : '\n${tr('Note: {note}', {'note': note})}'),
    );
    _addNotification(
      tr('Site visit requested'),
      '${car.title} — ${formatDate(date)}, $slot.',
      // Kind kept as 'testDrive' so older saved notifications still match.
      'testDrive',
      car.id,
    );
    notifyListeners();
    return b;
  }

  void cancelBooking(SiteVisitBooking b) {
    b.status = BookingStatus.cancelled;
    final conv = conversations
        .where((c) => c.car.id == b.car.id && c.isBuying)
        .firstOrNull;
    if (conv != null) {
      sendMessage(
        conv,
        tr('❌ Cancelled my site visit request for {date} at {slot}.', {
          'date': formatDate(b.date),
          'slot': b.slot,
        }),
      );
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------- rentals

  RentRequest requestRent(RentRequest r) {
    rentRequests.insert(0, r);
    renterInfo = {
      'name': r.name,
      'phone': r.phone,
      'licence': r.licence,
      'licencePhoto': r.licencePhoto,
      'idProof': r.idProof,
    };
    final car = r.car;
    final unit = r.monthly
        ? tr(r.units == 1 ? '{n} month' : '{n} months', {'n': r.units})
        : tr(r.units == 1 ? '{n} day' : '{n} days', {'n': r.units});
    final lines = [
      tr('🚗 Rent request'),
      tr('Pickup: {date} at {slot}', {
        'date': formatDate(r.pickup),
        'slot': r.slot,
      }),
      tr('Duration: {n} (return {date})', {
        'n': unit,
        'date': formatDate(r.returnDate),
      }),
      r.outstation
          ? tr('Trip: Outstation — {place}', {'place': r.destination})
          : tr('Trip: Within the city'),
      tr('Driver: {name} · +91 {phone}', {'name': r.name, 'phone': r.phone}),
      r.licencePhoto == null
          ? tr('Licence: {no}', {'no': maskLicence(r.licence)})
          : tr('Licence: {no} (photo added)', {'no': maskLicence(r.licence)}),
      tr('ID proof at pickup: {id}', {'id': tr(r.idProof)}),
      car.deposit == null
          ? tr('Estimated rent: {rent}', {'rent': formatPrice(r.rentTotal)})
          : tr('Estimated rent: {rent} + deposit {deposit} (refundable)', {
              'rent': formatPrice(r.rentTotal),
              'deposit': formatPrice(car.deposit!),
            }),
      tr(
        '✅ Agreed to show original licence & ID at pickup and to the fuel, damage and fines terms.',
      ),
      if (r.note.isNotEmpty) tr('Note: {note}', {'note': r.note}),
    ];
    sendMessage(openChat(car), lines.join('\n'));
    _addNotification(
      tr('Rent request sent'),
      '${car.title} — ${formatDate(r.pickup)}, ${r.slot}.',
      'rent',
      car.id,
    );
    notifyListeners();
    return r;
  }

  void cancelRentRequest(RentRequest r) {
    r.status = BookingStatus.cancelled;
    final conv = conversations
        .where((c) => c.car.id == r.car.id && c.isBuying)
        .firstOrNull;
    if (conv != null) {
      sendMessage(
        conv,
        tr('❌ Cancelled my rent request for {date}.', {
          'date': formatDate(r.pickup),
        }),
      );
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------- reviews

  List<Review> reviewsFor(String sellerId) =>
      reviews.where((r) => r.sellerId == sellerId).toList();

  double? ratingFor(String sellerId) {
    final list = reviewsFor(sellerId);
    if (list.isEmpty) return null;
    return list.map((r) => r.rating).reduce((a, b) => a + b) / list.length;
  }

  void addReview(String sellerId, int rating, String text) {
    reviews.insert(
      0,
      Review(
        sellerId: sellerId,
        rating: rating,
        text: text,
        author: user?.name ?? tr('ZYN user'),
      ),
    );
    notifyListeners();
  }

  // ---------------------------------------------------------------- notifications

  int get unreadNotifications => notifications.where((n) => !n.read).length;

  void _addNotification(String title, String body, String kind, String? carId) {
    notifications.insert(
      0,
      AppNotification(title: title, body: body, kind: kind, carId: carId),
    );
    if (notifications.length > 50) notifications.removeLast();
  }

  void markNotificationsRead() {
    if (unreadNotifications == 0) return;
    for (final n in notifications) {
      n.read = true;
    }
    notifyListeners();
  }

  void clearNotifications() {
    notifications.clear();
    notifyListeners();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  /// Use in build methods — rebuilds when state changes.
  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Use in callbacks / initState — no rebuild subscription.
  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
