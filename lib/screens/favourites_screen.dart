import 'package:flutter/material.dart';

import '../l10n/tr.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/car_cards.dart';
import '../widgets/common.dart';

/// Ads the user tapped the heart on. Opened from Home.
class FavouritesScreen extends StatelessWidget {
  const FavouritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final favs = state.favourites;
    return Scaffold(
      backgroundColor: ZColors.page,
      appBar: AppBar(title: Text(tr('Favourites'))),
      body: favs.isEmpty
          ? EmptyState(
              icon: Icons.favorite_border,
              title: tr("You haven't liked any ads yet"),
              message: tr('Tap the heart on any car to save it here.'),
              actionLabel: tr('Discover'),
              onAction: () {
                state.setTab(0);
                Navigator.pop(context);
              },
            )
          : ListView.builder(
              padding: const EdgeInsets.only(top: 12, bottom: 32),
              itemCount: favs.length,
              itemBuilder: (_, i) => CarListCard(car: favs[i]),
            ),
    );
  }
}
