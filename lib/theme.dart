import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

/// App colours. Most are getters that follow [dark], so screens pick up a
/// theme change on their next build (see `rebuildAllScreens`).
class ZColors {
  /// Set from the app root when the light / dark theme changes.
  static bool dark = false;

  /// ZYN dark teal. Same in both themes — for banners and badges that keep
  /// their white text.
  static const brand = Color(0xFF002F34);
  static const teal = Color(0xFF23E5DB);
  static const yellow = Color(0xFFFFCE32);
  static const blue = Color(0xFF3A77FF);
  static const success = Color(0xFF1B8A5A);

  /// Main text and icon colour.
  static Color get primary => dark ? const Color(0xFFE3F1F1) : brand;

  /// Background of selected tiles, chat bubbles and filled buttons, and the
  /// colour of text on them.
  static Color get accent => dark ? teal : brand;
  static Color get onAccent => dark ? brand : Colors.white;

  /// Page and card background.
  static Color get surface => dark ? const Color(0xFF0E1719) : Colors.white;

  /// Light grey panels (category tiles, quick actions, chips).
  static Color get bg =>
      dark ? const Color(0xFF1A2729) : const Color(0xFFF2F4F5);
  static Color get muted =>
      dark ? const Color(0xFF9CB4B6) : const Color(0xFF406367);
  static Color get border =>
      dark ? const Color(0xFF33474A) : const Color(0xFFCED6D7);
  static Color get tealLight =>
      dark ? const Color(0xFF12393A) : const Color(0xFFD8F8F6);

  /// Screen background: soft grey so white cards stand out (dark: the
  /// darkest surface, with cards a step lighter).
  static Color get page => dark ? surface : const Color(0xFFF3F5F6);

  /// Cards, inputs and sheets on top of [page].
  static Color get card => dark ? bg : Colors.white;

  /// Hairline border around cards.
  static Color get cardBorder => border.withValues(alpha: dark ? 0.6 : 0.45);
}

/// Corner radius used across cards, inputs and sheets.
const kRadius = 18.0;

ThemeData buildTheme({required bool dark}) {
  // The getters read ZColors.dark, so switch it while building this theme.
  final was = ZColors.dark;
  ZColors.dark = dark;
  try {
    return _buildTheme(dark);
  } finally {
    ZColors.dark = was;
  }
}

ThemeData _buildTheme(bool dark) {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: ZColors.brand,
      brightness: dark ? Brightness.dark : Brightness.light,
      primary: ZColors.accent,
      onPrimary: ZColors.onAccent,
      secondary: ZColors.teal,
      surface: ZColors.surface,
      onSurface: ZColors.primary,
    ),
    scaffoldBackgroundColor: ZColors.page,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.fuchsia: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      },
    ),
  );

  final radius = BorderRadius.circular(12);

  return base.copyWith(
    appBarTheme: AppBarTheme(
      backgroundColor: ZColors.page,
      foregroundColor: ZColors.primary,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: ZColors.primary,
        fontSize: 20,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: ZColors.accent,
        foregroundColor: ZColors.onAccent,
        minimumSize: const Size(64, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ZColors.primary,
        backgroundColor: ZColors.card,
        minimumSize: const Size(64, 52),
        side: BorderSide(color: ZColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    cardTheme: CardThemeData(
      color: ZColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kRadius),
        side: BorderSide(color: ZColors.cardBorder),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: ZColors.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: ZColors.card,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: ZColors.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: ZColors.primary,
      titleTextStyle: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: ZColors.primary,
      ),
      subtitleTextStyle: TextStyle(fontSize: 13, color: ZColors.muted),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: ZColors.primary,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: ZColors.card,
      border: OutlineInputBorder(borderRadius: radius),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: ZColors.cardBorder),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: ZColors.cardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: ZColors.teal, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: TextStyle(color: ZColors.muted),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: ZColors.card,
      selectedColor: ZColors.tealLight,
      side: BorderSide(color: ZColors.cardBorder),
      labelStyle: TextStyle(
        color: ZColors.primary,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: ZColors.primary,
      unselectedLabelColor: ZColors.muted,
      indicatorColor: ZColors.primary,
      indicatorSize: TabBarIndicatorSize.tab,
      labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
    ),
    dividerTheme: DividerThemeData(
      color: dark ? const Color(0xFF26373A) : const Color(0xFFE5E9EA),
      thickness: 1,
      space: 1,
    ),
    // Slider thumbs stay inside the 16px page edge.
    sliderTheme: const SliderThemeData(
      padding: EdgeInsets.symmetric(vertical: 18, horizontal: 10),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: ZColors.brand,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}

const _red = Color(0xFFE53935);
const _green = Color(0xFF2E9E4F);
const _blue = Color(0xFF1E88E5);
const _orange = Color(0xFFFB8C00);
const _amber = Color(0xFFF9A825);
const _purple = Color(0xFF8E24AA);
const _indigo = Color(0xFF3949AB);
const _teal = Color(0xFF00897B);
const _pink = Color(0xFFD81B60);
const _brown = Color(0xFF8D6E63);
const _slate = Color(0xFF546E7A);

/// A colour that suits each icon's meaning: red pins, green calls, blue
/// chats, orange calendars… Icons not listed (back, close, chevrons) stay
/// neutral.
final Map<IconData, Color> _iconTints = {
  // places
  Icons.location_on_outlined: _red,
  Icons.location_on: _red,
  Icons.my_location: _blue,
  Icons.map_outlined: _blue,
  Icons.explore_outlined: _blue,
  Icons.directions: _blue,
  Icons.public: _blue,
  // people, chat, calls
  Icons.person_outline: _teal,
  Icons.person: _teal,
  Icons.chat_bubble_outline: _blue,
  Icons.chat_bubble: _blue,
  Icons.send: _blue,
  Icons.call_outlined: _green,
  Icons.lock_outline: _amber,
  Icons.phone_outlined: _green,
  Icons.share_outlined: _blue,
  Icons.translate: _blue,
  Icons.help_outline: _blue,
  // trust and status
  Icons.verified_outlined: _green,
  Icons.check_circle: _green,
  Icons.check_circle_outline: _green,
  Icons.shield_outlined: _green,
  Icons.workspace_premium_outlined: _amber,
  Icons.star_rounded: _amber,
  Icons.star_half_rounded: _amber,
  Icons.star_outline_rounded: _amber,
  Icons.star_outline: _amber,
  Icons.block: _red,
  Icons.delete_outline: _red,
  Icons.delete_forever_outlined: _red,
  Icons.logout: _red,
  Icons.favorite: _red,
  Icons.favorite_border: _red,
  // money and selling
  Icons.sell_outlined: _green,
  Icons.local_offer_outlined: _green,
  Icons.currency_rupee: _green,
  Icons.shopping_bag_outlined: _teal,
  Icons.key_outlined: _orange,
  Icons.car_rental_outlined: _teal,
  Icons.badge_outlined: _indigo,
  Icons.verified_user_outlined: _green,
  Icons.storefront_outlined: _teal,
  Icons.calculate_outlined: Color(0xFFF4511E),
  Icons.insights_outlined: _purple,
  Icons.auto_awesome: _purple,
  Icons.auto_awesome_outlined: _purple,
  // dates and alerts
  Icons.event_available_outlined: _orange,
  Icons.calendar_today_outlined: _orange,
  Icons.history: _orange,
  Icons.restore: _orange,
  Icons.notifications_none: _amber,
  Icons.notifications_off_outlined: _amber,
  Icons.campaign_outlined: _orange,
  Icons.lightbulb_outline: _amber,
  // tools and settings
  Icons.compare_arrows: _indigo,
  Icons.bookmark_border: _indigo,
  Icons.bookmark: _indigo,
  Icons.manage_search: _indigo,
  Icons.table_chart_outlined: _indigo,
  Icons.tune: _indigo,
  Icons.swap_vert: _indigo,
  Icons.settings_outlined: _slate,
  Icons.settings_suggest: _slate,
  Icons.edit_outlined: _teal,
  Icons.edit_note: _teal,
  Icons.light_mode_outlined: _amber,
  Icons.dark_mode_outlined: _purple,
  Icons.brightness_auto_outlined: _slate,
  // photos
  Icons.photo_library_outlined: _pink,
  Icons.photo_camera_outlined: _pink,
  Icons.add_a_photo_outlined: _pink,
  Icons.camera_alt: _pink,
  // vehicle specs
  Icons.speed: _purple,
  Icons.local_gas_station_outlined: _orange,
  Icons.battery_full: _green,
  Icons.sd_storage_outlined: _slate,
  Icons.memory: _purple,
  Icons.aspect_ratio: _blue,
  Icons.inventory_2_outlined: _brown,
  Icons.rocket_launch_outlined: _amber,
  Icons.receipt_long_outlined: _teal,
  Icons.account_balance_outlined: _indigo,
  Icons.playlist_add: _teal,
  Icons.fact_check_outlined: _green,
  Icons.folder_outlined: _brown,
  Icons.local_taxi_outlined: _indigo,
  // categories and land
  Icons.directions_car_filled: _red,
  Icons.directions_car_filled_outlined: _red,
  Icons.directions_car_outlined: _red,
  Icons.two_wheeler: _orange,
  Icons.smartphone: _purple,
  Icons.devices_other: _blue,
  Icons.landscape: _green,
  Icons.terrain_outlined: _brown,
  Icons.square_foot: _brown,
  Icons.add_road: _slate,
  Icons.home_outlined: _teal,
  Icons.home: _teal,
  Icons.home_work_outlined: _teal,
  Icons.apartment: _teal,
  Icons.grass: _green,
  Icons.agriculture_outlined: _green,
  // added: status, contact, sub-categories
  Icons.verified: _green,
  Icons.trending_up: _green,
  Icons.hourglass_top_rounded: _orange,
  Icons.error_outline: _red,
  Icons.wifi_off: _slate,
  Icons.info_outline: _blue,
  Icons.mail_outline: _blue,
  Icons.chat_outlined: _blue,
  Icons.visibility_outlined: _slate,
  Icons.visibility_off_outlined: _slate,
  Icons.sell: _green,
  Icons.bolt_outlined: _amber,
  Icons.event_seat: _brown,
  Icons.tire_repair: _slate,
  Icons.time_to_leave: _red,
  Icons.airport_shuttle: _indigo,
  Icons.airport_shuttle_outlined: _indigo,
  Icons.motorcycle: _orange,
  Icons.sports_motorsports_outlined: _orange,
  Icons.electric_moped_outlined: _green,
  Icons.phone_android: _purple,
  Icons.tablet_android: _purple,
  Icons.watch_outlined: _purple,
  Icons.headphones: _blue,
  Icons.speaker_outlined: _blue,
  Icons.cable: _slate,
  Icons.tv: _blue,
  Icons.laptop_mac: _blue,
  Icons.sports_esports_outlined: _pink,
};

/// The icon's own colour, or [fallback] for neutral icons.
Color tintOr(IconData icon, Color fallback) => _iconTints[icon] ?? fallback;

/// Large title for the main tabs (Chats, My Ads, Account).
TextStyle get tabTitleStyle => TextStyle(
  color: ZColors.primary,
  fontSize: 26,
  fontWeight: FontWeight.w900,
  letterSpacing: -0.6,
);
