import '../models/car.dart';
import 'payment_models.dart';

// Ad posting prices, OLX style: a few free ads per category every 30
// days, then a paid post. Any ad can also be Featured.
//
// PLACEHOLDER NUMBERS: change them here once pricing is final. The ZYN
// server must use the same prices; it never takes the amount from the app.

/// Free ads per category in any 30 days.
const freeAdsPerMonth = {
  ListingType.car: 1,
  ListingType.bike: 2,
  ListingType.phone: 3,
  ListingType.electronics: 3,
  ListingType.land: 1,
};

/// Price of one ad post after the free ads are used (prices include GST).
const _postPaise = {
  ListingType.car: 14900,
  ListingType.bike: 4900,
  ListingType.phone: 2900,
  ListingType.electronics: 2900,
  ListingType.land: 19900,
};

/// How long a posted ad stays up.
const adDays = 30;

PayPlan adPostPlan(ListingType t) => PayPlan(
  id: 'post_${t.name}',
  title: 'Ad post',
  paise: _postPaise[t]!,
  days: adDays,
);

/// Featured: top of search and category lists, with a FEATURED badge.
const featuredPlan = PayPlan(
  id: 'featured_7d',
  title: 'Featured ad',
  paise: 9900,
  days: 7,
);

/// One payment for what was picked at the end of the sell flow.
PayPlan adCheckoutPlan(
  ListingType t, {
  required bool post,
  required bool featured,
}) {
  final ids = [if (post) 'post_${t.name}', if (featured) featuredPlan.id];
  return PayPlan(
    id: ids.join('+'),
    title: post && featured
        ? 'Ad post + Featured'
        : post
        ? 'Ad post'
        : 'Featured ad',
    paise:
        (post ? adPostPlan(t).paise : 0) + (featured ? featuredPlan.paise : 0),
    days: featured ? featuredPlan.days : adDays,
  );
}
