import 'package:flutter/material.dart';

import '../data/dummy_data.dart';
import '../models/car.dart';
import '../models/car_filter.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/car_cards.dart';
import '../widgets/common.dart';
import '../widgets/osm_map.dart';
import 'filter_screen.dart';
import 'search_screen.dart';
import '../l10n/tr.dart';

class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key, required this.filter, this.title});

  final CarFilter filter;
  final String? title;

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  late CarFilter _filter = widget.filter.copy();
  bool _showMap = false;

  String get _title {
    if (_filter.query.trim().isNotEmpty) return '"${_filter.query.trim()}"';
    if (widget.title != null) return widget.title!;
    if (_filter.brands.length == 1) return _filter.brands.first;
    final body = _filter.bodyType;
    if (body != null) return tr(body);
    return switch (_filter.type) {
      ListingType.bike => tr('All Bikes'),
      ListingType.car => tr('All Cars'),
      ListingType.phone => tr('All Phones'),
      ListingType.electronics => tr('All Electronics'),
      ListingType.land => tr('All Land'),
      null => tr('All vehicles'),
    };
  }

  Future<void> _openFilters() async {
    final result = await Navigator.push<CarFilter>(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => FilterScreen(filter: _filter),
      ),
    );
    if (result != null) setState(() => _filter = result);
  }

  Future<void> _toggleSaved() async {
    final state = AppScope.read(context);
    final existing = state.findSavedSearch(_filter);
    if (existing != null) {
      state.deleteSavedSearch(existing);
      showSnack(context, tr('Removed from saved searches'));
      return;
    }
    final name = await promptText(
      context,
      title: tr('Save this search'),
      label: tr('Name'),
      initial: _title.replaceAll('"', ''),
      action: tr('Save'),
    );
    if (name == null || name.isEmpty || !mounted) return;
    state.saveSearch(name, _filter);
    showSnack(context, tr('Saved — find it in Account › Saved searches'));
  }

  Future<void> _openSort() async {
    final sort = await showModalBottomSheet<SortBy>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                tr('Sort by'),
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
            ),
            for (final s in SortBy.forType(_filter.type))
              ListTile(
                title: Text(tr(s.label)),
                trailing: s == _filter.sort
                    ? const Icon(Icons.check, color: ZColors.success)
                    : null,
                onTap: () => Navigator.pop(ctx, s),
              ),
          ],
        ),
      ),
    );
    if (sort != null) setState(() => _filter.sort = sort);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final results = _filter.apply(state.cars, origin: state.origin);
    final active = _filter.activeCount;
    // Buy / rent split, e.g. Maruti Suzuki cars for rent only.
    final type = _filter.type;
    final canRent = type == null || rentPeriodsFor(type).isNotEmpty;
    int countFor(bool? rent) =>
        (_filter.copy()..forRent = rent).apply(state.cars).length;
    final rentCount = canRent ? countFor(true) : 0;
    final showSplit = canRent && rentCount > 0;

    return Scaffold(
      backgroundColor: ZColors.page,
      appBar: AppBar(
        title: Text(_title),
        actions: [
          IconButton(
            tooltip: state.findSavedSearch(_filter) == null
                ? tr('Save search')
                : tr('Remove saved search'),
            icon: Icon(
              state.findSavedSearch(_filter) == null
                  ? Icons.bookmark_border
                  : Icons.bookmark,
              color: tintOr(Icons.bookmark, ZColors.primary),
            ),
            onPressed: _toggleSaved,
          ),
          IconButton(
            tooltip: _showMap ? tr('List view') : tr('Map view'),
            icon: Icon(_showMap ? Icons.view_list : Icons.map_outlined),
            onPressed: () => setState(() => _showMap = !_showMap),
          ),
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SearchScreen()),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(showSplit ? 100 : 52),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Column(
              children: [
                Row(
                  children: [
                    // Scrolls sideways when labels are long (e.g. Tamil).
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _ToolButton(
                              icon: Icons.tune,
                              label: active > 0
                                  ? tr('Filters ({n})', {'n': active})
                                  : tr('Filters'),
                              highlighted: active > 0,
                              onTap: _openFilters,
                            ),
                            const SizedBox(width: 8),
                            _ToolButton(
                              icon: Icons.swap_vert,
                              label: tr('Sort'),
                              onTap: _openSort,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      tr('{n} ads', {'n': results.length}),
                      style: TextStyle(
                        color: ZColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                if (showSplit) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final (rent, label) in <(bool?, String)>[
                            (null, 'All'),
                            (false, 'For sale'),
                            (true, 'For rent'),
                          ]) ...[
                            ChoiceChip(
                              label: Text(
                                '${tr(label)} (${rent == true ? rentCount : countFor(rent)})',
                              ),
                              selected: _filter.forRent == rent,
                              onSelected: (_) =>
                                  setState(() => _filter.forRent = rent),
                            ),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      body: results.isEmpty
          ? EmptyState(
              icon: Icons.search_off,
              title: tr('No results found'),
              message: tr(
                'Try changing your filters or search for something else.',
              ),
              actionLabel: tr('Clear filters'),
              onAction: () => setState(() => _filter = CarFilter()),
            )
          : _showMap
          ? CarsMapView(
              key: ValueKey(results.map((c) => c.id).join()),
              cars: results,
            )
          : ListView.builder(
              padding: const EdgeInsets.only(top: 10, bottom: 24),
              itemCount: results.length,
              itemBuilder: (_, i) => CarListCard(car: results[i]),
            ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18, color: tintOr(icon, ZColors.primary)),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 36),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        backgroundColor: highlighted ? ZColors.tealLight : ZColors.card,
        side: BorderSide(
          color: highlighted ? ZColors.primary : ZColors.border,
          width: 1.5,
        ),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
      ),
    );
  }
}
