import 'package:flutter/material.dart';

import '../l10n/tr.dart';
import '../models/car.dart';
import '../payments/ad_pricing.dart';
import '../payments/payment_service.dart';
import '../payments/receipt_screen.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/car_image.dart';
import '../widgets/common.dart';

/// Last step of selling, as on OLX: post free while the month's free ads
/// last, otherwise pay for the post; Featured is an optional extra.
///
/// Pops `true` once the ad is posted. Closing it posts nothing, and the
/// sell draft stays.
class AdCheckoutScreen extends StatefulWidget {
  const AdCheckoutScreen({super.key, required this.car});

  final Car car;

  @override
  State<AdCheckoutScreen> createState() => _AdCheckoutScreenState();
}

class _AdCheckoutScreenState extends State<AdCheckoutScreen> {
  bool _featured = false;
  bool _busy = false;

  ListingType get _type => widget.car.type;

  Future<void> _post(AppState state) async {
    final needPost = state.freeAdsLeft(_type) == 0;
    final plan = adCheckoutPlan(_type, post: needPost, featured: _featured);
    PaymentRecord? receipt;
    if (plan.paise > 0) {
      setState(() => _busy = true);
      final u = state.user;
      final r = await PaymentService.pay(
        context,
        plan: plan,
        description: tr(plan.title),
        name: u?.name ?? '',
        phone: u?.phone ?? '',
        email: u?.email ?? '',
      );
      if (!mounted) return;
      setState(() => _busy = false);
      if (r == null) return;
      state.recordPayment(r);
      if (!r.paid) {
        showSnack(
          context,
          tr('Payment failed: {reason}', {'reason': tr(r.error ?? '')}),
        );
        return;
      }
      receipt = r;
    }
    state.postAd(widget.car);
    state.logAdPost(_type, paid: needPost);
    if (_featured) state.featureAd(widget.car.id, featuredPlan.days);
    // Post first, then show the receipt, so the ad is live even if the
    // app is closed on the receipt.
    if (receipt != null && mounted) await openReceiptScreen(context, receipt);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final limit = freeAdsPerMonth[_type]!;
    final left = state.freeAdsLeft(_type);
    final post = adPostPlan(_type);
    final total = adCheckoutPlan(
      _type,
      post: left == 0,
      featured: _featured,
    ).paise;
    final kind = tr(_type.singular);

    return Scaffold(
      backgroundColor: ZColors.page,
      appBar: AppBar(title: Text(tr('Post your ad'))),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          ZCard(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 72,
                    height: 56,
                    child: CarImage(car: widget.car),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.car.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        priceText(widget.car),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SectionHeader(title: tr('Ad post')),
          ZCard(
            child: left > 0
                ? _Line(
                    icon: Icons.check_circle_outline,
                    title: tr('Free ad'),
                    subtitle: tr(
                      '{left} of {limit} free {kind} ads left this month',
                      {'left': left, 'limit': limit, 'kind': kind},
                    ),
                    amount: tr('FREE'),
                    amountColor: const Color(0xFF2E9E4F),
                  )
                : _Line(
                    icon: Icons.sell_outlined,
                    title: tr('Post this ad'),
                    subtitle: tr(
                      'Free {kind} ads used this month ({limit} of {limit}). Live for {days} days.',
                      {'limit': limit, 'kind': kind, 'days': adDays},
                    ),
                    amount: rupeeText(post.paise),
                  ),
          ),
          SectionHeader(title: tr('Sell faster (optional)')),
          ZCard(
            padding: EdgeInsets.zero,
            color: _featured ? ZColors.tealLight : null,
            onTap: () => setState(() => _featured = !_featured),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 16, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: _featured,
                    onChanged: (v) => setState(() => _featured = v ?? false),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                tr('Feature this ad'),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Text(
                              rupeeText(featuredPlan.paise),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        for (final b in [
                          'Shown at the top of search and category lists',
                          'FEATURED badge on your ad',
                          'Up to 10x more views',
                        ])
                          Padding(
                            padding: const EdgeInsets.only(bottom: 3),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.check,
                                  size: 16,
                                  color: Color(0xFF2E9E4F),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    tr(b),
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        Text(
                          tr('For {days} days from when the ad goes live', {
                            'days': featuredPlan.days,
                          }),
                          style: TextStyle(fontSize: 12, color: ZColors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Text(
                  tr('Total'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Text(
                  total == 0 ? tr('FREE') : rupeeText(total),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: total == 0 ? const Color(0xFF2E9E4F) : null,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: FilledButton(
              onPressed: _busy ? null : () => _post(state),
              child: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      total == 0
                          ? tr('Post ad')
                          : tr('Pay {amount} & post ad', {
                              'amount': rupeeText(total),
                            }),
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            child: Text(
              tr('The ZYN team checks every ad before it goes live.'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: ZColors.muted),
            ),
          ),
          if (total > 0) ...[
            const RazorpayBadge(),
            if (PaymentService.testMode)
              Padding(
                padding: const EdgeInsets.only(top: 6),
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
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.amount,
    this.amountColor,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String amount;
  final Color? amountColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconChip(icon),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12.5, color: ZColors.muted),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          amount,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: amountColor,
          ),
        ),
      ],
    );
  }
}
