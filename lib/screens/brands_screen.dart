import 'package:flutter/material.dart';

import '../data/dummy_data.dart';
import '../l10n/tr.dart';
import '../models/car.dart';
import 'home_screen.dart';

class BrandsScreen extends StatelessWidget {
  const BrandsScreen({super.key, this.type = ListingType.car});

  final ListingType type;

  @override
  Widget build(BuildContext context) {
    final list = brandsFor(type);
    return Scaffold(
      appBar: AppBar(
        title: Text(switch (type) {
          ListingType.car => tr('All brands'),
          ListingType.bike => tr('All bike brands'),
          ListingType.phone => tr('All phone brands'),
          ListingType.electronics => tr('All electronics brands'),
          ListingType.land => tr('Properties'),
        }),
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(12),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 100,
          mainAxisExtent: 104,
          crossAxisSpacing: 4,
          mainAxisSpacing: 8,
        ),
        itemCount: list.length,
        itemBuilder: (_, i) => Center(child: BrandTile(brand: list[i])),
      ),
    );
  }
}
