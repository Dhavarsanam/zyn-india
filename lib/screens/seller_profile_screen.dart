import 'package:flutter/material.dart';

import '../models/car.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/car_cards.dart';
import '../widgets/common.dart';
import '../l10n/tr.dart';

class SellerProfileScreen extends StatelessWidget {
  const SellerProfileScreen({
    super.key,
    required this.sellerId,
    required this.sellerName,
    required this.sellerSince,
    required this.sellerType,
  });

  final String sellerId;
  final String sellerName;
  final String sellerSince;
  final String sellerType;

  bool get _isMe => sellerId == Car.myId;

  Future<void> _writeReview(BuildContext context) async {
    final result = await showModalBottomSheet<(int, String)>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ReviewSheet(sellerName: sellerName),
    );
    if (result == null || !context.mounted) return;
    AppScope.read(context).addReview(sellerId, result.$1, result.$2);
    showSnack(context, tr('Thanks for your review!'));
  }

  Future<void> _block(BuildContext context) async {
    final ok = await confirm(
      context,
      title: tr('Block {name}?', {'name': sellerName}),
      message: tr(
        'Their ads and chats will be hidden. You can unblock them from Settings.',
      ),
      action: tr('Block'),
    );
    if (!ok || !context.mounted) return;
    AppScope.read(context).blockSeller(sellerId, sellerName);
    showSnack(context, tr('{name} blocked', {'name': sellerName}));
    Navigator.popUntil(context, (r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final ads = _isMe ? state.myAds : state.sellerCars(sellerId);
    final reviews = state.reviewsFor(sellerId);
    final rating = state.ratingFor(sellerId);

    return Scaffold(
      backgroundColor: ZColors.page,
      appBar: AppBar(
        title: Text(tr('Seller profile')),
        actions: [
          if (!_isMe)
            PopupMenuButton<String>(
              onSelected: (_) => _block(context),
              itemBuilder: (_) => [
                PopupMenuItem(value: 'block', child: Text(tr('Block seller'))),
              ],
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          ZCard(
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Row(
              children: [
                UserAvatar(
                  name: sellerName,
                  photoPath: _isMe ? state.user?.avatarPath : null,
                  radius: 36,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sellerName,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      SellerTypeTag(type: sellerType),
                      const SizedBox(height: 6),
                      Text(
                        tr('Member since {date}', {'date': sellerSince}),
                        style: TextStyle(color: ZColors.muted),
                      ),
                      const SizedBox(height: 4),
                      if (rating != null)
                        Row(
                          children: [
                            RatingStars(rating: rating),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                '${rating.toStringAsFixed(1)} • ${reviews.length == 1 ? tr('1 review') : tr('{n} reviews', {'n': reviews.length})}',
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SectionHeader(title: tr('Ads ({n})', {'n': ads.length})),
          if (ads.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                tr('No active ads'),
                style: TextStyle(color: ZColors.muted),
              ),
            )
          else
            for (final c in ads) CarListCard(car: c),
          SectionHeader(
            title: tr('Reviews'),
            actionLabel: _isMe ? null : tr('Write a review'),
            onAction: () => _writeReview(context),
          ),
          if (reviews.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                _isMe
                    ? tr('Reviews from buyers will appear here.')
                    : tr(
                        'No reviews yet. Bought from or met this seller? Share your experience.',
                      ),
                style: TextStyle(color: ZColors.muted),
              ),
            )
          else
            for (final r in reviews)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: ZColors.card,
                  borderRadius: BorderRadius.circular(kRadius),
                  border: Border.all(color: ZColors.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        RatingStars(rating: r.rating.toDouble()),
                        const Spacer(),
                        Text(
                          formatDate(r.date),
                          style: TextStyle(fontSize: 11, color: ZColors.muted),
                        ),
                      ],
                    ),
                    if (r.text.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(r.text),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      '— ${r.author}',
                      style: TextStyle(fontSize: 12, color: ZColors.muted),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _ReviewSheet extends StatefulWidget {
  const _ReviewSheet({required this.sellerName});

  final String sellerName;

  @override
  State<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<_ReviewSheet> {
  int _rating = 0;
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        MediaQuery.viewInsetsOf(context).bottom + 16,
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('Rate {name}', {'name': widget.sellerName}),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            Center(
              child: RatingStars(
                rating: _rating.toDouble(),
                size: 40,
                onChanged: (v) => setState(() => _rating = v),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _text,
              maxLines: 3,
              maxLength: 300,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: tr('Your experience (optional)'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _rating == 0
                    ? null
                    : () =>
                          Navigator.pop(context, (_rating, _text.text.trim())),
                child: Text(tr('Submit review')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
