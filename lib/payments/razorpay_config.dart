/// Razorpay settings for ZYN India.
///
/// Put the Razorpay **Key ID** in at build time, never in the code:
///
///     flutter build apk --dart-define=RAZORPAY_KEY_ID=rzp_test_xxxxxxxx
///
/// The **Key Secret** never goes in the app. It stays on the ZYN server,
/// which creates each Razorpay order and checks the payment signature (see
/// [PaymentBackend]).
class RazorpayConfig {
  static const keyId = String.fromEnvironment('RAZORPAY_KEY_ID');

  /// Shown at the top of Razorpay checkout.
  static const merchantName = 'ZYN India';

  /// Checkout accent: the ZYN brand colour.
  static const themeColor = '#002F34';

  /// Prefix of receipt numbers, e.g. ZYN-20261108-4821.
  static const receiptPrefix = 'ZYN';

  /// No key yet: a stand-in checkout that charges nothing.
  static bool get demo => keyId.isEmpty;

  /// A live key moves real money, so it needs the ZYN server.
  static bool get live => keyId.startsWith('rzp_live_');
}
