/// Opens Razorpay checkout: checkout.js on the web, the Razorpay SDK on
/// Android and iOS.
library;

export 'checkout_mobile.dart' if (dart.library.js_interop) 'checkout_web.dart';
