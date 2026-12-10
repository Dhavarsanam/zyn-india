import 'package:flutter/material.dart';

import '../l10n/tr.dart';
import '../models/car.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/car_image.dart';
import '../widgets/common.dart';

/// Reasons the admin picks from, as on the admin panel's Approvals page.
const rejectReasons = [
  'Looks like a scam or bait price',
  'Phone number in the text',
  'Wrong or misleading details',
  'Photos are unclear or not of the item',
  'Duplicate ad',
];

/// Stand-in for the admin panel until the apps share the ZYN server: lets
/// you approve or reject what is waiting, to try the review flow.
class AdminReviewDemoScreen extends StatelessWidget {
  const AdminReviewDemoScreen({super.key});

  Future<String?> _reason(BuildContext context) =>
      pickOption(context, 'Why reject?', [
        for (final r in rejectReasons) tr(r),
      ]).then(
        (picked) => picked == null
            ? null
            : rejectReasons.firstWhere((r) => tr(r) == picked),
      );

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final ads = state.adsInReview;
    final edits = state.editsInReview;
    final profile = state.pendingProfile;
    final empty = ads.isEmpty && edits.isEmpty && profile == null;

    Widget actions({
      required VoidCallback approve,
      required ValueChanged<String> reject,
    }) => Row(
      children: [
        Expanded(
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)),
            onPressed: () async {
              final r = await _reason(context);
              if (r != null) reject(r);
            },
            child: Text(tr('Reject')),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 42)),
            onPressed: approve,
            child: Text(tr('Approve')),
          ),
        ),
      ],
    );

    Widget adCard(Car car, String kind, Widget footer) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ZCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 72,
                    height: 60,
                    child: CarImage(car: car),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ReviewTag(kind),
                      const SizedBox(height: 4),
                      Text(
                        car.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        priceText(car),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            footer,
          ],
        ),
      ),
    );

    return Scaffold(
      backgroundColor: ZColors.page,
      appBar: AppBar(title: Text(tr('Admin approval (demo)'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          ZCard(
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            padding: const EdgeInsets.all(12),
            color: ZColors.tealLight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const IconChip(Icons.info_outline),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    tr(
                      'The ZYN team checks new ads, ad edits and name or phone changes on the admin panel. Until the app is connected to it, approve or reject them here to try it out.',
                    ),
                    style: const TextStyle(fontSize: 12.5, height: 1.35),
                  ),
                ),
              ],
            ),
          ),
          if (empty)
            Padding(
              padding: const EdgeInsets.only(top: 80),
              child: EmptyState(
                icon: Icons.fact_check_outlined,
                title: tr('Nothing waiting for approval'),
                message: tr(
                  'New ads, ad edits and profile changes show up here.',
                ),
              ),
            ),
          if (ads.isNotEmpty || edits.isNotEmpty)
            SectionHeader(title: tr('Ads')),
          for (final car in ads)
            adCard(
              car,
              car.isRent ? 'Rent listing' : 'New ad',
              actions(
                approve: () => state.approveAd(car.id),
                reject: (r) => state.rejectAd(car.id, r),
              ),
            ),
          for (final edit in edits)
            adCard(
              edit,
              'Ad edit',
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (state.myAds.where((c) => c.id == edit.id).firstOrNull
                      case final live?)
                    if (live.price != edit.price)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          tr('Price: {old} → {new}', {
                            'old': formatPrice(live.price),
                            'new': formatPrice(edit.price),
                          }),
                          style: TextStyle(color: ZColors.muted),
                        ),
                      ),
                  actions(
                    approve: () => state.approveEdit(edit.id),
                    reject: (r) => state.rejectEdit(edit.id, r),
                  ),
                ],
              ),
            ),
          if (profile != null) ...[
            SectionHeader(title: tr('Profile')),
            ZCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: ReviewTag('Profile change'),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${state.user?.name} → ${profile['name']}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (profile['phone'] != state.user?.phone)
                    Text(
                      '+91 ${state.user?.phone} → +91 ${profile['phone']}',
                      style: TextStyle(color: ZColors.muted),
                    ),
                  const SizedBox(height: 12),
                  actions(
                    approve: state.approveProfile,
                    reject: state.rejectProfile,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Small orange tag naming what kind of request this is.
class ReviewTag extends StatelessWidget {
  const ReviewTag(this.text, {super.key, this.color = const Color(0xFFFB8C00)});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: ZColors.dark ? 0.25 : 0.12),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        tr(text).toUpperCase(),
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.3,
          color: ZColors.dark ? Color.lerp(color, Colors.white, 0.35) : color,
        ),
      ),
    );
  }
}
