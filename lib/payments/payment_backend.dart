import 'payment_models.dart';

/// What the ZYN server does for payments. The app only ever holds the
/// Razorpay Key ID; the Key Secret lives on the server.
///
/// Server endpoints to build (Razorpay Orders API):
///
/// * `POST /payments/orders` `{planId, receipt}` → `{orderId}`.
///   The server looks up the plan's price itself (never trusts an amount
///   from the app) and calls `POST https://api.razorpay.com/v1/orders`.
/// * `POST /payments/verify` `{orderId, paymentId, signature}` → `{ok}`.
///   The server checks `HMAC_SHA256(orderId + "|" + paymentId, keySecret)
///   == signature`, then turns the plan on for the account.
/// * A Razorpay webhook (`payment.captured`, `payment.failed`,
///   `refund.processed`) so a plan still turns on if the app closes
///   mid-payment.
abstract class PaymentBackend {
  /// A Razorpay order id, or null when there is no server yet.
  Future<String?> createOrder(PayPlan plan, String receipt);

  /// Whether the server accepted the payment.
  Future<bool> verify(CheckoutSuccess payment);
}

/// Until the ZYN server exists: no orders, and payments are trusted as
/// reported. Only allowed with a test key or the stand-in checkout.
class NoServerBackend implements PaymentBackend {
  const NoServerBackend();

  @override
  Future<String?> createOrder(PayPlan plan, String receipt) async => null;

  @override
  Future<bool> verify(CheckoutSuccess payment) async => true;
}
