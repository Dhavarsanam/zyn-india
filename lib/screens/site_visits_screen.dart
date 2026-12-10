import 'package:flutter/material.dart';

import '../models/car.dart';
import '../models/extras.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/car_image.dart';
import '../widgets/common.dart';
import 'chat_detail_screen.dart';
import '../l10n/tr.dart';

class SiteVisitsScreen extends StatelessWidget {
  const SiteVisitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final upcoming = state.bookings.where((b) => b.isUpcoming).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final past = state.bookings.where((b) => !b.isUpcoming).toList();

    return Scaffold(
      backgroundColor: ZColors.page,
      appBar: AppBar(title: Text(tr('My site visits'))),
      body: state.bookings.isEmpty
          ? EmptyState(
              icon: Icons.event_available_outlined,
              title: tr('No site visits yet'),
              message: tr(
                'Open any property and tap "Book a site visit" to request a slot.',
              ),
              actionLabel: tr('Browse properties'),
              onAction: () {
                state.setHomeType(ListingType.land);
                state.setTab(0);
                Navigator.pop(context);
              },
            )
          : ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                if (upcoming.isNotEmpty) ...[
                  SectionHeader(title: tr('Upcoming')),
                  for (final b in upcoming) _BookingCard(booking: b),
                ],
                if (past.isNotEmpty) ...[
                  SectionHeader(title: tr('Past & cancelled')),
                  for (final b in past) _BookingCard(booking: b),
                ],
              ],
            ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({required this.booking});

  final SiteVisitBooking booking;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    final b = booking;
    final cancelled = b.status == BookingStatus.cancelled;
    final (String label, Color color) = cancelled
        ? ('CANCELLED', Colors.red)
        : b.isUpcoming
        ? ('REQUESTED', ZColors.blue)
        : ('COMPLETED', ZColors.muted);

    return Container(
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
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  width: 72,
                  height: 56,
                  child: CarImage(car: b.car),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      b.car.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${formatDate(b.date)} • ${b.slot}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      b.car.location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: ZColors.muted),
                    ),
                  ],
                ),
              ),
              Text(
                tr(label),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
          if (b.note.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              tr('Note: {note}', {'note': b.note}),
              style: const TextStyle(fontSize: 12),
            ),
          ],
          if (b.isUpcoming) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 38),
                    ),
                    onPressed: () async {
                      final ok = await confirm(
                        context,
                        title: tr('Cancel site visit?'),
                        message: tr(
                          'The seller will see a cancellation message in your chat.',
                        ),
                        action: tr('Cancel site visit'),
                      );
                      if (ok) state.cancelBooking(b);
                    },
                    child: Text(tr('Cancel')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 38),
                    ),
                    onPressed: () {
                      final conv = state.openChat(b.car);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatDetailScreen(conversation: conv),
                        ),
                      );
                    },
                    child: Text(tr('Open chat')),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
