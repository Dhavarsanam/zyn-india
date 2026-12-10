import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'payment_models.dart';

const _script = 'https://checkout.razorpay.com/v1/checkout.js';

Future<void>? _loading;

/// Loads checkout.js the first time someone pays.
Future<void> _load() {
  if (globalContext.has('Razorpay')) return Future.value();
  return _loading ??= () {
    final c = Completer<void>();
    final doc = globalContext['document'] as JSObject;
    final s = doc.callMethod<JSObject>('createElement'.toJS, 'script'.toJS);
    s['src'] = _script.toJS;
    s['onload'] = (() => c.complete()).toJS;
    s['onerror'] = (() {
      _loading = null;
      c.completeError(StateError('checkout.js did not load'));
    }).toJS;
    (doc['head'] as JSObject).callMethod<JSAny?>('appendChild'.toJS, s);
    return c.future;
  }();
}

String? _str(JSObject? o, String key) => (o?[key] as JSString?)?.toDart;

/// Razorpay's web checkout (checkout.js).
Future<CheckoutOutcome> openCheckout(Map<String, dynamic> options) async {
  try {
    await _load();
  } catch (_) {
    return const CheckoutFailed(
      'Could not reach Razorpay. Check the internet.',
    );
  }
  final done = Completer<CheckoutOutcome>();
  String? failure;

  final opts = options.jsify() as JSObject;
  opts['handler'] = ((JSObject r) {
    if (done.isCompleted) return;
    done.complete(
      CheckoutSuccess(
        _str(r, 'razorpay_payment_id') ?? '',
        orderId: _str(r, 'razorpay_order_id'),
        signature: _str(r, 'razorpay_signature'),
      ),
    );
  }).toJS;
  final modal = JSObject();
  modal['ondismiss'] = (() {
    if (done.isCompleted) return;
    done.complete(
      failure == null ? const CheckoutCancelled() : CheckoutFailed(failure!),
    );
  }).toJS;
  opts['modal'] = modal;

  final ctor = globalContext['Razorpay'] as JSFunction;
  final rzp = ctor.callAsConstructor<JSObject>(opts);
  // Checkout stays open after a failed try so people can retry; remember
  // the reason for when they close it.
  rzp.callMethod<JSAny?>(
    'on'.toJS,
    'payment.failed'.toJS,
    ((JSObject r) {
      failure =
          _str(r['error'] as JSObject?, 'description') ?? 'Payment failed';
    }).toJS,
  );
  rzp.callMethod<JSAny?>('open'.toJS);
  return done.future;
}
