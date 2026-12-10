import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/dummy_data.dart';
import '../models/car.dart';
import '../models/car_filter.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/car_cards.dart';
import '../widgets/common.dart';
import 'brands_screen.dart';
import 'car_detail_screen.dart' show EmiCalculator;
import 'filter_screen.dart';
import 'results_screen.dart';
import 'search_screen.dart';
import '../l10n/tr.dart';

/// Words and options that change with the category.
typedef _Words = ({
  String buy,
  String rent,
  String forSale,
  String hero,
  String tools,
  String sell,
  String loan,
  String price,
  int defaultPrice,
});

_Words _wordsFor(ListingType t) => switch (t) {
  ListingType.car => (
    buy: 'Buy a car',
    rent: 'Rent a car',
    forSale: 'Cars for sale',
    hero: 'Find your next car',
    tools: 'Car tools',
    sell: 'Sell your car',
    loan: 'Plan your car loan',
    price: 'Car price',
    defaultPrice: 600000,
  ),
  ListingType.bike => (
    buy: 'Buy a bike',
    rent: 'Rent a bike',
    forSale: 'Bikes for sale',
    hero: 'Find your next bike',
    tools: 'Bike tools',
    sell: 'Sell your bike',
    loan: 'Plan your bike loan',
    price: 'Bike price',
    defaultPrice: 100000,
  ),
  ListingType.phone => (
    buy: 'Buy a phone',
    rent: '',
    forSale: 'Phones for sale',
    hero: 'Find your next phone',
    tools: 'Phone tools',
    sell: 'Sell your phone',
    loan: '',
    price: '',
    defaultPrice: 0,
  ),
  ListingType.electronics => (
    buy: 'Buy electronics',
    rent: '',
    forSale: 'Electronics for sale',
    hero: 'Find your next gadget',
    tools: 'Electronics tools',
    sell: 'Sell your electronics',
    loan: '',
    price: '',
    defaultPrice: 0,
  ),
  ListingType.land => (
    buy: 'Buy property',
    rent: 'Rent land',
    forSale: 'Properties for sale',
    hero: 'Find your next property',
    tools: 'Property tools',
    sell: 'Sell your land',
    loan: 'Plan your land loan',
    price: 'Property price',
    defaultPrice: 3000000,
  ),
};

/// Everything for one category on a single page — opened from the category
/// tiles on Home.
class CategoryScreen extends StatelessWidget {
  const CategoryScreen({super.key, this.type = ListingType.car});

  final ListingType type;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final all = state.cars.where((c) => c.type == type).toList();
    final forSale = all.where((c) => !c.isRent).toList();
    final rentals = all.where((c) => c.isRent).toList();
    final recent = state.recentlyViewed.where((c) => c.type == type).toList();
    final near = state.gpsPoint == null
        ? <Car>[]
        : CarFilter(
            type: type,
            sort: SortBy.nearest,
            radiusKm: 50,
          ).apply(all, origin: state.gpsPoint).take(10).toList();
    // Brands that have ads here, busiest first; the grid shows 8.
    final counts = {
      for (final b in brandsFor(type))
        b.name: all.where((c) => c.brand == b.name).length,
    };
    final words = _wordsFor(type);
    final canRent = rentPeriodsFor(type).isNotEmpty;
    final brands = brandsFor(type).where((b) => counts[b.name]! > 0).toList()
      ..sort((a, b) => counts[b.name]!.compareTo(counts[a.name]!));
    final shownBrands = brands.take(8).toList();

    void open(CarFilter f, String title) => Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ResultsScreen(filter: f, title: title),
      ),
    );

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            title: Text(tr(type.plural)),
            actions: [
              IconButton(
                tooltip: tr('Search'),
                icon: const Icon(Icons.search),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SearchScreen()),
                ),
              ),
            ],
          ),
          // Filters and Sort always in reach at the top of the page.
          SliverPersistentHeader(
            pinned: true,
            delegate: _FilterSortBar(type: type),
          ),
          SliverToBoxAdapter(
            child: _Banner(
              type: type,
              forSale: forSale.length,
              rentals: rentals.length,
              hero: tr(words.hero),
              showRent: canRent,
            ),
          ),
          // Buy or rent.
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: _BigAction(
                      icon: Icons.shopping_bag_outlined,
                      title: tr(words.buy),
                      subtitle: tr('{n} for sale', {'n': forSale.length}),
                      onTap: () => open(
                        CarFilter(type: type, forRent: false),
                        tr(words.forSale),
                      ),
                    ),
                  ),
                  // Phones and electronics are sale-only.
                  if (canRent) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: _BigAction(
                        icon: Icons.key_outlined,
                        title: tr(words.rent),
                        subtitle: type == ListingType.land
                            ? tr('{n} for rent', {'n': rentals.length})
                            : tr('{n} for rent', {'n': rentals.length}),
                        onTap: () => open(
                          CarFilter(type: type, forRent: true),
                          tr(words.rent),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          // Properties have no brands — browse by land type instead.
          if (brandsFor(type).isEmpty) ...[
            SliverToBoxAdapter(
              child: SectionHeader(title: tr(typeHeadingFor(type))),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 96,
                  mainAxisExtent: 112,
                ),
                itemCount: bodyTypesFor(type).length,
                itemBuilder: (_, i) {
                  final t = bodyTypesFor(type)[i];
                  final n = all.where((c) => c.bodyType == t).length;
                  return InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () =>
                        open(CarFilter(type: type, bodyType: t), tr(t)),
                    child: Column(
                      children: [
                        const SizedBox(height: 4),
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: ZColors.tealLight,
                          child: Icon(
                            bodyTypeIcon(t) ?? type.icon,
                            color: ZColors.primary,
                            size: 28,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tr(t),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: ZColors.primary,
                          ),
                        ),
                        Text(
                          tr('{n} ads', {'n': n}),
                          style: TextStyle(fontSize: 10, color: ZColors.muted),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
          if (brands.isNotEmpty)
            SliverToBoxAdapter(
              child: SectionHeader(
                title: tr('Browse by brand'),
                actionLabel: brands.length > shownBrands.length
                    ? tr('See all')
                    : null,
                onAction: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => BrandsScreen(type: type)),
                ),
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 96,
                mainAxisExtent: 132,
              ),
              itemCount: shownBrands.length,
              itemBuilder: (_, i) {
                final b = shownBrands[i];
                final n = counts[b.name]!;
                final rent = all
                    .where((c) => c.brand == b.name && c.isRent)
                    .length;
                return InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () =>
                      open(CarFilter(type: type, brands: {b.name}), b.name),
                  child: Column(
                    children: [
                      const SizedBox(height: 4),
                      BrandAvatar(brand: b),
                      const SizedBox(height: 4),
                      Text(
                        b.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: ZColors.primary,
                        ),
                      ),
                      Text(
                        tr('{n} ads', {'n': n}),
                        maxLines: 1,
                        style: TextStyle(fontSize: 10, color: ZColors.muted),
                      ),
                      if (rent > 0)
                        // One line, shrinking for longer (Tamil) labels.
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            type == ListingType.land
                                ? tr('{n} for rent', {'n': rent})
                                : tr('{n} for rent', {'n': rent}),
                            maxLines: 1,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: ZColors.blue,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          if (near.isNotEmpty)
            ..._row(
              context,
              tr(nearYouFor(type)),
              near,
              () => open(
                CarFilter(type: type, sort: SortBy.nearest),
                tr(nearYouFor(type)),
              ),
            ),
          if (recent.isNotEmpty)
            ..._row(context, tr('Recently viewed'), recent, null),
          // Sell, compare, saved searches and visits live in the SELL
          // button and Account; this page only adds the loan calculator.
          if (type.isVehicle || type == ListingType.land) ...[
            SliverToBoxAdapter(child: SectionHeader(title: tr(words.tools))),
            SliverToBoxAdapter(
              child: _Tools(type: type, words: words),
            ),
          ],
          SliverToBoxAdapter(
            child: SectionHeader(
              title: tr('All {type} ({n})', {
                'type': tr(type.plural),
                'n': all.length,
              }),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                mainAxisExtent: 258,
              ),
              itemCount: all.length,
              itemBuilder: (_, i) => CarGridCard(car: all[i]),
            ),
          ),
        ],
      ),
    );
  }

  /// Section header plus a horizontal row of cards.
  List<Widget> _row(
    BuildContext context,
    String title,
    List<Car> cars,
    VoidCallback? seeAll,
  ) => [
    SliverToBoxAdapter(
      child: SectionHeader(
        title: title,
        actionLabel: seeAll == null ? null : tr('See all'),
        onAction: seeAll,
      ),
    ),
    SliverToBoxAdapter(
      child: SizedBox(
        height: 258,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: cars.length,
          separatorBuilder: (_, _) => const SizedBox(width: 10),
          itemBuilder: (_, i) =>
              SizedBox(width: 170, child: CarGridCard(car: cars[i])),
        ),
      ),
    ),
  ];
}

/// Filters and Sort buttons, pinned under the app bar.
class _FilterSortBar extends SliverPersistentHeaderDelegate {
  _FilterSortBar({required this.type});

  final ListingType type;

  static const _height = 66.0;

  @override
  double get minExtent => _height;
  @override
  double get maxExtent => _height;
  @override
  bool shouldRebuild(_FilterSortBar old) => old.type != type;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    void results(CarFilter f) => Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ResultsScreen(filter: f, title: tr(type.plural)),
      ),
    );

    Future<void> filters() async {
      final f = await Navigator.push<CarFilter>(
        context,
        MaterialPageRoute(
          builder: (_) => FilterScreen(filter: CarFilter(type: type)),
        ),
      );
      if (f != null && context.mounted) results(f);
    }

    Future<void> sort() async {
      final s = await showModalBottomSheet<SortBy>(
        context: context,
        showDragHandle: true,
        builder: (ctx) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final s in SortBy.forType(type))
                ListTile(
                  title: Text(tr(s.label)),
                  onTap: () => Navigator.pop(ctx, s),
                ),
            ],
          ),
        ),
      );
      if (s != null && context.mounted) results(CarFilter(type: type, sort: s));
    }

    return Container(
      color: ZColors.page,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                  ),
                  onPressed: filters,
                  icon: Icon(
                    Icons.tune,
                    size: 20,
                    color: tintOr(Icons.tune, ZColors.primary),
                  ),
                  label: Text(tr('Filters')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                  ),
                  onPressed: sort,
                  icon: Icon(
                    Icons.swap_vert,
                    size: 20,
                    color: tintOr(Icons.swap_vert, ZColors.primary),
                  ),
                  label: Text(tr('Sort')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Dark teal header with the category's numbers.
class _Banner extends StatelessWidget {
  const _Banner({
    required this.type,
    required this.forSale,
    required this.rentals,
    required this.hero,
    required this.showRent,
  });

  final ListingType type;
  final int forSale;
  final int rentals;
  final String hero;
  final bool showRent;

  @override
  Widget build(BuildContext context) {
    Widget stat(int n, String label) => Expanded(
      child: Column(
        children: [
          Text(
            '$n',
            style: const TextStyle(
              color: ZColors.teal,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: const TextStyle(color: Colors.white70, fontSize: 11),
            ),
          ),
        ],
      ),
    );

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [ZColors.brand, Color(0xFF00525A)],
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(type.icon, color: ZColors.teal, size: 30),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  hero,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              stat(forSale, tr('For sale')),
              if (showRent) stat(rentals, tr('For rent')),
            ],
          ),
        ],
      ),
    );
  }
}

class _BigAction extends StatelessWidget {
  const _BigAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ZColors.tealLight,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, color: tintOr(icon, ZColors.primary), size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: ZColors.primary,
                      ),
                    ),
                    Text(
                      subtitle,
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
    );
  }
}

/// Selling and buying helpers for the category.
class _Tools extends StatelessWidget {
  const _Tools({required this.type, required this.words});

  final ListingType type;
  final _Words words;

  @override
  Widget build(BuildContext context) {
    void push(Widget w) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    // Loans and viewings only make sense for vehicles and land.
    final bigTicket = type.isVehicle || type == ListingType.land;
    final tools = <(IconData, String, String, VoidCallback)>[
      if (bigTicket)
        (
          Icons.calculate_outlined,
          'EMI calculator',
          words.loan,
          () =>
              push(_EmiScreen(label: words.price, initial: words.defaultPrice)),
        ),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.count(
        crossAxisCount: tools.length > 1 ? 2 : 1,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: tools.length > 1 ? 2.3 : 4.8,
        children: [
          for (final (icon, title, sub, onTap) in tools)
            Material(
              color: ZColors.bg,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(
                    children: [
                      Icon(icon, color: tintOr(icon, ZColors.primary)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr(title),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: ZColors.primary,
                              ),
                            ),
                            Text(
                              tr(sub),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: ZColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Stand-alone car loan calculator: type a price, see the EMI.
class _EmiScreen extends StatefulWidget {
  const _EmiScreen({required this.label, required this.initial});

  /// "Car price", "Bike price", "Property price".
  final String label;
  final int initial;

  @override
  State<_EmiScreen> createState() => _EmiScreenState();
}

class _EmiScreenState extends State<_EmiScreen> {
  late final _price = TextEditingController(text: '${widget.initial}');

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final price = int.tryParse(_price.text) ?? 0;
    return Scaffold(
      appBar: AppBar(title: Text(tr('EMI calculator'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _price,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: tr(widget.label),
              prefixText: '₹ ',
              helperText: price > 0 ? formatLakh(price) : null,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          EmiCalculator(price: price),
        ],
      ),
    );
  }
}
