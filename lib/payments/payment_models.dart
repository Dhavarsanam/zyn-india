/// A plan people pay for. Amounts are in paise, as Razorpay expects.
class PayPlan {
  const PayPlan({
    required this.id,
    required this.title,
    required this.paise,
    required this.days,
    this.note,
  });

  final String id;
  final String title;
  final int paise;
  final int days;

  /// Small line under the price, e.g. "Save 16%".
  final String? note;

  int get rupees => paise ~/ 100;
}

/// ₹ with Indian grouping: 1999 → "₹1,999", 125000 → "₹1,25,000".
String rupeeText(int paise) {
  final r = (paise / 100).round().toString();
  if (r.length <= 3) return '₹$r';
  final last3 = r.substring(r.length - 3);
  var rest = r.substring(0, r.length - 3);
  final groups = <String>[];
  while (rest.length > 2) {
    groups.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) groups.insert(0, rest);
  return '₹${groups.join(',')},$last3';
}

/// One payment attempt, kept for the payment history and receipts.
class PaymentRecord {
  PaymentRecord({
    required this.receipt,
    required this.planId,
    required this.planTitle,
    required this.paise,
    required this.at,
    required this.status,
    this.paymentId,
    this.orderId,
    this.validUntil,
    this.error,
    this.test = false,
  });

  /// Our receipt number, e.g. ZYN-20261108-4821.
  final String receipt;
  final String planId;
  final String planTitle;
  final int paise;
  final DateTime at;

  /// 'paid' or 'failed'.
  final String status;

  /// Razorpay's pay_… id.
  final String? paymentId;

  /// Razorpay's order_… id, once the ZYN server creates orders.
  final String? orderId;
  final DateTime? validUntil;
  final String? error;

  /// Made with a test key or the stand-in checkout: no money moved.
  final bool test;

  bool get paid => status == 'paid';

  Map<String, dynamic> toJson() => {
    'receipt': receipt,
    'planId': planId,
    'planTitle': planTitle,
    'paise': paise,
    'at': at.toIso8601String(),
    'status': status,
    'paymentId': paymentId,
    'orderId': orderId,
    'validUntil': validUntil?.toIso8601String(),
    'error': error,
    'test': test,
  };

  factory PaymentRecord.fromJson(Map<String, dynamic> j) => PaymentRecord(
    receipt: j['receipt'] as String,
    planId: j['planId'] as String,
    planTitle: j['planTitle'] as String,
    paise: j['paise'] as int,
    at: DateTime.parse(j['at'] as String),
    status: j['status'] as String,
    paymentId: j['paymentId'] as String?,
    orderId: j['orderId'] as String?,
    validUntil: j['validUntil'] == null
        ? null
        : DateTime.parse(j['validUntil'] as String),
    error: j['error'] as String?,
    test: j['test'] as bool? ?? false,
  );
}

/// How a checkout ended.
sealed class CheckoutOutcome {
  const CheckoutOutcome();
}

class CheckoutSuccess extends CheckoutOutcome {
  const CheckoutSuccess(this.paymentId, {this.orderId, this.signature});
  final String paymentId;
  final String? orderId;
  final String? signature;
}

class CheckoutFailed extends CheckoutOutcome {
  const CheckoutFailed(this.message);
  final String message;
}

class CheckoutCancelled extends CheckoutOutcome {
  const CheckoutCancelled();
}
