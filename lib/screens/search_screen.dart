import 'package:flutter/material.dart';

import '../data/dummy_data.dart';
import '../models/car_filter.dart';
import '../models/car.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/premium.dart';
import 'category_screen.dart';
import 'results_screen.dart';
import 'seller_profile_screen.dart';
import '../l10n/tr.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit(String q) {
    q = q.trim();
    if (q.isNotEmpty) AppScope.read(context).addRecentSearch(q);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ResultsScreen(filter: CarFilter(query: q)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final q = _ctrl.text.trim().toLowerCase();

    final suggestions = <String>{
      for (final b in brands)
        if (q.isNotEmpty && b.name.toLowerCase().contains(q)) b.name,
      for (final c in state.cars)
        if (q.isNotEmpty &&
            c.brand.isNotEmpty &&
            '${c.brand} ${c.model}'.toLowerCase().contains(q))
          '${c.brand} ${c.model}',
    }.take(8).toList();

    // Dealers and sellers whose name matches, with how many ads they have.
    final sellers = <String, List<Car>>{};
    if (q.isNotEmpty) {
      for (final c in state.cars) {
        if (c.sellerName.toLowerCase().contains(q)) {
          (sellers[c.sellerId] ??= []).add(c);
        }
      }
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _ctrl,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: (_) => setState(() {}),
          onSubmitted: _submit,
          decoration: InputDecoration(
            hintText: tr('Find cars, brands, dealers...'),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
          ),
        ),
        actions: [
          if (_ctrl.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => setState(_ctrl.clear),
            ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(),
        ),
      ),
      body: ListView(
        children: q.isEmpty
            ? [
                // Browse by category: one tap to each category page.
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    tr('BROWSE CATEGORIES'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                      color: ZColors.muted,
                    ),
                  ),
                ),
                SizedBox(
                  height: 92,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    children: [
                      for (final t in ListingType.values)
                        _CategoryBubble(
                          type: t,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CategoryScreen(type: t),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const Divider(height: 24),
                ListTile(
                  leading: Icon(
                    Icons.directions_car_filled_outlined,
                    color: tintOr(
                      Icons.directions_car_filled_outlined,
                      ZColors.muted,
                    ),
                  ),
                  title: Text(
                    tr('Browse all cars'),
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _submit(''),
                ),
                if (state.recentSearches.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            tr('RECENT SEARCHES'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: ZColors.muted,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: state.clearRecentSearches,
                          child: Text(tr('Clear')),
                        ),
                      ],
                    ),
                  ),
                  for (final r in state.recentSearches)
                    ListTile(
                      leading: Icon(
                        Icons.history,
                        color: tintOr(Icons.history, ZColors.muted),
                      ),
                      title: Text(r),
                      onTap: () => _submit(r),
                    ),
                ],
                Padding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 10),
                  child: Text(
                    tr('POPULAR SEARCHES'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: ZColors.muted,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final p in popularSearches)
                        ActionChip(
                          avatar: Icon(
                            Icons.trending_up,
                            size: 16,
                            color: tintOr(Icons.trending_up, ZColors.primary),
                          ),
                          label: Text(p),
                          onPressed: () => _submit(p),
                        ),
                    ],
                  ),
                ),
              ]
            : [
                ListTile(
                  leading: Icon(
                    Icons.search,
                    color: tintOr(Icons.search, ZColors.muted),
                  ),
                  title: Text(
                    tr('Search "{q}" in Cars', {'q': _ctrl.text.trim()}),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  onTap: () => _submit(_ctrl.text),
                ),
                for (final ads in sellers.values.take(5))
                  ListTile(
                    leading: Icon(
                      _sellerKind(ads) == 'Individual' ||
                              _sellerKind(ads) == 'Owner'
                          ? Icons.person_outline
                          : Icons.storefront_outlined,
                      color: tintOr(Icons.storefront_outlined, ZColors.muted),
                    ),
                    title: Text(ads.first.sellerName),
                    subtitle: Text(
                      '${tr(_sellerKind(ads))} · ${tr('{n} ads', {'n': ads.length})}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    // All of this seller's ads, with their profile.
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SellerProfileScreen(
                          sellerId: ads.first.sellerId,
                          sellerName: ads.first.sellerName,
                          sellerSince: ads.first.sellerSince,
                          sellerType: _sellerKind(ads),
                        ),
                      ),
                    ),
                  ),
                for (final s in suggestions)
                  ListTile(
                    leading: Icon(
                      Icons.directions_car_outlined,
                      color: tintOr(
                        Icons.directions_car_outlined,
                        ZColors.muted,
                      ),
                    ),
                    title: Text(s),
                    trailing: const Icon(Icons.north_west, size: 18),
                    onTap: () => _submit(s),
                  ),
              ],
      ),
    );
  }
}

/// A seller's label across their ads: businesses win over Individual /
/// Owner, Dealer first (a dealer may also list a plot as a builder).
String _sellerKind(List<Car> ads) {
  final kinds = {for (final c in ads) c.sellerType};
  for (final k in const ['Dealer', 'Builder', 'Agent', 'Owner']) {
    if (kinds.contains(k)) return k;
  }
  return ads.first.sellerType;
}

/// Round, tinted category button for the search page.
class _CategoryBubble extends StatelessWidget {
  const _CategoryBubble({required this.type, required this.onTap});

  final ListingType type;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = tintOr(type.icon, ZColors.teal);
    return PressScale(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: SizedBox(
          width: 76,
          child: Column(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      c.withValues(alpha: 0.18),
                      c.withValues(alpha: 0.30),
                    ],
                  ),
                ),
                child: Icon(type.icon, color: c, size: 26),
              ),
              const SizedBox(height: 6),
              Text(
                tr(type.plural),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
