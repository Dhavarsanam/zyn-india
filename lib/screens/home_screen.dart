import 'package:flutter/material.dart';

import '../data/dummy_data.dart';
import '../models/car.dart';
import '../models/car_filter.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/car_cards.dart';
import '../widgets/common.dart';
import '../widgets/premium.dart';
import 'category_screen.dart';
import 'favourites_screen.dart';
import 'notifications_screen.dart';
import 'results_screen.dart';
import 'search_screen.dart';
import 'sell_screen.dart';
import 'subscription_screen.dart';
import '../l10n/tr.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final type = state.homeType;
    final cars = state.cars.where((c) => c.type == type).toList();
    final recent = state.recentlyViewed;
    final rentals = cars.where((c) => c.isRent).toList();
    final rentTitle = type == ListingType.land
        ? tr('Land for rent')
        : tr('For rent');
    final near = state.gpsPoint == null
        ? <Car>[]
        : (CarFilter(type: type, sort: SortBy.nearest)
                  .apply(cars, origin: state.gpsPoint)
                  .where((c) => (state.distanceTo(c) ?? 999) <= 50))
              .take(10)
              .toList();

    final favs = state.favourites;
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            const SliverToBoxAdapter(child: _TopBar()),
            const SliverAppBar(
              pinned: true,
              automaticallyImplyLeading: false,
              toolbarHeight: 66,
              titleSpacing: 16,
              title: _SearchBox(),
            ),
            const SliverToBoxAdapter(child: _CategorySwitch()),
            const SliverToBoxAdapter(child: _Promos()),
            if (favs.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: SectionHeader(
                  title: tr('Your favourites'),
                  actionLabel: tr('See all'),
                  onAction: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const FavouritesScreen()),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 258,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: favs.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (_, i) =>
                        SizedBox(width: 170, child: CarGridCard(car: favs[i])),
                  ),
                ),
              ),
            ],
            if (near.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: SectionHeader(
                  title: tr(nearYouFor(type)),
                  actionLabel: tr('See all'),
                  onAction: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ResultsScreen(
                        filter: CarFilter(type: type, sort: SortBy.nearest),
                        title: tr(nearYouFor(type)),
                      ),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 258,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: near.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (_, i) =>
                        SizedBox(width: 170, child: CarGridCard(car: near[i])),
                  ),
                ),
              ),
            ],
            if (rentals.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: SectionHeader(
                  title: rentTitle,
                  actionLabel: tr('See all'),
                  onAction: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ResultsScreen(
                        filter: CarFilter(type: type, forRent: true),
                        title: rentTitle,
                      ),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 258,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: rentals.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (_, i) => SizedBox(
                      width: 170,
                      child: CarGridCard(car: rentals[i]),
                    ),
                  ),
                ),
              ),
            ],
            if (recent.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: SectionHeader(
                  title: tr('Recently viewed'),
                  actionLabel: tr('Clear'),
                  onAction: state.clearRecentlyViewed,
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 258,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: recent.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (_, i) => SizedBox(
                      width: 170,
                      child: CarGridCard(car: recent[i]),
                    ),
                  ),
                ),
              ),
            ],
            SliverToBoxAdapter(
              child: SectionHeader(title: tr('Fresh recommendations')),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  mainAxisExtent: 258,
                ),
                itemCount: cars.length,
                itemBuilder: (_, i) => CarGridCard(car: cars[i]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Promo banners: sell faster, subscribe, rent.
class _Promos extends StatelessWidget {
  const _Promos();

  @override
  Widget build(BuildContext context) {
    void go(Widget page) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    // Subscribers already see numbers — don't upsell them.
    final subscribed = AppScope.of(context).subscribed;
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: PromoCarousel(
        items: [
          Promo(
            title: tr('Sell faster with Featured'),
            body: tr('Your ad on top of the list with a FEATURED badge.'),
            cta: tr('Post an ad'),
            icon: Icons.rocket_launch_outlined,
            colors: const [Color(0xFF00897B), Color(0xFF004D40)],
            onTap: () => go(const SellScreen()),
          ),
          if (!subscribed)
            Promo(
              title: tr('Call sellers directly'),
              body: tr('Subscribe to see phone numbers and WhatsApp sellers.'),
              cta: tr('See plans'),
              icon: Icons.workspace_premium_outlined,
              colors: const [Color(0xFF3949AB), Color(0xFF1A237E)],
              onTap: () => go(const SubscriptionScreen()),
            ),
          Promo(
            title: tr('Self-drive for the weekend'),
            body: tr('Cars and bikes for rent near you, by day or month.'),
            cta: tr('Explore rentals'),
            icon: Icons.car_rental_outlined,
            colors: const [Color(0xFFF4511E), Color(0xFFBF360C)],
            onTap: () => go(
              ResultsScreen(
                filter: CarFilter(type: ListingType.car, forRent: true),
                title: tr('For rent'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final user = state.user;
    final now = DateTime.now();
    final name = {'name': user?.name.split(' ').first ?? ''};
    final greeting = now.hour < 12
        ? tr('Good morning, {name}', name)
        : now.hour < 17
        ? tr('Good afternoon, {name}', name)
        : tr('Good evening, {name}', name);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const ZynLogo(size: 24),
              const SizedBox(width: 12),
              // City pill, pushed right next to the bell.
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Material(
                    color: ZColors.card,
                    shape: StadiumBorder(
                      side: BorderSide(
                        color: ZColors.border.withValues(alpha: 0.5),
                      ),
                    ),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: () async {
                        final city = await pickCity(context, state.city);
                        if (city != null) state.setCity(city);
                      },
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(10, 9, 8, 9),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 18,
                              color: tintOr(
                                Icons.location_on_outlined,
                                ZColors.primary,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                state.city.split(',').first,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                  color: ZColors.primary,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.keyboard_arrow_down,
                              size: 20,
                              color: ZColors.muted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _RoundIcon(
                icon: Icons.favorite_border,
                tooltip: 'Favourites',
                badge: state.favourites.length,
                badgeColor: ZColors.success,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const FavouritesScreen()),
                ),
              ),
              const SizedBox(width: 8),
              _RoundIcon(
                icon: Icons.notifications_none,
                tooltip: 'Notifications',
                badge: state.unreadNotifications,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const NotificationsScreen(),
                  ),
                ),
              ),
            ],
          ),
          if (user != null) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                UserAvatar(
                  name: user.name,
                  photoPath: user.avatarPath,
                  radius: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${tr(_days[now.weekday - 1])}, ${now.day} ${monthNames[now.month - 1]}'
                            .toUpperCase(),
                        style: TextStyle(
                          fontSize: 11.5,
                          letterSpacing: 0.8,
                          fontWeight: FontWeight.w700,
                          color: ZColors.muted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        greeting,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          color: ZColors.primary,
                        ),
                      ),
                    ],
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

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.badge = 0,
    this.badgeColor,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final int badge;
  final Color? badgeColor;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tr(tooltip),
      child: Material(
        color: ZColors.card,
        shape: CircleBorder(
          side: BorderSide(color: ZColors.border.withValues(alpha: 0.5)),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Badge(
              isLabelVisible: badge > 0,
              backgroundColor: badgeColor,
              label: Text('$badge'),
              child: Icon(icon, size: 22, color: tintOr(icon, ZColors.primary)),
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchBox extends StatelessWidget {
  const _SearchBox();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SearchScreen()),
      ),
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: ZColors.card,
          border: Border.all(color: ZColors.cardBorder),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(Icons.search, color: ZColors.muted),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                tr('Find Cars, Bikes, Phones, Land...'),
                style: TextStyle(
                  fontSize: 15,
                  color: ZColors.muted,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BrandTile extends StatelessWidget {
  const BrandTile({super.key, required this.brand});

  final Brand brand;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ResultsScreen(
            filter: CarFilter(type: brand.type, brands: {brand.name}),
            title: brand.name,
          ),
        ),
      ),
      child: SizedBox(
        width: 76,
        child: Column(
          children: [
            const SizedBox(height: 4),
            BrandAvatar(brand: brand),
            const SizedBox(height: 6),
            Text(
              brand.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: ZColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Cars | Bikes switch, like OLX's category tabs.
class _CategorySwitch extends StatelessWidget {
  const _CategorySwitch();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Row(
        children: [
          for (final t in ListingType.values) ...[
            Expanded(
              child: _CategoryButton(
                type: t,
                selected: state.homeType == t,
                count: state.cars.where((c) => c.type == t).length,
                onTap: () {
                  state.setHomeType(t);
                  // Every category has its own full page.
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => CategoryScreen(type: t)),
                  );
                },
              ),
            ),
            if (t != ListingType.values.last) const SizedBox(width: 6),
          ],
        ],
      ),
    );
  }
}

/// OLX-style category tile: product picture on top, name and ad count below.
class _CategoryButton extends StatelessWidget {
  const _CategoryButton({
    required this.type,
    required this.selected,
    required this.count,
    required this.onTap,
  });

  final ListingType type;
  final bool selected;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // OLX-style: a product cut-out on a light grey box, the name underneath.
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: ZColors.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected ? ZColors.teal : ZColors.cardBorder,
                  width: selected ? 2 : 1,
                ),
              ),
              child: Image.asset(
                'assets/categories/${type.name}.png',
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                // Fall back to the flat icon if the picture is missing.
                errorBuilder: (_, _, _) => Icon(
                  type.icon,
                  size: 28,
                  color: tintOr(type.icon, ZColors.primary),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          // Long names (e.g. Tamil, "Electronics") shrink to fit.
          SizedBox(
            height: 18,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                tr(type.plural),
                maxLines: 1,
                style: TextStyle(
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  fontSize: 13,
                  color: ZColors.primary,
                ),
              ),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              tr('{n} ads', {'n': count}),
              maxLines: 1,
              style: TextStyle(fontSize: 10, color: ZColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}
