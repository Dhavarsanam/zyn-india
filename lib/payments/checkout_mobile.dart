import 'dart:async';

import 'package:razorpay_flutter/razorpay_flutter.dart';

import 'payment_models.dart';

/// Razorpay's Android / iOS checkout.
Future<CheckoutOutcome> openCheckout(Map<String, dynamic> options) async {
  final razorpay = Razorpay();
  final done = Completer<CheckoutOutcome>();
  void finish(CheckoutOutcome o) {
    if (!done.isCompleted) done.complete(o);
  }

  razorpay
    ..on(Razorpay.EVENT_PAYMENT_SUCCESS, (PaymentSuccessResponse r) {
      finish(
        CheckoutSuccess(
          r.paymentId ?? '',
          orderId: r.orderId,
          signature: r.signature,
        ),
      );
    })
    ..on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse r) {
      finish(
        r.code == Razorpay.PAYMENT_CANCELLED
            ? const CheckoutCancelled()
            : CheckoutFailed(r.message ?? 'Payment failed'),
      );
    })
    ..on(Razorpay.EVENT_EXTERNAL_WALLET, (ExternalWalletResponse r) {
      finish(CheckoutFailed('Pay with ${r.walletName} is not supported'));
    });
  try {
    razorpay.open(options);
    return await done.future;
  } catch (e) {
    // Desktop builds have no Razorpay SDK.
    return CheckoutFailed('Razorpay is not available on this device');
  } finally {
    razorpay.clear();
  }
}
