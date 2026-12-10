import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import 'rent_request_screen.dart';
import 'site_visits_screen.dart';
import '../l10n/tr.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const _icons = <String, IconData>{
    'posted': Icons.campaign_outlined,
    'edited': Icons.edit_outlined,
    'sold': Icons.check_circle_outline,
    'testDrive': Icons.event_available_outlined,
    'rent': Icons.car_rental_outlined,
    'approval': Icons.fact_check_outlined,
    'payment': Icons.receipt_long_outlined,
  };

  /// Unread state captured on open, so new items stay highlighted this visit.
  late final Set<int> _unread;

  @override
  void initState() {
    super.initState();
    final state = AppScope.read(context);
    _unread = {
      for (final (i, n) in state.notifications.indexed)
        if (!n.read) i,
    };
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) state.markNotificationsRead();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final items = state.notifications;

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Notifications')),
        actions: [
          if (items.isNotEmpty)
            TextButton(
              onPressed: state.clearNotifications,
              child: Text(tr('Clear')),
            ),
        ],
      ),
      body: items.isEmpty
          ? EmptyState(
              icon: Icons.notifications_none,
              title: tr('No notifications'),
              message: tr(
                'Updates about your ads, rent requests and site visits will show up here.',
              ),
            )
          : ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (_, i) {
                final n = items[i];
                final car = n.carId == null ? null : state.carById(n.carId!);
                return ListTile(
                  tileColor: _unread.contains(i) ? ZColors.tealLight : null,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  leading: CircleAvatar(
                    backgroundColor: ZColors.tealLight,
                    child: Icon(
                      _icons[n.kind] ?? Icons.notifications_none,
                      color: tintOr(
                        _icons[n.kind] ?? Icons.notifications_none,
                        ZColors.primary,
                      ),
                    ),
                  ),
                  title: Text(
                    n.title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(n.body),
                  trailing: Text(
                    chatTime(n.time),
                    style: TextStyle(fontSize: 11, color: ZColors.muted),
                  ),
                  onTap: n.kind == 'testDrive'
                      ? () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SiteVisitsScreen(),
                          ),
                        )
                      : n.kind == 'rent'
                      ? () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RentRequestsScreen(),
                          ),
                        )
                      : car == null
                      ? null
                      : () => openCar(context, car),
                );
              },
            ),
    );
  }
}
