import 'payment_models.dart';

/// ZYN India subscription plans (prices include GST).
///
/// PLACEHOLDER PRICES: change them here once pricing is final. When the
/// ZYN server is live it must use the same prices; it never takes the
/// amount from the app.
const subscriptionPlans = [
  PayPlan(id: 'sub_1m', title: '1 month', paise: 9900, days: 30),
  PayPlan(
    id: 'sub_3m',
    title: '3 months',
    paise: 24900,
    days: 90,
    note: 'Save 16%',
  ),
  PayPlan(
    id: 'sub_12m',
    title: '12 months',
    paise: 79900,
    days: 365,
    note: 'Save 33%',
  ),
];
