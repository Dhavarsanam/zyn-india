import 'package:flutter/material.dart';

import '../models/car_filter.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import 'results_screen.dart';
import '../l10n/tr.dart';

class SavedSearchesScreen extends StatelessWidget {
  const SavedSearchesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final searches = state.savedSearches;

    return Scaffold(
      appBar: AppBar(title: Text(tr('Saved searches'))),
      body: searches.isEmpty
          ? EmptyState(
              icon: Icons.bookmark_border,
              title: tr('No saved searches'),
              message: tr(
                'Search or filter cars, then tap the bookmark icon to save it. We\'ll show you how many new ads match.',
              ),
              actionLabel: tr('Browse cars'),
              onAction: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ResultsScreen(filter: CarFilter()),
                ),
              ),
            )
          : ListView.separated(
              itemCount: searches.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (_, i) {
                final s = searches[i];
                final total = state.matchesFor(s).length;
                final fresh = state.newMatches(s);
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  leading: CircleAvatar(
                    backgroundColor: ZColors.tealLight,
                    child: Icon(
                      Icons.bookmark,
                      color: tintOr(Icons.bookmark, ZColors.primary),
                    ),
                  ),
                  title: Text(
                    s.name,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    '${s.filter.summary(formatLakh)}\n${total == 1 ? tr('1 ad') : tr('{n} ads', {'n': total})}',
                  ),
                  isThreeLine: true,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (fresh > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: ZColors.success,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            tr('{n} new', {'n': fresh}),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      IconButton(
                        tooltip: tr('Delete'),
                        icon: Icon(
                          Icons.delete_outline,
                          color: tintOr(Icons.delete_outline, ZColors.primary),
                        ),
                        onPressed: () async {
                          final ok = await confirm(
                            context,
                            title: tr('Delete saved search?'),
                            message: tr('"{name}" will be removed.', {
                              'name': s.name,
                            }),
                            action: tr('Delete'),
                          );
                          if (ok) state.deleteSavedSearch(s);
                        },
                      ),
                    ],
                  ),
                  onTap: () {
                    state.markSearchSeen(s);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            ResultsScreen(filter: s.filter, title: s.name),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
