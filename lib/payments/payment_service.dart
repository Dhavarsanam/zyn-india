import 'dart:math';

import 'package:flutter/material.dart';

import '../l10n/tr.dart';
import '../theme.dart';
import 'checkout.dart';
import 'payment_backend.dart';
import 'payment_models.dart';
import 'razorpay_config.dart';

export 'payment_backend.dart';
export 'payment_models.dart';
export 'razorpay_config.dart';

/// Takes a payment for a plan through Razorpay.
///
/// Without a Key ID it shows a stand-in checkout that charges nothing, so
/// the whole flow can be tried before the Razorpay account is ready.
class PaymentService {
  /// Swap for the real server client once the ZYN server is up.
  static PaymentBackend backend = const NoServerBackend();

  /// Whether payments made now move no real money.
  static bool get testMode =>
      RazorpayConfig.demo || RazorpayConfig.keyId.startsWith('rzp_test_');

  static String newReceipt([DateTime? now]) {
    final d = now ?? DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final n = Random().nextInt(9000) + 1000;
    return '${RazorpayConfig.receiptPrefix}-${d.year}${two(d.month)}${two(d.day)}-$n';
  }

  /// Runs checkout for [plan]. Returns what happened, or null when the
  /// person closed checkout or it could not start (a message is shown).
  ///
  /// [activeUntil] is the end of the plan they already have, so a renewal
  /// adds on to it instead of losing days.
  static Future<PaymentRecord?> pay(
    BuildContext context, {
    required PayPlan plan,
    required String description,
    String name = '',
    String phone = '',
    String email = '',
    DateTime? activeUntil,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    void say(String m) => messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m)));

    if (RazorpayConfig.live && backend is NoServerBackend) {
      say(tr('Live payments need the ZYN server. Use a test key for now.'));
      return null;
    }
    final receipt = newReceipt();
    String? orderId;
    try {
      orderId = await backend.createOrder(plan, receipt);
    } catch (_) {
      say(tr('Could not start the payment. Please try again.'));
      return null;
    }
    if (!context.mounted) return null;

    final outcome = RazorpayConfig.demo
        ? await _demoCheckout(context, plan, description)
        : await openCheckout({
            'key': RazorpayConfig.keyId,
            'amount': plan.paise,
            'currency': 'INR',
            'name': RazorpayConfig.merchantName,
            'description': description,
            'order_id': ?orderId,
            'prefill': {
              if (name.isNotEmpty) 'name': name,
              if (phone.isNotEmpty) 'contact': '+91$phone',
              if (email.isNotEmpty) 'email': email,
            },
            'notes': {'receipt': receipt, 'plan': plan.id},
            'theme': {'color': RazorpayConfig.themeColor},
            'retry': {'enabled': true},
            'send_sms_hash': true,
          });

    PaymentRecord record(String status, {String? id, String? error}) {
      final now = DateTime.now();
      final from = activeUntil != null && activeUntil.isAfter(now)
          ? activeUntil
          : now;
      return PaymentRecord(
        receipt: receipt,
        planId: plan.id,
        planTitle: plan.title,
        paise: plan.paise,
        at: now,
        status: status,
        paymentId: id,
        orderId: orderId,
        validUntil: status == 'paid'
            ? from.add(Duration(days: plan.days))
            : null,
        error: error,
        test: testMode,
      );
    }

    switch (outcome) {
      case CheckoutCancelled():
        return null;
      case CheckoutFailed(:final message):
        return record('failed', error: message);
      case CheckoutSuccess s:
        bool ok;
        try {
          ok = await backend.verify(s);
        } catch (_) {
          ok = false;
        }
        return ok
            ? record('paid', id: s.paymentId)
            : record(
                'failed',
                id: s.paymentId,
                error:
                    'Payment could not be verified. If money was taken, '
                    'it is refunded in 5–7 days.',
              );
    }
  }

  static Future<CheckoutOutcome> _demoCheckout(
    BuildContext context,
    PayPlan plan,
    String description,
  ) async {
    final r = await showModalBottomSheet<CheckoutOutcome>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _DemoCheckout(plan: plan, description: description),
    );
    return r ?? const CheckoutCancelled();
  }
}

/// Stand-in for Razorpay checkout while there is no Key ID.
class _DemoCheckout extends StatefulWidget {
  const _DemoCheckout({required this.plan, required this.description});

  final PayPlan plan;
  final String description;

  @override
  State<_DemoCheckout> createState() => _DemoCheckoutState();
}

class _DemoCheckoutState extends State<_DemoCheckout> {
  static const _methods = [
    ('upi', Icons.qr_code_2, 'UPI'),
    ('card', Icons.credit_card, 'Card'),
    ('netbanking', Icons.account_balance_outlined, 'Net banking'),
    ('wallet', Icons.account_balance_wallet_outlined, 'Wallet'),
  ];

  String _method = 'upi';

  @override
  Widget build(BuildContext context) {
    final amount = rupeeText(widget.plan.paise);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        RazorpayConfig.merchantName,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        widget.description,
                        style: TextStyle(color: ZColors.muted),
                      ),
                    ],
                  ),
                ),
                Text(
                  amount,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFB8C00).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                tr(
                  'Test checkout: no money is charged. Add the Razorpay key to take real payments.',
                ),
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFFE65100),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 6),
            RadioGroup<String>(
              groupValue: _method,
              onChanged: (v) => setState(() => _method = v ?? _method),
              child: Column(
                children: [
                  for (final (id, icon, label) in _methods)
                    RadioListTile<String>(
                      value: id,
                      contentPadding: EdgeInsets.zero,
                      secondary: Icon(
                        icon,
                        color: tintOr(icon, ZColors.primary),
                      ),
                      title: Text(tr(label)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            FilledButton(
              onPressed: () => Navigator.pop(
                context,
                CheckoutSuccess(
                  'pay_TEST${DateTime.now().millisecondsSinceEpoch}',
                ),
              ),
              child: Text(tr('Pay {amount}', {'amount': amount})),
            ),
            TextButton(
              onPressed: () => Navigator.pop(
                context,
                CheckoutFailed(tr('Test payment failed')),
              ),
              child: Text(tr('Try a failed payment')),
            ),
            const RazorpayBadge(),
          ],
        ),
      ),
    );
  }
}

/// "Secured by Razorpay" line under pay buttons.
class RazorpayBadge extends StatelessWidget {
  const RazorpayBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: 11.5, color: ZColors.muted);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.lock_outline,
                size: 14,
                color: Color(0xFF2E9E4F),
              ),
              const SizedBox(width: 4),
              Text(tr('Secured by'), style: style),
              const SizedBox(width: 4),
              Text(
                'Razorpay',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  color: ZColors.dark ? Colors.white : const Color(0xFF0C2651),
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(tr('UPI · Cards · Net banking · Wallets'), style: style),
        ],
      ),
    );
  }
}
