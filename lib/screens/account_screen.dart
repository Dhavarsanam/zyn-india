import 'package:flutter/material.dart';

import '../models/car.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../payments/payments_screen.dart';
import '../widgets/common.dart';
import 'compare_screen.dart';
import 'help_screen.dart';
import 'legal_screen.dart';
import 'login_screen.dart';
import 'saved_searches_screen.dart';
import 'profile_edit_screen.dart';
import 'rent_request_screen.dart';
import 'seller_profile_screen.dart';
import 'settings_screen.dart';
import 'subscription_screen.dart';
import 'site_visits_screen.dart';
import '../l10n/tr.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  void _push(BuildContext context, Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  Future<void> _logout(BuildContext context, AppState state) async {
    final ok = await confirm(
      context,
      title: tr('Logout'),
      message: tr(
        'Your ads, chats and favourites stay saved on this phone and come back when you log in again.',
      ),
      action: tr('Logout'),
    );
    if (!ok || !context.mounted) return;
    state.logout();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final user = state.user;
    if (user == null) return const SizedBox.shrink();
    final upcoming = state.bookings.where((b) => b.isUpcoming).length;
    final rentUpcoming = state.rentRequests.where((r) => r.isUpcoming).length;

    return Scaffold(
      appBar: AppBar(title: Text(tr('Account'), style: tabTitleStyle)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 100),
        children: [
          ZCard(
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            onTap: () => _push(context, const ProfileEditScreen()),
            child: Row(
              children: [
                UserAvatar(
                  name: user.name,
                  photoPath: user.avatarPath,
                  radius: 34,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      if (user.phone.isNotEmpty)
                        Text(
                          '+91 ${user.phone}',
                          style: TextStyle(color: ZColors.muted),
                        ),
                      if (user.email.isNotEmpty)
                        Text(
                          user.email,
                          style: TextStyle(color: ZColors.muted),
                        ),
                      if (state.pendingProfile != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            tr('⏳ Profile change under review'),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFFB8C00),
                            ),
                          ),
                        ),
                      const SizedBox(height: 6),
                      Text(
                        tr('View and edit profile'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          decoration: TextDecoration.underline,
                          color: ZColors.blue,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (user.phone.isEmpty)
            ZCard(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              padding: const EdgeInsets.all(12),
              color: ZColors.tealLight,
              onTap: () => _push(context, const ProfileEditScreen()),
              child: Row(
                children: [
                  const IconChip(Icons.phone_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      tr(
                        'Add your phone number so buyers can call or WhatsApp you.',
                      ),
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
          // Plan card, as in ZYN Business.
          ZCard(
            color: state.subscribed ? ZColors.brand : null,
            padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
            onTap: () => _push(context, const SubscriptionScreen()),
            child: Row(
              children: [
                IconChip(
                  Icons.workspace_premium_outlined,
                  color: state.subscribed
                      ? ZColors.yellow
                      : const Color(0xFFF9A825),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('Subscription'),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: state.subscribed
                              ? Colors.white
                              : ZColors.primary,
                        ),
                      ),
                      Text(
                        state.subscribed
                            ? tr('Active — you can call sellers')
                            : tr('Free plan — chat only'),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: state.subscribed
                              ? Colors.white70
                              : ZColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: state.subscribed
                        ? ZColors.teal
                        : ZColors.primary,
                  ),
                  onPressed: () => _push(context, const SubscriptionScreen()),
                  child: Text(tr(state.subscribed ? 'Manage' : 'Upgrade')),
                ),
              ],
            ),
          ),
          SectionHeader(title: tr('My activity')),
          ZGroup(
            indent: 72,
            children: [
              _Tile(
                icon: Icons.storefront_outlined,
                title: tr('My public profile'),
                subtitle: tr('How buyers see you, and your reviews'),
                onTap: () => _push(
                  context,
                  SellerProfileScreen(
                    sellerId: Car.myId,
                    sellerName: user.name,
                    sellerSince: state.memberSince,
                    sellerType: 'Individual',
                  ),
                ),
              ),
              _Tile(
                icon: Icons.event_available_outlined,
                title: tr('My site visits'),
                subtitle: upcoming == 0
                    ? tr('Property visits you booked')
                    : tr('{n} upcoming', {'n': upcoming}),
                onTap: () => _push(context, const SiteVisitsScreen()),
              ),
              _Tile(
                icon: Icons.car_rental_outlined,
                title: tr('My rent requests'),
                subtitle: rentUpcoming == 0
                    ? tr('Cars and bikes you asked to rent')
                    : tr('{n} upcoming', {'n': rentUpcoming}),
                onTap: () => _push(context, const RentRequestsScreen()),
              ),
              _Tile(
                icon: Icons.bookmark_border,
                title: tr('Saved searches'),
                subtitle: state.savedSearches.isEmpty
                    ? tr('Save a search to track new matches')
                    : state.totalNewMatches > 0
                    ? tr('{n} new matching ads', {'n': state.totalNewMatches})
                    : tr('{n} saved', {'n': state.savedSearches.length}),
                onTap: () => _push(context, const SavedSearchesScreen()),
              ),
              _Tile(
                icon: Icons.compare_arrows,
                title: tr('Compare cars'),
                subtitle: tr('{n} of {max} selected', {
                  'n': state.compareCars.length,
                  'max': AppState.maxCompare,
                }),
                onTap: () => _push(context, const CompareScreen()),
              ),
            ],
          ),
          SectionHeader(title: tr('Settings & help')),
          ZGroup(
            indent: 72,
            children: [
              _Tile(
                icon: Icons.receipt_long_outlined,
                title: tr('Payments'),
                subtitle: tr('Plan payments and receipts'),
                onTap: () => _push(context, const PaymentsScreen()),
              ),
              _Tile(
                icon: Icons.settings_outlined,
                title: tr('Settings'),
                subtitle: tr('Phone visibility, blocked users, delete account'),
                onTap: () => _push(context, const SettingsScreen()),
              ),
              _Tile(
                icon: Icons.help_outline,
                title: tr('Help & Safety'),
                subtitle: tr('FAQs and safety tips'),
                onTap: () => _push(context, const HelpScreen()),
              ),
              _Tile(
                icon: Icons.privacy_tip_outlined,
                title: tr('Legal & privacy'),
                subtitle: tr('Privacy Policy, terms, delete account'),
                onTap: () => _push(context, const LegalScreen()),
              ),
              _Tile(
                icon: Icons.info_outline,
                title: tr('About ZYN India'),
                onTap: () => showAboutDialog(
                  context: context,
                  applicationName: 'ZYN India',
                  applicationVersion: '1.0.0',
                  applicationIcon: const ZynLogo(size: 18),
                  children: [
                    const SizedBox(height: 16),
                    CompanyText(
                      '© 2026 {company}',
                      style: TextStyle(fontSize: 12.5, color: ZColors.muted),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      tr(
                        'Buy and sell cars, bikes, phones, electronics and properties near you.',
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Center(child: ZynoraMark(size: 18)),
                    const SizedBox(height: 10),
                    Center(
                      child: Text(
                        tr('Developed by {name}', {'name': 'D²'}),
                        style: TextStyle(fontSize: 11, color: ZColors.muted),
                      ),
                    ),
                  ],
                ),
              ),
              _Tile(
                icon: Icons.logout,
                title: tr('Logout'),
                onTap: () => _logout(context, state),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Center(child: ZynLogo(size: 20)),
          const SizedBox(height: 6),
          Center(
            child: Text(
              tr('Version 1.0.0'),
              style: TextStyle(fontSize: 11, color: ZColors.muted),
            ),
          ),
          const SizedBox(height: 18),
          Center(
            child: Text(
              tr('A product of'),
              style: TextStyle(fontSize: 11, color: ZColors.muted),
            ),
          ),
          const SizedBox(height: 8),
          const Center(child: ZynoraMark(size: 16)),
          const SizedBox(height: 14),
          // Quiet developer credit at the very bottom.
          Center(
            child: Text(
              tr('Developed by {name}', {'name': 'D²'}),
              style: TextStyle(
                fontSize: 10.5,
                letterSpacing: 0.3,
                color: ZColors.muted.withValues(alpha: 0.8),
              ),
            ),
          ),
          // Clear of the raised SELL button.
          const SizedBox(height: 56),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: IconChip(icon),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: Icon(Icons.chevron_right, color: ZColors.muted),
      onTap: onTap,
    );
  }
}
