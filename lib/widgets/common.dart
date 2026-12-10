import 'package:flutter/material.dart';

import '../data/dummy_data.dart';
import '../data/locations.dart';
import '../data/brand_logos.dart';
import '../data/stock_photos.dart';
import '../models/car.dart';
import '../screens/car_detail_screen.dart';
import '../screens/chat_detail_screen.dart';
import '../screens/subscription_screen.dart';
import '../services/launcher.dart';
import '../services/location_service.dart';
import '../services/photo_service.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'car_image.dart';
import 'premium.dart';
import '../l10n/tr.dart';

/// A single tilted letter tile with the diagonal shade used in the ZYN brand.
class LetterTile extends StatelessWidget {
  const LetterTile({
    super.key,
    required this.letter,
    required this.color,
    required this.shade,
    this.size = 40,
  });

  final String letter;
  final Color color;
  final Color shade;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(color, Colors.white, 0.12)!, color, shade, shade],
          stops: const [0, 0.58, 0.58, 1],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: size * 0.12,
            offset: Offset(0, size * 0.06),
          ),
        ],
      ),
      child: Text(
        letter,
        style: TextStyle(
          color: const Color(0xFFEFEFEF),
          fontSize: size * 0.7,
          fontWeight: FontWeight.w900,
          height: 1,
        ),
      ),
    );
  }
}

/// ZYN brand logo: blue Z, red Y, gold N tiles, slightly tilted.
class ZynLogo extends StatelessWidget {
  const ZynLogo({super.key, this.size = 40, this.light});

  /// Size of one tile.
  final double size;

  /// Drawn on a light background. Defaults to the app theme; a receipt's
  /// paper is light even in dark mode.
  final bool? light;

  static const tiles = [
    // letter, color, shade, rotation, vertical offset (× size)
    ('Z', Color(0xFF1E7BE3), Color(0xFF155FC0), -0.05, 0.0),
    ('Y', Color(0xFFDD3530), Color(0xFFB4211F), 0.05, 0.08),
    ('N', Color(0xFFE2A526), Color(0xFFC1830F), -0.04, -0.03),
  ];

  @override
  Widget build(BuildContext context) {
    final letters = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final t in tiles)
          Transform.translate(
            offset: Offset(0, t.$5 * size),
            child: Transform.rotate(
              angle: t.$4,
              child: LetterTile(
                letter: t.$1,
                color: t.$2,
                shade: t.$3,
                size: size,
              ),
            ),
          ),
      ],
    );
    // Small "india" under the tiles, like a regional brand mark.
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        letters,
        SizedBox(height: size * 0.12),
        IndiaMark(fontSize: size * 0.4, light: light ?? !ZColors.dark),
      ],
    );
  }
}

/// "india" in the flag's colours: saffron, then the chakra's navy (white on
/// dark backgrounds, as on the flag), then green.
class IndiaMark extends StatelessWidget {
  const IndiaMark({super.key, required this.fontSize, this.light = true});

  final double fontSize;

  /// Drawn on a light background.
  final bool light;

  static const saffron = Color(0xFFFF9933);
  static const navy = Color(0xFF000080);
  static const green = Color(0xFF138808);

  @override
  Widget build(BuildContext context) {
    TextSpan part(String t, Color c) => TextSpan(
      text: t,
      style: TextStyle(color: c),
    );
    return Text.rich(
      TextSpan(
        children: [
          part('in', saffron),
          part('d', light ? navy : Colors.white),
          part('ia', green),
        ],
      ),
      style: TextStyle(
        fontSize: fontSize,
        height: 1,
        fontWeight: FontWeight.w800,
        letterSpacing: fontSize * 0.08,
      ),
    );
  }
}

/// "FOR RENT" corner tag.
/// Amber FEATURED ribbon on paid, boosted ads.
class FeaturedTag extends StatelessWidget {
  const FeaturedTag({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: const BoxDecoration(
        color: Color(0xFFFFCE32),
        borderRadius: BorderRadius.horizontal(right: Radius.circular(3)),
      ),
      child: Text(
        tr('FEATURED'),
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w900,
          color: Color(0xFF002F34),
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class RentTag extends StatelessWidget {
  const RentTag({super.key, required this.type});

  final ListingType type;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: const BoxDecoration(
        color: ZColors.blue,
        borderRadius: BorderRadius.horizontal(right: Radius.circular(3)),
      ),
      child: Text(
        tr('FOR RENT'),
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class FavButton extends StatefulWidget {
  const FavButton({super.key, required this.car, this.background = true});

  final Car car;
  final bool background;

  @override
  State<FavButton> createState() => _FavButtonState();
}

class _FavButtonState extends State<FavButton>
    with SingleTickerProviderStateMixin {
  // 1 → 1.35 → 0.9 → 1: a small pop when saved.
  late final _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1, end: 1.35), weight: 35),
    TweenSequenceItem(tween: Tween(begin: 1.35, end: 0.9), weight: 30),
    TweenSequenceItem(tween: Tween(begin: 0.9, end: 1), weight: 35),
  ]).animate(CurvedAnimation(parent: _pop, curve: Curves.easeOut));

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final car = widget.car;
    final background = widget.background;
    final state = AppScope.of(context);
    final fav = state.isFav(car);
    final icon = Icon(
      fav ? Icons.favorite : Icons.favorite_border,
      size: 20,
      color: fav
          ? Colors.red
          : background
          ? ZColors.brand
          : ZColors.primary,
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        state.toggleFav(car);
        if (!fav && !MediaQuery.disableAnimationsOf(context)) {
          _pop.forward(from: 0);
        }
      },
      child: ScaleTransition(
        scale: _scale,
        child: background
            ? Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: icon,
              )
            : Padding(padding: const EdgeInsets.all(4), child: icon),
      ),
    );
  }
}

class BrandAvatar extends StatelessWidget {
  const BrandAvatar({super.key, required this.brand, this.size = 56});

  final Brand brand;
  final double size;

  @override
  Widget build(BuildContext context) {
    // Brand initials — shown while the photo loads, or when offline.
    final initials = Container(
      alignment: Alignment.center,
      color: brand.color.withValues(alpha: 0.10),
      child: Text(
        brand.short,
        style: TextStyle(
          color: brand.color,
          fontWeight: FontWeight.w900,
          fontSize: size * (brand.short.length > 2 ? 0.26 : 0.34),
        ),
      ),
    );
    // Brand logo on white (both themes); else a product photo; else initials.
    final logo = brandLogoFor(brand.name, brand.type);
    final photo = brandPhotoFor(brand.name, brand.type);

    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      foregroundDecoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: brand.color.withValues(alpha: 0.35)),
      ),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: logo == null ? null : Colors.white,
      ),
      child: logo != null
          ? Padding(
              // Less padding at the sides so wide wordmarks (Mahindra, Sony) read.
              padding: EdgeInsets.symmetric(
                horizontal: size * 0.07,
                vertical: size * 0.14,
              ),
              child: Image.asset(
                logo.url,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                errorBuilder: (_, _, _) => initials,
              ),
            )
          : photo == null
          ? initials
          : LocalPhoto(path: photo.url, fallback: initials),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 22, 8, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
                color: ZColors.primary,
              ),
            ),
          ),
          if (actionLabel != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                textStyle: const TextStyle(
                  decoration: TextDecoration.underline,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: Text(actionLabel!),
            ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            EmptyArt(icon: icon),
            const SizedBox(height: 24),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: ZColors.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: ZColors.muted),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 20),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Empty-state picture: soft rings round a tinted icon, with a few
/// sparkles. Fades and scales in once.
class EmptyArt extends StatelessWidget {
  const EmptyArt({super.key, required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = tintOr(icon, ZColors.teal);
    Widget ring(double size, double alpha) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: c.withValues(alpha: alpha),
      ),
    );
    Widget spark(double x, double y, double s, IconData i) => Positioned(
      left: x,
      top: y,
      child: Icon(i, size: s, color: c.withValues(alpha: 0.55)),
    );
    final art = SizedBox(
      width: 170,
      height: 150,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ring(150, 0.06),
          ring(116, 0.10),
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color.lerp(c, Colors.white, 0.25)!, c],
              ),
              boxShadow: [
                BoxShadow(
                  color: c.withValues(alpha: 0.35),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Icon(icon, size: 40, color: Colors.white),
          ),
          spark(18, 18, 16, Icons.auto_awesome),
          spark(140, 30, 12, Icons.circle),
          spark(130, 112, 18, Icons.auto_awesome),
          spark(26, 116, 10, Icons.circle),
        ],
      ),
    );
    if (MediaQuery.disableAnimationsOf(context)) return art;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutBack,
      builder: (_, v, child) => Opacity(
        opacity: v.clamp(0, 1),
        child: Transform.scale(scale: 0.85 + 0.15 * v, child: child),
      ),
      child: art,
    );
  }
}

void openCar(BuildContext context, Car car) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => CarDetailScreen(car: car)),
  );
}

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<String?> pickCity(BuildContext context, String current) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(ctx).height * 0.75,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                tr('Location'),
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
            ),
            const _UseMyLocationTile(),
            const Divider(),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final c in cities)
                    ListTile(
                      leading: Icon(
                        Icons.location_on_outlined,
                        color: tintOr(
                          Icons.location_on_outlined,
                          ZColors.muted,
                        ),
                      ),
                      title: Text(c),
                      trailing: c == current
                          ? const Icon(
                              Icons.check_circle,
                              color: ZColors.success,
                            )
                          : null,
                      onTap: () => Navigator.pop(ctx, c),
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

/// Circle avatar with a photo if available, otherwise the name's initial.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.name,
    this.photoPath,
    this.radius = 20,
  });

  final String name;
  final String? photoPath;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final path = photoPath;
    return CircleAvatar(
      radius: radius,
      backgroundColor: ZColors.brand,
      foregroundImage: path == null ? null : PhotoService.provider(path),
      child: Text(
        name.isEmpty ? '?' : name[0].toUpperCase(),
        style: TextStyle(
          color: Colors.white,
          fontSize: radius * 0.85,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class RatingStars extends StatelessWidget {
  const RatingStars({
    super.key,
    required this.rating,
    this.size = 16,
    this.onChanged,
  });

  final double rating;
  final double size;

  /// When set, the stars become tappable (1–5).
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          GestureDetector(
            onTap: onChanged == null ? null : () => onChanged!(i),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: onChanged == null ? 0 : 4,
              ),
              child: Icon(
                rating >= i
                    ? Icons.star_rounded
                    : rating >= i - 0.5
                    ? Icons.star_half_rounded
                    : Icons.star_outline_rounded,
                size: size,
                color: const Color(0xFFF5A623),
              ),
            ),
          ),
      ],
    );
  }
}

/// Calls the seller. Only subscribers see numbers; others are offered
/// chat or the subscription page.
Future<void> callSeller(BuildContext context, Car car) async {
  if (!AppScope.read(context).canSeePhone(car)) {
    await showSubscribePrompt(context, car);
    return;
  }
  final phone = car.sellerPhone;
  if (phone == null) {
    showSnack(
      context,
      tr('{name} hasn\'t shared a phone number. Please use chat.', {
        'name': car.sellerName,
      }),
    );
    return;
  }
  final ok = await Launcher.call(phone);
  if (!ok && context.mounted) {
    showSnack(context, tr('Could not open the dialer'));
  }
}

/// "Subscribe to see the number" sheet with Chat as the free option.
Future<void> showSubscribePrompt(BuildContext context, Car car) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              Icons.lock_outline,
              size: 40,
              color: tintOr(Icons.lock_outline, ZColors.primary),
            ),
            const SizedBox(height: 10),
            Text(
              tr('Phone numbers are for subscribers'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              tr(
                'Subscribe to call or WhatsApp sellers directly. You can chat with {name} for free.',
                {'name': car.sellerName},
              ),
              textAlign: TextAlign.center,
              style: TextStyle(color: ZColors.muted),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              icon: const Icon(Icons.chat_bubble_outline),
              label: Text(tr('Chat with seller')),
              onPressed: () {
                Navigator.pop(sheet);
                final conv = AppScope.read(context).openChat(car);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatDetailScreen(conversation: conv),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: Icon(
                Icons.workspace_premium_outlined,
                color: tintOr(
                  Icons.workspace_premium_outlined,
                  ZColors.primary,
                ),
              ),
              label: Text(tr('See subscription')),
              onPressed: () {
                Navigator.pop(sheet);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SubscriptionScreen()),
                );
              },
            ),
          ],
        ),
      ),
    ),
  );
}

class RoundIconButton extends StatelessWidget {
  const RoundIconButton({super.key, required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ZColors.card,
      shape: CircleBorder(side: BorderSide(color: ZColors.cardBorder)),
      elevation: 1,
      shadowColor: Colors.black26,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, size: 20, color: tintOr(icon, ZColors.primary)),
        ),
      ),
    );
  }
}

class SellerTypeTag extends StatelessWidget {
  const SellerTypeTag({super.key, required this.type});

  final String type;

  @override
  Widget build(BuildContext context) {
    // Dealers, agents and builders are businesses; owners are individuals.
    final dealer = type == 'Dealer' || type == 'Agent' || type == 'Builder';
    final label = switch (type) {
      'Dealer' => tr('DEALER'),
      'Agent' => tr('AGENT'),
      'Builder' => tr('BUILDER'),
      'Owner' => tr('OWNER'),
      _ => tr('INDIVIDUAL'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: dealer ? const Color(0xFFE8EEFF) : ZColors.bg,
        borderRadius: BorderRadius.circular(3),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            type == 'Builder'
                ? Icons.apartment
                : dealer
                ? Icons.storefront_outlined
                : Icons.person_outline,
            size: 12,
            color: dealer ? ZColors.blue : ZColors.muted,
          ),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: dealer ? ZColors.blue : ZColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Green "VERIFIED" tag for business sellers checked by the ZYN team.
class VerifiedTag extends StatelessWidget {
  const VerifiedTag({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: ZColors.success.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.verified, size: 12, color: ZColors.success),
          const SizedBox(width: 3),
          Text(
            tr('VERIFIED'),
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: ZColors.success,
            ),
          ),
        ],
      ),
    );
  }
}

/// White rounded card on the grey page, with a hairline border.
class ZCard extends StatelessWidget {
  const ZCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = const EdgeInsets.symmetric(horizontal: 16),
    this.onTap,
    this.color,
  });

  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final card = Material(
      color: color ?? ZColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kRadius),
        side: BorderSide(color: ZColors.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
    return Padding(
      padding: margin,
      child: onTap == null ? card : PressScale(scale: 0.98, child: card),
    );
  }
}

/// A card holding rows (usually ListTiles) with thin dividers between them,
/// like a settings group.
class ZGroup extends StatelessWidget {
  const ZGroup({super.key, required this.children, this.indent = 16});

  final List<Widget> children;

  /// Divider start inset; 72 lines up with text after an [IconChip].
  final double indent;

  @override
  Widget build(BuildContext context) {
    return ZCard(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          for (final (i, w) in children.indexed) ...[
            if (i > 0)
              Divider(
                indent: indent,
                endIndent: 16,
                color: ZColors.border.withValues(alpha: 0.4),
              ),
            w,
          ],
        ],
      ),
    );
  }
}

/// Icon on a soft tinted square.
class IconChip extends StatelessWidget {
  const IconChip(this.icon, {super.key, this.color, this.size = 20});

  final IconData icon;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = color ?? tintOr(icon, ZColors.primary);
    return Container(
      padding: EdgeInsets.all(size * 0.4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(size * 0.6),
      ),
      child: Icon(icon, size: size, color: c),
    );
  }
}

class ThickDivider extends StatelessWidget {
  const ThickDivider({super.key});

  @override
  Widget build(BuildContext context) =>
      Container(height: 10, color: ZColors.page);
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(tr('Cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return ok ?? false;
}

const ownerLabels = ['1st', '2nd', '3rd', '4th+'];

List<String> yearOptions() => [
  for (var y = DateTime.now().year; y >= 2000; y--) '$y',
];

/// Bottom sheet with a scrollable list of options.
Future<String?> pickOption(
  BuildContext context,
  String title,
  List<String> options,
) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(ctx).height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                tr(title),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final o in options)
                    ListTile(
                      title: Text(o),
                      onTap: () => Navigator.pop(ctx, o),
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

/// Read-only field that opens a picker when tapped.
class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    required this.value,
    required this.hint,
    required this.onTap,
    this.label,
    this.error = false,
  });

  final String? value;
  final String hint;
  final String? label;
  final bool error;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: InputDecorator(
        isEmpty: value == null,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          errorText: error ? tr('This field is mandatory') : null,
          suffixIcon: const Icon(Icons.arrow_drop_down),
        ),
        child: Text(value ?? '', style: const TextStyle(fontSize: 16)),
      ),
    );
  }
}

/// GPS → nearest city. Saves the point so distances use it, then closes the
/// city sheet with that city.
class _UseMyLocationTile extends StatefulWidget {
  const _UseMyLocationTile();

  @override
  State<_UseMyLocationTile> createState() => _UseMyLocationTileState();
}

class _UseMyLocationTileState extends State<_UseMyLocationTile> {
  bool _busy = false;
  String? _error;

  Future<void> _locate() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final point = await LocationService.current();
      if (!mounted) return;
      final state = AppScope.read(context)..setGpsLocation(point);
      Navigator.pop(context, state.city);
    } on LocationException catch (e) {
      if (mounted) setState(() => _error = tr(e.message));
    } catch (_) {
      if (mounted) setState(() => _error = tr('Could not get your location.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: _busy
          ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.my_location, color: ZColors.blue),
      title: Text(
        tr('Use current location'),
        style: TextStyle(color: ZColors.blue, fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        _error ?? tr('Find cars near you and see how far each one is'),
        style: TextStyle(color: _error == null ? null : Colors.red),
      ),
      onTap: _busy ? null : _locate,
    );
  }
}

/// "Anna Nagar, Chennai · 4.5 km" when the distance is known.
String locationWithDistance(BuildContext context, Car car) {
  final state = AppScope.of(context);
  // Only "from you" when we have a GPS fix, not from the city centre.
  final km = state.gpsPoint == null ? null : state.distanceTo(car);
  return km == null ? car.location : '${car.location} · ${formatDistance(km)}';
}

/// Dialog with one text field. The dialog owns its controller, so it is
/// only disposed after the closing animation finishes.
Future<String?> promptText(
  BuildContext context, {
  required String title,
  required String label,
  required String action,
  String initial = '',
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _PromptDialog(
      title: title,
      label: label,
      action: action,
      initial: initial,
    ),
  );
}

class _PromptDialog extends StatefulWidget {
  const _PromptDialog({
    required this.title,
    required this.label,
    required this.action,
    required this.initial,
  });

  final String title;
  final String label;
  final String action;
  final String initial;

  @override
  State<_PromptDialog> createState() => _PromptDialogState();
}

class _PromptDialogState extends State<_PromptDialog> {
  late final _ctrl = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: widget.label),
        onSubmitted: (v) => Navigator.pop(context, v.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr('Cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _ctrl.text.trim()),
          child: Text(widget.action),
        ),
      ],
    );
  }
}

/// Bottom sheet to switch the app language; repaints every screen.
Future<void> pickLanguage(BuildContext context) async {
  final state = AppScope.read(context);
  final chosen = await showModalBottomSheet<AppLanguage>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              'Language / மொழி',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
          for (final l in AppLanguage.values)
            ListTile(
              leading: Icon(
                Icons.translate,
                color: tintOr(Icons.translate, ZColors.muted),
              ),
              title: Text(
                l.label,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              trailing: l == state.language
                  ? const Icon(Icons.check_circle, color: ZColors.success)
                  : null,
              onTap: () => Navigator.pop(ctx, l),
            ),
        ],
      ),
    ),
  );
  if (chosen == null || chosen == state.language) return;
  state.setLanguage(chosen);
  rebuildAllScreens();
}

/// Marks every element dirty so `tr()` texts — including ones in const
/// widgets — pick up a new language without restarting the app.
void rebuildAllScreens() {
  void mark(Element e) {
    e.markNeedsBuild();
    e.visitChildren(mark);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(mark);
}

/// Pill-style tabs under an app bar, as in ZYN Business.
class SegmentedTabs extends StatelessWidget implements PreferredSizeWidget {
  const SegmentedTabs({super.key, required this.tabs});

  final List<Widget> tabs;

  @override
  Size get preferredSize => const Size.fromHeight(52);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: ZColors.border.withValues(alpha: ZColors.dark ? 0.35 : 0.35),
        borderRadius: BorderRadius.circular(14),
      ),
      child: TabBar(
        tabs: tabs,
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        labelPadding: EdgeInsets.zero,
        labelColor: ZColors.primary,
        unselectedLabelColor: ZColors.muted,
        labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
        unselectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        indicator: BoxDecoration(
          color: ZColors.card,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 6,
              offset: const Offset(0, 1),
            ),
          ],
        ),
      ),
    );
  }
}

/// The company behind ZYN: shown on the splash, in About, under Account
/// and in the sign-up terms.
const companyName = 'Zynora Technology Private Limited';

/// The company mark: ZYNORA in tilted colour tiles over "TECHNOLOGY PRIVATE
/// LIMITED". The splash shows it at [size] 22; footers use it smaller.
class ZynoraMark extends StatelessWidget {
  const ZynoraMark({super.key, this.size = 22, this.taglineColor});

  /// Size of one tile.
  final double size;

  /// Defaults to the splash's grey in light theme, muted in dark.
  final Color? taglineColor;

  static const _letters = [
    ('Z', Color(0xFF1E7BE3), Color(0xFF155FC0), -0.08),
    ('Y', Color(0xFFF2B01E), Color(0xFFD08F0A), 0.06),
    ('N', Color(0xFF2E9E4F), Color(0xFF1F7E3B), -0.05),
    ('O', Color(0xFF2B8BE6), Color(0xFF1C6CC4), 0.07),
    ('R', Color(0xFFDD3530), Color(0xFFB4211F), -0.06),
    ('A', Color(0xFF1FA2C9), Color(0xFF1480A3), 0.05),
  ];

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: companyName,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final l in _letters)
                Transform.rotate(
                  angle: l.$4,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: size * 0.023),
                    child: LetterTile(
                      letter: l.$1,
                      color: l.$2,
                      shade: l.$3,
                      size: size,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: size * 0.27),
          Text(
            tr('TECHNOLOGY PRIVATE LIMITED'),
            style: TextStyle(
              fontSize: size * 0.45,
              fontWeight: FontWeight.w600,
              letterSpacing: size * 0.16,
              color:
                  taglineColor ??
                  (ZColors.dark ? ZColors.muted : const Color(0xFF3F4650)),
            ),
          ),
        ],
      ),
    );
  }
}

/// The ZYNORA tiles of [ZynoraMark], small enough to sit inside a line of
/// text.
class ZynoraWord extends StatelessWidget {
  const ZynoraWord({super.key, this.size = 13});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final l in ZynoraMark._letters)
          Transform.rotate(
            angle: l.$4,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: size * 0.03),
              child: LetterTile(
                letter: l.$1,
                color: l.$2,
                shade: l.$3,
                size: size,
              ),
            ),
          ),
      ],
    );
  }
}

/// [template] translated, with {company} drawn as the ZYNORA tiles and
/// "Technology Private Limited" after them, so the company looks the same
/// in sentences as on the splash.
class CompanyText extends StatelessWidget {
  const CompanyText(
    this.template, {
    super.key,
    this.style,
    this.textAlign = TextAlign.start,
  });

  final String template;
  final TextStyle? style;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final parts = tr(template, {'company': '\u0001'}).split('\u0001');
    final size = (style?.fontSize ?? 14) * 1.1;
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          for (var i = 0; i < parts.length; i++) ...[
            TextSpan(text: parts[i]),
            if (i < parts.length - 1) ...[
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: ZynoraWord(size: size),
                ),
              ),
              const TextSpan(
                text: 'Technology Private Limited',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ],
        ],
      ),
      textAlign: textAlign,
      semanticsLabel: tr(template, {'company': companyName}),
    );
  }
}
