import 'package:flutter/material.dart';

import '../l10n/tr.dart';
import '../payments/payment_service.dart';
import '../payments/payments_screen.dart';
import '../payments/plans.dart';
import '../payments/receipt_screen.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/common.dart';

/// ZYN subscription. Subscribers see sellers' phone numbers and can call or
/// WhatsApp them; everyone else contacts sellers through chat. Paid
/// through Razorpay.
class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  static const _benefits = [
    (Icons.call_outlined, 'See sellers\' phone numbers'),
    (Icons.chat_outlined, 'Call or WhatsApp sellers directly'),
    (Icons.bolt_outlined, 'Reach sellers faster than chat'),
  ];

  PayPlan _plan = subscriptionPlans[1];
  bool _paying = false;

  Future<void> _pay(AppState state) async {
    setState(() => _paying = true);
    final u = state.user;
    final r = await PaymentService.pay(
      context,
      plan: _plan,
      description: tr('{plan} subscription', {'plan': tr(_plan.title)}),
      name: u?.name ?? '',
      phone: u?.phone ?? '',
      email: u?.email ?? '',
      activeUntil: state.subscribed ? state.planUntil : null,
    );
    if (!mounted) return;
    setState(() => _paying = false);
    if (r == null) return;
    state.recordPayment(r);
    if (r.paid) {
      await openReceiptScreen(context, r);
      if (!mounted) return;
      showSnack(context, tr('Payment successful. Subscription is active.'));
    } else {
      showSnack(
        context,
        tr('Payment failed: {reason}', {'reason': tr(r.error ?? '')}),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final on = state.subscribed;
    final until = state.planUntil;
    return Scaffold(
      backgroundColor: ZColors.page,
      appBar: AppBar(
        title: Text(tr('Subscription')),
        actions: [
          IconButton(
            tooltip: tr('Payments'),
            icon: Icon(
              Icons.receipt_long_outlined,
              color: tintOr(Icons.receipt_long_outlined, ZColors.primary),
            ),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PaymentsScreen()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        children: [
          ZCard(
            color: on ? ZColors.brand : null,
            child: Row(
              children: [
                IconChip(
                  Icons.workspace_premium_outlined,
                  size: 26,
                  color: on ? const Color(0xFFF9A825) : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        on ? tr('Subscription active') : tr('Free plan'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: on ? Colors.white : null,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        on
                            ? until == null
                                  ? tr('You can see numbers and call sellers.')
                                  : tr('Active till {date}', {
                                      'date': formatDate(until),
                                    })
                            : tr(
                                'You can chat with sellers. Numbers are hidden.',
                              ),
                        style: TextStyle(
                          color: on ? Colors.white70 : ZColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SectionHeader(title: tr('With a subscription')),
          ZGroup(
            indent: 56,
            children: [
              for (final (icon, text) in _benefits)
                ListTile(
                  dense: true,
                  leading: Icon(icon, color: tintOr(icon, ZColors.primary)),
                  title: Text(tr(text), style: const TextStyle(fontSize: 14)),
                ),
            ],
          ),
          SectionHeader(title: tr(on ? 'Extend your plan' : 'Choose a plan')),
          for (final p in subscriptionPlans)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _PlanCard(
                plan: p,
                selected: p.id == _plan.id,
                onTap: () => setState(() => _plan = p),
              ),
            ),
          if (on && until != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Text(
                tr(
                  'Added on to your current plan: active till {date} after paying.',
                  {'date': formatDate(until.add(Duration(days: _plan.days)))},
                ),
                style: TextStyle(fontSize: 12.5, color: ZColors.muted),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
            child: FilledButton(
              onPressed: _paying ? null : () => _pay(state),
              child: _paying
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      tr('Pay {amount}', {'amount': rupeeText(_plan.paise)}),
                    ),
            ),
          ),
          const RazorpayBadge(),
          if (PaymentService.testMode)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                tr('Test mode: no money is charged.'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFFE65100),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.selected,
    required this.onTap,
  });

  final PayPlan plan;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final perMonth = (plan.paise * 30 / plan.days).round();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Material(
        color: ZColors.card,
        borderRadius: BorderRadius.circular(kRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(kRadius),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(kRadius),
              border: Border.all(
                color: selected ? ZColors.teal : ZColors.cardBorder,
                width: selected ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: selected ? ZColors.teal : ZColors.muted,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr(plan.title),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (plan.days > 30)
                        Text(
                          tr('{amount} / month', {
                            'amount': rupeeText(perMonth),
                          }),
                          style: TextStyle(
                            fontSize: 12.5,
                            color: ZColors.muted,
                          ),
                        ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      rupeeText(plan.paise),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (plan.note != null)
                      Text(
                        tr(plan.note!),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2E9E4F),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
