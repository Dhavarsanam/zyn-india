import 'package:flutter/material.dart';

import '../l10n/tr.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import 'payment_service.dart';
import 'receipt_screen.dart';

const _green = Color(0xFF2E9E4F);
const _red = Color(0xFFE53935);

/// Payment history: every paid or failed attempt, each with a receipt.
class PaymentsScreen extends StatelessWidget {
  const PaymentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final payments = AppScope.of(context).payments;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Payments'))),
      body: payments.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 48,
                      color: ZColors.muted,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      tr('No payments yet'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tr('Your plan payments and receipts show up here.'),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: ZColors.muted),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 12),
              itemCount: payments.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _PaymentTile(payments[i]),
            ),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile(this.p);

  final PaymentRecord p;

  @override
  Widget build(BuildContext context) {
    final color = p.paid ? _green : _red;
    return ZCard(
      padding: const EdgeInsets.all(14),
      onTap: () => p.paid
          ? openReceiptScreen(context, p, animate: false)
          : showReceipt(context, p),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              p.paid ? Icons.check_circle_outline : Icons.error_outline,
              color: color,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(p.planTitle),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${formatDate(p.at)} • ${p.receipt}',
                  style: TextStyle(fontSize: 12, color: ZColors.muted),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                rupeeText(p.paise),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              Text(
                tr(p.paid ? 'Paid' : 'Failed'),
                style: TextStyle(
                  fontSize: 12,
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A payment receipt, issued by the company behind ZYN.
Future<void> showReceipt(BuildContext context, PaymentRecord p) {
  Widget row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(tr(label), style: TextStyle(color: ZColors.muted)),
        ),
        Expanded(
          child: SelectableText(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    tr(p.paid ? 'Payment receipt' : 'Payment failed'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (p.test)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFB8C00).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      tr('TEST'),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFE65100),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              rupeeText(p.paise),
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: p.paid ? _green : _red,
              ),
            ),
            const SizedBox(height: 8),
            row('Plan', tr(p.planTitle)),
            row('Date', formatDate(p.at)),
            row('Receipt no.', p.receipt),
            if (p.paymentId != null) row('Payment ID', p.paymentId!),
            if (p.orderId != null) row('Order ID', p.orderId!),
            if (p.validUntil != null)
              row('Valid till', formatDate(p.validUntil!)),
            if (p.error != null) row('Reason', tr(p.error!)),
            const Divider(height: 28),
            CompanyText(
              'Paid to {company}',
              style: TextStyle(fontSize: 12.5, color: ZColors.muted),
            ),
            const SizedBox(height: 4),
            Text(
              tr(
                'Prices include GST. A GST invoice is sent by email once billing is live.',
              ),
              style: TextStyle(fontSize: 12, color: ZColors.muted),
            ),
            const RazorpayBadge(),
          ],
        ),
      ),
    ),
  );
}
