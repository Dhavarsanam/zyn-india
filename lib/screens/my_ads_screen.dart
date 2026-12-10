import 'package:flutter/material.dart';

import '../models/car.dart';
import '../services/launcher.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/car_image.dart';
import '../widgets/common.dart';
import 'sell_screen.dart';
import '../l10n/tr.dart';

class MyAdsScreen extends StatelessWidget {
  const MyAdsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ZColors.page,
      appBar: AppBar(title: Text(tr('My Ads'), style: tabTitleStyle)),
      body: const _AdsTab(),
    );
  }
}

class _AdsTab extends StatelessWidget {
  const _AdsTab();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final ads = state.myAds;
    final draft = state.sellDraft;
    final draftCard = draft == null ? null : _DraftCard(draft: draft);
    if (ads.isEmpty && draftCard != null) {
      return ListView(
        padding: const EdgeInsets.only(top: 12, bottom: 100),
        children: [draftCard],
      );
    }
    if (ads.isEmpty) {
      return EmptyState(
        icon: Icons.sell_outlined,
        title: tr("You haven't listed anything yet"),
        message: tr('Let go of the car you no longer use — sell it on ZYN!'),
        actionLabel: tr('Start selling'),
        onAction: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const SellScreen()),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.only(top: 12, bottom: 100),
      children: [
        ?draftCard,
        for (final c in ads) _MyAdCard(car: c),
      ],
    );
  }
}

/// "Continue your draft" — reopens the unfinished Sell form.
class _DraftCard extends StatelessWidget {
  const _DraftCard({required this.draft});

  final Map<String, dynamic> draft;

  @override
  Widget build(BuildContext context) {
    final type = ListingType.values.asNameMap()[draft['type']];
    final title =
        [
              draft['title'],
              [draft['brand'], draft['model']].whereType<String>().join(' '),
              draft['bodyType'],
            ]
            .whereType<String>()
            .map((t) => t.trim())
            .firstWhere((t) => t.isNotEmpty, orElse: () => tr('Untitled ad'));
    final photos = (draft['photos'] as List?)?.length ?? 0;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: ZColors.teal, width: 1.5),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: ZColors.tealLight,
          child: Icon(type?.icon ?? Icons.edit_note, color: ZColors.primary),
        ),
        title: Text(
          tr('Continue your draft'),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          '$title • ${tr('{n} photos', {'n': photos})} • '
          '${timeAgo(DateTime.parse(draft['savedAt'] as String))}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const SellScreen()),
        ),
      ),
    );
  }
}

/// ACTIVE, UNDER REVIEW or NOT APPROVED, with a line saying what it means.
class _ReviewStatus extends StatelessWidget {
  const _ReviewStatus({required this.car, required this.days});

  final Car car;
  final int days;

  @override
  Widget build(BuildContext context) {
    final editing = AppScope.of(context).pendingEditFor(car.id) != null;
    final (label, color, note) = switch (car.review) {
      'pending' => (
        'UNDER REVIEW',
        const Color(0xFFFB8C00),
        tr('Waiting for ZYN team approval. Buyers can\'t see it yet.'),
      ),
      'rejected' => (
        'NOT APPROVED',
        const Color(0xFFE53935),
        tr('{reason}. Edit the ad and send it again.', {
          'reason': tr(car.rejectReason),
        }),
      ),
      _ => (
        'ACTIVE',
        ZColors.success,
        editing
            ? tr('Your changes are waiting for approval.')
            : days == 0
            ? tr('Live since today')
            : days == 1
            ? tr('Live for 1 day')
            : tr('Live for {n} days', {'n': days}),
      ),
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            tr(label),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            note,
            style: TextStyle(
              fontSize: 12,
              color: car.review == 'rejected'
                  ? const Color(0xFFC62828)
                  : ZColors.muted,
            ),
          ),
        ),
      ],
    );
  }
}

class _MyAdCard extends StatelessWidget {
  const _MyAdCard({required this.car});

  final Car car;

  /// Opens the latest version: changes still waiting for approval, else
  /// the live ad — so the form never shows an older copy.
  void _edit(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => SellScreen(
        editing: AppScope.read(context).pendingEditFor(car.id) ?? car,
      ),
    ),
  );

  Future<void> _markSold(BuildContext context) async {
    final ok = await confirm(
      context,
      title: tr('Mark as sold?'),
      message: tr('"{title}" will be removed from ZYN.', {'title': car.title}),
      action: tr('Mark as sold'),
    );
    if (ok && context.mounted) {
      AppScope.read(context).markSold(car);
      showSnack(context, tr('Congrats on selling your car! 🎉'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final days = DateTime.now().difference(car.postedAt).inDays;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      decoration: BoxDecoration(
        color: ZColors.card,
        borderRadius: BorderRadius.circular(kRadius),
        border: Border.all(color: ZColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(12, 4, 0, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    tr('POSTED: {date}', {
                      'date': formatDate(car.postedAt).toUpperCase(),
                    }),
                    style: TextStyle(
                      fontSize: 11,
                      color: ZColors.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Builder(
                  builder: (ctx) => PopupMenuButton<String>(
                    onSelected: (v) {
                      switch (v) {
                        case 'edit':
                          _edit(context);
                        case 'share':
                          Launcher.shareCar(ctx, car);
                        default:
                          _markSold(context);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(value: 'edit', child: Text(tr('Edit ad'))),
                      PopupMenuItem(
                        value: 'share',
                        child: Text(tr('Share ad')),
                      ),
                      PopupMenuItem(
                        value: 'sold',
                        child: Text(tr('Mark as sold')),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: () => openCar(context, car),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: SizedBox(
                      width: 84,
                      height: 68,
                      child: CarImage(car: car),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          car.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          priceText(car),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${car.photos.length == 1 ? tr('1 photo') : tr('{n} photos', {'n': car.photos.length})} • ${car.location}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: ZColors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
            child: _ReviewStatus(car: car, days: days),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                    ),
                    onPressed: () => _markSold(context),
                    child: Text(tr('Mark as sold')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 40),
                    ),
                    onPressed: () => _edit(context),
                    child: Text(tr('Edit ad')),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
