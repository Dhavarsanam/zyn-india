import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/dummy_data.dart';
import '../models/car.dart';
import '../models/car_filter.dart';
import '../services/launcher.dart';
import '../services/photo_service.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/calculators.dart';
import '../utils/format.dart';
import '../widgets/car_cards.dart';
import '../widgets/car_image.dart';
import '../widgets/common.dart';
import '../widgets/premium.dart';
import '../widgets/osm_map.dart';
import 'chat_detail_screen.dart';
import 'compare_screen.dart';
import 'rent_request_screen.dart';
import 'results_screen.dart';
import 'sell_screen.dart';
import 'subscription_screen.dart';
import 'seller_profile_screen.dart';
import '../l10n/tr.dart';

class CarDetailScreen extends StatefulWidget {
  const CarDetailScreen({super.key, required this.car});

  final Car car;

  @override
  State<CarDetailScreen> createState() => _CarDetailScreenState();
}

class _CarDetailScreenState extends State<CarDetailScreen> {
  final _pages = PageController();
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !widget.car.isMine) {
        AppScope.read(context).markViewed(widget.car);
      }
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _openChat(Car car, {String? firstMessage}) {
    final state = AppScope.read(context);
    final conv = state.openChat(car);
    if (firstMessage != null) state.sendMessage(conv, firstMessage);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ChatDetailScreen(conversation: conv)),
    );
  }

  Future<void> _makeOffer(Car car) async {
    final offer = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _OfferSheet(car: car),
    );
    if (offer == null || !mounted) return;
    _openChat(
      car,
      firstMessage: tr(
        '💰 I would like to make an offer of {price} for your {model}.',
        {
          'price': formatPrice(offer),
          'model': car.isLand ? car.title : car.model,
        },
      ),
    );
  }

  Future<void> _bookSiteVisit(Car car) async {
    final booked = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _SiteVisitSheet(car: car),
    );
    if (booked == true && mounted) {
      showSnack(
        context,
        tr('Site visit requested — see Account › My site visits'),
      );
    }
  }

  Future<void> _requestRent(Car car) async {
    final sent = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => RentRequestScreen(car: car)),
    );
    if (sent == true && mounted) {
      showSnack(
        context,
        tr('Rent request sent — see Account › My rent requests'),
      );
    }
  }

  Future<void> _markSold(Car car) async {
    final ok = await confirm(
      context,
      title: tr('Mark as sold?'),
      message: tr('This ad will be removed from ZYN.'),
      action: tr('Mark as sold'),
    );
    if (!ok || !mounted) return;
    AppScope.read(context).markSold(car);
    showSnack(context, tr('Congrats on selling your car! 🎉'));
    Navigator.pop(context);
  }

  Future<void> _report(Car car) async {
    final ok = await confirm(
      context,
      title: tr('Report this ad?'),
      message: tr('The ad will be hidden from your feed and searches.'),
      action: tr('Report'),
    );
    if (!ok || !mounted) return;
    AppScope.read(context).reportAd(car);
    showSnack(context, tr('Ad reported and hidden'));
    Navigator.pop(context);
  }

  void _toggleCompare(Car car) {
    final state = AppScope.read(context);
    if (!state.toggleCompare(car)) {
      showSnack(
        context,
        tr('You can compare up to {n} cars. Remove one first.', {
          'n': AppState.maxCompare,
        }),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    // Re-read so edits to my own ad show up immediately.
    final car = state.carById(widget.car.id) ?? widget.car;
    final mine = car.isMine;
    final related = state.cars
        .where(
          (c) =>
              c.id != car.id &&
              c.type == car.type &&
              (c.bodyType == car.bodyType || c.brand == car.brand),
        )
        .take(8)
        .toList();
    final inCompare = state.inCompare(car);
    final compareCount = state.compareCars.length;

    return Scaffold(
      backgroundColor: ZColors.card,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 320,
            backgroundColor: ZColors.card,
            // The details sheet's rounded top, overlapping the photos.
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(22),
              child: Container(
                height: 22,
                decoration: BoxDecoration(
                  color: ZColors.card,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: ZColors.cardBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
            leadingWidth: 52,
            leading: Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Center(
                child: RoundIconButton(
                  icon: Icons.arrow_back,
                  onTap: () => Navigator.pop(context),
                ),
              ),
            ),
            actions: [
              Center(
                child: Builder(
                  builder: (ctx) => RoundIconButton(
                    icon: Icons.share_outlined,
                    onTap: () => Launcher.shareCar(ctx, car),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (!mine) Center(child: FavButton(car: car)),
              const SizedBox(width: 12),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    controller: _pages,
                    itemCount: car.photoCount,
                    onPageChanged: (i) => setState(() => _index = i),
                    itemBuilder: (_, i) => GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              _GalleryScreen(car: car, initial: _index),
                        ),
                      ),
                      child: CarImage(car: car, index: i, showLabel: true),
                    ),
                  ),
                  Positioned(
                    right: 12,
                    bottom: 34,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${_index + 1}/${car.photoCount}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  if (car.photoCount > 1 && car.photoCount <= 12)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 62,
                      child: Center(
                        child: PageDots(count: car.photoCount, index: _index),
                      ),
                    ),
                  if (_index < car.photos.length)
                    Positioned(
                      left: 12,
                      bottom: 36,
                      right: 80,
                      child: PhotoCreditLabel(url: car.photos[_index]),
                    ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (car.isRent) ...[
                            RentTag(type: car.type),
                            const SizedBox(width: 8),
                          ],
                          SellerTypeTag(type: car.sellerType),
                          if (car.sellerVerified) ...[
                            const SizedBox(width: 8),
                            const VerifiedTag(),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        priceText(car),
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: ZColors.primary,
                        ),
                      ),
                      if (car.negotiable)
                        Text(
                          tr('Negotiable'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: ZColors.success,
                          ),
                        ),
                      if (car.deposit case final d? when car.isRent)
                        Text(
                          tr('Security deposit: {amount} (refundable)', {
                            'amount': formatPrice(d),
                          }),
                          style: TextStyle(
                            color: ZColors.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      const SizedBox(height: 4),
                      Text(
                        car.title,
                        style: TextStyle(fontSize: 16, color: ZColors.primary),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: car.isLand
                            ? [
                                _Spec(
                                  bodyTypeIcon(car.bodyType) ?? Icons.landscape,
                                  tr(car.bodyType),
                                ),
                                if (car.areaSqft case final a?)
                                  _Spec(
                                    Icons.square_foot,
                                    areaLabel(a, car.areaUnit),
                                  ),
                                if (car.pricePerSqft case final r?)
                                  _Spec(
                                    Icons.currency_rupee,
                                    tr('{rate} / sq ft', {
                                      'rate': formatPrice(r),
                                    }),
                                  ),
                                if (car.approval.isNotEmpty)
                                  _Spec(
                                    Icons.verified_outlined,
                                    tr(car.approval),
                                  ),
                                if (car.facing.isNotEmpty)
                                  _Spec(
                                    Icons.explore_outlined,
                                    tr('{dir} facing', {'dir': tr(car.facing)}),
                                  ),
                                if (car.roadWidthFt case final w?)
                                  _Spec(
                                    Icons.add_road,
                                    tr('{n} ft road', {'n': w}),
                                  ),
                              ]
                            : car.isGadget
                            ? [
                                if (car.isElectronics)
                                  _Spec(
                                    bodyTypeIcon(car.bodyType) ??
                                        Icons.devices_other,
                                    tr(car.bodyType),
                                  ),
                                if (car.screenInches case final inch?)
                                  _Spec(Icons.aspect_ratio, '$inch"'),
                                if (car.storageGb case final gb?)
                                  _Spec(
                                    Icons.sd_storage_outlined,
                                    storageLabel(gb),
                                  ),
                                if (car.ramGb case final ram?)
                                  _Spec(
                                    Icons.memory,
                                    tr('{n} GB RAM', {'n': ram}),
                                  ),
                                if (car.condition.isNotEmpty)
                                  _Spec(
                                    Icons.verified_outlined,
                                    tr(car.condition),
                                  ),
                                if (car.batteryHealth case final b?)
                                  _Spec(
                                    Icons.battery_full,
                                    tr('Battery {n}%', {'n': b}),
                                  ),
                                _Spec(
                                  Icons.calendar_today_outlined,
                                  '${car.year}',
                                ),
                              ]
                            : [
                                if (!car.isRent) ...[
                                  _Spec(
                                    Icons.calendar_today_outlined,
                                    '${car.year}',
                                  ),
                                  _Spec(Icons.speed, formatKm(car.kmDriven)),
                                ],
                                _Spec(
                                  Icons.local_gas_station_outlined,
                                  tr(car.fuel),
                                ),
                                _Spec(
                                  Icons.settings_outlined,
                                  tr(
                                    transmissionLabel(
                                      car.type,
                                      car.transmission,
                                    ),
                                  ),
                                ),
                                _Spec(
                                  Icons.person_outline,
                                  tr('{n} owner', {'n': tr(car.ownerLabel)}),
                                ),
                              ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 18,
                            color: tintOr(
                              Icons.location_on_outlined,
                              ZColors.muted,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              locationWithDistance(context, car),
                              style: TextStyle(color: ZColors.muted),
                            ),
                          ),
                          Text(
                            formatDate(car.postedAt),
                            style: TextStyle(
                              fontSize: 12,
                              color: ZColors.muted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilterChip(
                            avatar: Icon(
                              inCompare ? Icons.check : Icons.compare_arrows,
                              size: 18,
                              color: tintOr(
                                Icons.compare_arrows,
                                ZColors.primary,
                              ),
                            ),
                            showCheckmark: false,
                            label: Text(
                              inCompare
                                  ? tr('Added to compare')
                                  : tr('Add to compare'),
                            ),
                            selected: inCompare,
                            onSelected: (_) => _toggleCompare(car),
                          ),
                          if (compareCount > 0)
                            ActionChip(
                              avatar: Icon(
                                Icons.table_chart_outlined,
                                size: 18,
                                color: tintOr(
                                  Icons.table_chart_outlined,
                                  ZColors.primary,
                                ),
                              ),
                              label: Text(
                                tr('Compare ({n})', {'n': compareCount}),
                              ),
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const CompareScreen(),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Rentals: the renter shares trip and licence details.
                if (mine && !car.isLive) _ReviewBanner(car: car),
                if (!mine && car.isVehicle && car.isRent) ...[
                  const ThickDivider(),
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: ZColors.tealLight,
                      child: Icon(
                        Icons.car_rental_outlined,
                        color: tintOr(
                          Icons.car_rental_outlined,
                          ZColors.primary,
                        ),
                      ),
                    ),
                    title: Text(
                      tr('Request to rent'),
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(
                      tr('Share trip dates and licence — takes a minute'),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _requestRent(car),
                  ),
                ],
                // Site visits for land.
                if (!mine && car.isLand) ...[
                  const ThickDivider(),
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: ZColors.tealLight,
                      child: Icon(
                        Icons.event_available_outlined,
                        color: tintOr(
                          Icons.event_available_outlined,
                          ZColors.primary,
                        ),
                      ),
                    ),
                    title: Text(
                      tr('Book a site visit'),
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(tr('Pick a date and time slot')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _bookSiteVisit(car),
                  ),
                ],
                const ThickDivider(),
                _Section(
                  title: tr('Details'),
                  child: Column(
                    children: car.isLand
                        ? [
                            _DetailRow('Land type', tr(car.bodyType)),
                            if (car.areaSqft case final a?)
                              _DetailRow(
                                'Plot area',
                                car.areaUnit == 'sq ft'
                                    ? areaLabel(a, 'sq ft')
                                    : '${areaLabel(a, car.areaUnit)} (${areaLabel(a, 'sq ft')})',
                              ),
                            if (car.pricePerSqft case final r?)
                              _DetailRow('Price per sq ft', formatPrice(r)),
                            if (car.approval.isNotEmpty)
                              _DetailRow('Approval', tr(car.approval)),
                            if (car.facing.isNotEmpty)
                              _DetailRow('Facing', tr(car.facing)),
                            if (car.roadWidthFt case final w?)
                              _DetailRow('Road width', '$w ft'),
                            _DetailRow(
                              'Corner plot',
                              car.cornerPlot ? tr('Yes') : tr('No'),
                            ),
                            _DetailRow(
                              'Patta / Chitta',
                              car.patta ? tr('Available') : tr('Not mentioned'),
                            ),
                            _DetailRow(
                              'Gated community',
                              car.gated ? tr('Yes') : tr('No'),
                            ),
                            _DetailRow('Listed by', tr(car.sellerType)),
                          ]
                        : car.isGadget
                        ? [
                            _DetailRow('Brand', car.brand),
                            _DetailRow('Model', car.model),
                            if (car.variant.isNotEmpty)
                              _DetailRow('Variant', car.variant),
                            _DetailRow(
                              typeHeadingFor(car.type),
                              tr(car.bodyType),
                            ),
                            if (car.screenInches case final inch?)
                              _DetailRow(
                                'Screen size',
                                tr('{n} inch', {'n': inch}),
                              ),
                            if (car.storageGb case final gb?)
                              _DetailRow('Storage', storageLabel(gb)),
                            if (car.ramGb case final ram?)
                              _DetailRow('RAM', '$ram GB'),
                            if (car.condition.isNotEmpty)
                              _DetailRow('Condition', tr(car.condition)),
                            if (car.batteryHealth case final b?)
                              _DetailRow('Battery health', '$b%'),
                            _DetailRow('Bought in', '${car.year}'),
                            _DetailRow(
                              'Original box',
                              car.hasBox ? tr('Yes') : tr('No'),
                            ),
                            _DetailRow(
                              'Bill / invoice',
                              car.hasBill ? tr('Yes') : tr('No'),
                            ),
                            _DetailRow(
                              'Warranty',
                              car.warrantyMonths == 0
                                  ? tr('No warranty')
                                  : tr('{n} months left', {
                                      'n': car.warrantyMonths,
                                    }),
                            ),
                            if (car.colour.isNotEmpty)
                              _DetailRow('Colour', tr(car.colour)),
                          ]
                        : [
                            _DetailRow('Brand', car.brand),
                            _DetailRow('Model', car.model),
                            if (car.variant.isNotEmpty)
                              _DetailRow('Variant', car.variant),
                            if (!car.isRent) _DetailRow('Year', '${car.year}'),
                            if (!car.isRent && car.makeMonth > 0)
                              _DetailRow(
                                'Make month',
                                monthNames[car.makeMonth - 1],
                              ),
                            _DetailRow('Fuel', tr(car.fuel)),
                            _DetailRow(
                              car.isBike ? 'Gear type' : 'Transmission',
                              tr(transmissionLabel(car.type, car.transmission)),
                            ),
                            if (car.engineCc != null)
                              _DetailRow('Engine', '${car.engineCc} cc'),
                            if (!car.isRent)
                              _DetailRow('KM driven', formatKm(car.kmDriven)),
                            _DetailRow('No. of owners', tr(car.ownerLabel)),
                            if (car.isBike)
                              _DetailRow('Bike type', tr(car.bodyType)),
                            if (car.colour.isNotEmpty)
                              _DetailRow('Colour', tr(car.colour)),
                            if (car.registration.isNotEmpty)
                              _DetailRow('Registration', car.registration),
                            if (!car.isRent) ...[
                              _DetailRow(
                                'Exchange',
                                car.exchange ? tr('Yes') : tr('No'),
                              ),
                              _DetailRow(
                                'Loan available',
                                car.finance ? tr('Yes') : tr('No'),
                              ),
                            ],
                            if (car.insurance.isNotEmpty)
                              _DetailRow(
                                'Insurance',
                                car.insuranceValidTill == null
                                    ? tr(car.insurance)
                                    : tr('{type} (till {date})', {
                                        'type': tr(car.insurance),
                                        'date': formatMonthYear(
                                          car.insuranceValidTill!,
                                        ),
                                      }),
                              ),
                          ],
                  ),
                ),
                const ThickDivider(),
                _Section(
                  title: tr('Description'),
                  child: Text(
                    car.description,
                    style: const TextStyle(height: 1.5),
                  ),
                ),
                if ((car.isVehicle || car.isLand) && !car.isRent) ...[
                  const ThickDivider(),
                  _Section(
                    title: car.isLand
                        ? tr('Land loan EMI')
                        : tr('EMI calculator'),
                    child: EmiCalculator(price: car.price),
                  ),
                ],
                const ThickDivider(),
                _SellerCard(car: car),
                const ThickDivider(),
                _Section(
                  title: tr('Posted in'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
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
                          Expanded(
                            child: Text(
                              car.location,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      CarLocationMap(location: car.location),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 4, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          tr('AD ID {id}', {'id': car.id}),
                          style: TextStyle(fontSize: 12, color: ZColors.muted),
                        ),
                      ),
                      // Right-aligned; long (Tamil) labels wrap instead of overflowing.
                      if (!mine)
                        Flexible(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () => _report(car),
                              child: Text(
                                tr('REPORT THIS AD'),
                                textAlign: TextAlign.end,
                                style: TextStyle(color: ZColors.blue),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (related.isNotEmpty) ...[
                  const ThickDivider(),
                  SectionHeader(title: tr('Related ads')),
                  SizedBox(
                    height: 258,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: related.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (_, i) => SizedBox(
                        width: 170,
                        child: CarGridCard(car: related[i]),
                      ),
                    ),
                  ),
                ],
                if (!mine) _MoreLikeThis(car: car),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: ZColors.card,
          border: Border(top: BorderSide(color: ZColors.border)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: mine
                ? Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => SellScreen(
                                editing:
                                    AppScope.read(
                                      context,
                                    ).pendingEditFor(car.id) ??
                                    car,
                              ),
                            ),
                          ),
                          icon: Icon(
                            Icons.edit_outlined,
                            color: tintOr(Icons.edit_outlined, ZColors.primary),
                          ),
                          label: Text(tr('Edit')),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _markSold(car),
                          icon: const Icon(Icons.check_circle_outline),
                          label: Text(tr('Mark as sold')),
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      // Free users contact sellers through chat only.
                      if (state.canSeePhone(car)) ...[
                        IconButton.outlined(
                          tooltip: tr('Call'),
                          style: IconButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            side: BorderSide(color: ZColors.primary, width: 2),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          onPressed: () => callSeller(context, car),
                          icon: Icon(
                            Icons.call_outlined,
                            color: tintOr(Icons.call_outlined, ZColors.primary),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _openChat(car),
                          icon: const Icon(Icons.chat_bubble_outline),
                          label: Text(tr('Chat')),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _makeOffer(car),
                          icon: Icon(
                            Icons.local_offer_outlined,
                            color: tintOr(
                              Icons.local_offer_outlined,
                              ZColors.primary,
                            ),
                          ),
                          label: Text(tr('Offer')),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _Spec extends StatelessWidget {
  const _Spec(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: ZColors.bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: tintOr(icon, ZColors.primary)),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: ZColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(tr(label), style: TextStyle(color: ZColors.muted)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// Quick searches under an ad, e.g. "Maruti Suzuki Cars in Chennai",
/// "Petrol Cars in Chennai", "Cars under ₹ 5 L".
class _MoreLikeThis extends StatelessWidget {
  const _MoreLikeThis({required this.car});

  final Car car;

  /// Round budgets for the "under ₹ …" link.
  static const _caps = [
    10000, 20000, 30000, 50000, 75000, 100000, 200000, 300000, 500000, //
    700000, 1000000, 1500000, 2000000, 3000000, 5000000, 7500000, //
    10000000, 20000000, 50000000, 100000000,
  ];

  @override
  Widget build(BuildContext context) {
    final city = car.location.split(',').last.trim();
    final what = tr(car.type.plural);
    final cap = _caps.firstWhere((c) => c >= car.price, orElse: () => 0);
    CarFilter near() => CarFilter(
      type: car.type,
      forRent: car.isRent,
      nearPlace: city,
      radiusKm: 25,
    );
    final links = <(String, CarFilter)>[
      if (car.isLand)
        (
          tr('{what} in {city}', {'what': tr(car.bodyType), 'city': city}),
          near()..bodyType = car.bodyType,
        )
      else
        (
          tr('{what} in {city}', {'what': '${car.brand} $what', 'city': city}),
          near()..brands = {car.brand},
        ),
      if (car.isVehicle && car.fuel.isNotEmpty)
        (
          tr('{what} in {city}', {
            'what': '${tr(car.fuel)} $what',
            'city': city,
          }),
          near()..fuels = {car.fuel},
        ),
      if (cap > 0 && !car.isRent)
        (
          tr('{what} under {price}', {'what': what, 'price': formatLakh(cap)}),
          CarFilter(type: car.type, forRent: false, maxPrice: cap),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ThickDivider(),
        SectionHeader(title: tr('More like this')),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (label, filter) in links)
                ActionChip(
                  avatar: Icon(
                    Icons.search,
                    size: 18,
                    color: tintOr(Icons.search, ZColors.primary),
                  ),
                  label: Text(label),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ResultsScreen(filter: filter, title: label),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SellerCard extends StatelessWidget {
  const _SellerCard({required this.car});

  final Car car;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final rating = state.ratingFor(car.sellerId);
    final count = state.reviewsFor(car.sellerId).length;
    final avatar = car.isMine ? state.user?.avatarPath : null;
    final listed = state.cars.where((c) => c.sellerId == car.sellerId).length;

    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SellerProfileScreen(
            sellerId: car.sellerId,
            sellerName: car.sellerName,
            sellerSince: car.sellerSince,
            sellerType: car.sellerType,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            UserAvatar(name: car.sellerName, photoPath: avatar, radius: 28),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          car.isMine
                              ? tr('{name} (You)', {'name': car.sellerName})
                              : car.sellerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (car.sellerVerified) ...[
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.verified,
                          size: 18,
                          color: ZColors.success,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tr('Member since {date}', {'date': car.sellerSince}),
                    style: TextStyle(fontSize: 12, color: ZColors.muted),
                  ),
                  Text(
                    listed == 1
                        ? tr('1 item listed')
                        : tr('{n} items listed', {'n': listed}),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (rating != null)
                    Row(
                      children: [
                        RatingStars(rating: rating, size: 15),
                        const SizedBox(width: 4),
                        Text(
                          '${rating.toStringAsFixed(1)} ($count)',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    )
                  else
                    Text(
                      tr('No reviews yet'),
                      style: TextStyle(fontSize: 12, color: ZColors.muted),
                    ),
                  if (car.sellerPhone case final phone? when !car.isMine) ...[
                    const SizedBox(height: 6),
                    state.canSeePhone(car)
                        ? Text(
                            '📞 +91 $phone',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          )
                        : InkWell(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const SubscriptionScreen(),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.lock_outline,
                                  size: 15,
                                  color: tintOr(
                                    Icons.lock_outline,
                                    ZColors.muted,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    tr('Number hidden · Subscribe to view'),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: ZColors.blue,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ],
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}

class EmiCalculator extends StatefulWidget {
  const EmiCalculator({super.key, required this.price});

  final int price;

  @override
  State<EmiCalculator> createState() => _EmiCalculatorState();
}

class _EmiCalculatorState extends State<EmiCalculator> {
  // Order on screen: interest %, loan amount, months, then the result.
  double _rate = 10.5;
  late int _amount = _defaultAmount;
  int _months = 60;

  /// Loan starts at 80% of the price (20% down payment).
  int get _defaultAmount => (widget.price * 0.8).round();

  @override
  void didUpdateWidget(EmiCalculator old) {
    super.didUpdateWidget(old);
    if (old.price != widget.price) _amount = _defaultAmount;
  }

  @override
  Widget build(BuildContext context) {
    final maxAmount = widget.price;
    final amount = _amount.clamp(0, maxAmount);
    final monthly = emi(principal: amount, annualRate: _rate, months: _months);
    final total = monthly * _months;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Percentage
        _SliderRow(
          label: tr('Interest rate'),
          value: '${_rate.toStringAsFixed(1)}% p.a.',
          child: Slider(
            value: _rate,
            min: 7,
            max: 20,
            divisions: 26,
            onChanged: (v) => setState(() => _rate = v),
          ),
        ),
        // 2. Amount
        _SliderRow(
          label: tr('Loan amount'),
          value: formatPrice(amount),
          child: Slider(
            value: maxAmount == 0 ? 0 : amount.toDouble(),
            min: 0,
            max: maxAmount == 0 ? 1 : maxAmount.toDouble(),
            divisions: 100,
            onChanged: maxAmount == 0
                ? null
                : (v) => setState(() => _amount = v.round()),
          ),
        ),
        // 3. Months
        _SliderRow(
          label: tr('Tenure'),
          value: tr('{n} months', {'n': _months}),
          child: Slider(
            value: _months.toDouble(),
            min: 6,
            max: 84,
            divisions: 13,
            onChanged: (v) => setState(() => _months = v.round()),
          ),
        ),
        const SizedBox(height: 4),
        // 4. Result: monthly EMI and the total paid back.
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: ZColors.tealLight,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr('Monthly EMI'), style: TextStyle(color: ZColors.muted)),
              Text(
                tr('{amount} / month', {'amount': formatPrice(monthly)}),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Divider(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      tr('Total amount'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    formatPrice(total),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          tr('Indicative only. Actual EMI depends on the lender.'),
          style: TextStyle(fontSize: 11, color: ZColors.muted),
        ),
      ],
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.value,
    required this.child,
  });

  final String label;
  final String value;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
        child,
      ],
    );
  }
}

class _OfferSheet extends StatefulWidget {
  const _OfferSheet({required this.car});

  final Car car;

  @override
  State<_OfferSheet> createState() => _OfferSheetState();
}

class _OfferSheetState extends State<_OfferSheet> {
  late final _ctrl = TextEditingController(text: '${_round(0.95)}');

  int _round(double pct) => (widget.car.price * pct ~/ 1000) * 1000;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final price = widget.car.price;
    final offer = int.tryParse(_ctrl.text) ?? 0;
    final ratio = price == 0 ? 0 : offer / price;

    final (String hint, Color color) = switch (ratio) {
      < 0.7 => (tr('Very low offer — seller may not respond'), Colors.red),
      < 0.9 => (tr('Fair offer'), Colors.orange),
      _ => (tr('Good offer — close to the asking price'), ZColors.success),
    };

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
              tr('Make an offer'),
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              tr('Listed price: {price}', {'price': formatPrice(price)}),
              style: TextStyle(color: ZColors.muted),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final pct in const [0.85, 0.9, 0.95])
                  ChoiceChip(
                    label: Text(formatPrice(_round(pct))),
                    selected: offer == _round(pct),
                    onSelected: (_) =>
                        setState(() => _ctrl.text = '${_round(pct)}'),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _ctrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              decoration: InputDecoration(
                prefixText: '₹ ',
                labelText: tr('Your offer'),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            if (offer > 0)
              Text(
                hint,
                style: TextStyle(color: color, fontWeight: FontWeight.w600),
              ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: offer > 0
                    ? () => Navigator.pop(context, offer)
                    : null,
                child: Text(tr('Send offer in chat')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SiteVisitSheet extends StatefulWidget {
  const _SiteVisitSheet({required this.car});

  final Car car;

  @override
  State<_SiteVisitSheet> createState() => _SiteVisitSheetState();
}

class _SiteVisitSheetState extends State<_SiteVisitSheet> {
  final _note = TextEditingController();
  late DateTime _date = _days.first;
  String? _slot;

  static final List<DateTime> _days = () {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return [for (var i = 1; i <= 7; i++) today.add(Duration(days: i))];
  }();

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  void dispose() {
    _note.dispose();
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
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('Book a site visit'),
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(widget.car.title, style: TextStyle(color: ZColors.muted)),
              const SizedBox(height: 16),
              Text(tr('Date'), style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              SizedBox(
                height: 64,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _days.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final d = _days[i];
                    final selected = d == _date;
                    return InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => setState(() => _date = d),
                      child: Container(
                        width: 56,
                        decoration: BoxDecoration(
                          color: selected ? ZColors.accent : ZColors.card,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: selected ? ZColors.accent : ZColors.border,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              tr(_weekdays[d.weekday - 1]),
                              style: TextStyle(
                                fontSize: 12,
                                color: selected
                                    ? ZColors.onAccent.withValues(alpha: 0.7)
                                    : ZColors.muted,
                              ),
                            ),
                            Text(
                              '${d.day}',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: selected
                                    ? ZColors.onAccent
                                    : ZColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              Text(
                tr('Time slot'),
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in timeSlots)
                    ChoiceChip(
                      label: Text(s),
                      selected: _slot == s,
                      onSelected: (_) => setState(() => _slot = s),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _note,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: tr('Note for the seller (optional)'),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _slot == null
                      ? null
                      : () {
                          AppScope.read(context).bookSiteVisit(
                            widget.car,
                            _date,
                            _slot!,
                            _note.text.trim(),
                          );
                          Navigator.pop(context, true);
                        },
                  child: Text(tr('Request site visit')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GalleryScreen extends StatefulWidget {
  const _GalleryScreen({required this.car, required this.initial});

  final Car car;
  final int initial;

  @override
  State<_GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<_GalleryScreen> {
  late final _ctrl = PageController(initialPage: widget.initial);
  late int _index = widget.initial;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final real = widget.car.photos.isNotEmpty;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          '${_index + 1} / ${widget.car.photoCount}',
          style: const TextStyle(color: Colors.white),
        ),
      ),
      body: PageView.builder(
        controller: _ctrl,
        itemCount: widget.car.photoCount,
        onPageChanged: (i) => setState(() => _index = i),
        itemBuilder: (_, i) => real
            ? Stack(
                children: [
                  Positioned.fill(
                    child: InteractiveViewer(
                      child: Image(
                        image: PhotoService.provider(widget.car.photos[i]),
                        fit: BoxFit.contain,
                        loadingBuilder: (_, child, progress) => progress == null
                            ? child
                            : const Center(
                                child: CircularProgressIndicator(
                                  color: Colors.white70,
                                ),
                              ),
                        errorBuilder: (_, _, _) => const Center(
                          child: Icon(
                            Icons.wifi_off,
                            color: Colors.white54,
                            size: 48,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 24,
                    child: PhotoCreditLabel(url: widget.car.photos[i]),
                  ),
                ],
              )
            : Center(
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: CarImage(car: widget.car, index: i, showLabel: true),
                ),
              ),
      ),
    );
  }
}

/// On my own ad that isn't live: why buyers can't see it yet.
class _ReviewBanner extends StatelessWidget {
  const _ReviewBanner({required this.car});

  final Car car;

  @override
  Widget build(BuildContext context) {
    final rejected = car.review == 'rejected';
    final color = rejected ? const Color(0xFFE53935) : const Color(0xFFFB8C00);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            rejected ? Icons.block : Icons.hourglass_top_rounded,
            color: color,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              rejected
                  ? tr(
                      'Not approved: {reason}. Edit the ad and send it again.',
                      {'reason': tr(car.rejectReason)},
                    )
                  : tr(
                      'Under review — buyers can\'t see this ad until the ZYN team approves it.',
                    ),
              style: TextStyle(fontSize: 13, color: color, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}
