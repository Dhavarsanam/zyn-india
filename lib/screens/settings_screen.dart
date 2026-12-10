import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../config/legal.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'admin_review_demo_screen.dart';
import 'legal_screen.dart';
import '../l10n/tr.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final hasPhone = (state.user?.phone ?? '').isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: Text(tr('Settings'))),
      body: ListView(
        children: [
          const _Header('Language'),
          ZGroup(
            indent: 72,
            children: [
              ListTile(
                leading: IconChip(Icons.translate),
                title: Text(tr('App language')),
                subtitle: Text(state.language.label),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => pickLanguage(context),
              ),
            ],
          ),
          const _Header('Appearance'),
          ZCard(
            padding: const EdgeInsets.all(12),
            child: SegmentedButton<ThemeMode>(
              segments: [
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: Icon(
                    Icons.light_mode_outlined,
                    color: tintOr(Icons.light_mode_outlined, ZColors.primary),
                  ),
                  label: Text(tr('Light')),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: Icon(
                    Icons.dark_mode_outlined,
                    color: tintOr(Icons.dark_mode_outlined, ZColors.primary),
                  ),
                  label: Text(tr('Dark')),
                ),
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: Icon(
                    Icons.brightness_auto_outlined,
                    color: tintOr(
                      Icons.brightness_auto_outlined,
                      ZColors.primary,
                    ),
                  ),
                  label: Text(tr('System')),
                ),
              ],
              selected: {state.themeMode},
              onSelectionChanged: (s) => state.setThemeMode(s.first),
            ),
          ),
          const _Header('Privacy'),
          ZGroup(
            indent: 72,
            children: [
              SwitchListTile(
                secondary: IconChip(Icons.phone_outlined),
                title: Text(tr('Show my phone number on my ads')),
                subtitle: Text(
                  hasPhone
                      ? tr('Subscribed buyers can call or WhatsApp you')
                      : tr('Add a phone number in your profile first'),
                ),
                value: hasPhone && state.showPhoneOnAds,
                onChanged: hasPhone ? state.setShowPhone : null,
              ),
              ListTile(
                leading: IconChip(Icons.block),
                title: Text(tr('Blocked users')),
                subtitle: Text(
                  state.blockedSellers.isEmpty
                      ? tr('No one is blocked')
                      : tr('{n} blocked', {'n': state.blockedSellers.length}),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const _BlockedScreen()),
                ),
              ),
            ],
          ),
          const _Header('History'),
          ZGroup(
            indent: 72,
            children: [
              ListTile(
                leading: IconChip(Icons.manage_search),
                title: Text(tr('Clear search history')),
                subtitle: Text(
                  tr('{n} recent searches', {'n': state.recentSearches.length}),
                ),
                enabled: state.recentSearches.isNotEmpty,
                onTap: () {
                  state.clearRecentSearches();
                  showSnack(context, tr('Search history cleared'));
                },
              ),
              ListTile(
                leading: IconChip(Icons.history),
                title: Text(tr('Clear recently viewed')),
                subtitle: Text(
                  tr('{n} cars', {'n': state.recentlyViewed.length}),
                ),
                enabled: state.recentlyViewed.isNotEmpty,
                onTap: () {
                  state.clearRecentlyViewed();
                  showSnack(context, tr('Recently viewed cleared'));
                },
              ),
              ListTile(
                leading: IconChip(Icons.notifications_off_outlined),
                title: Text(tr('Clear notifications')),
                enabled: state.notifications.isNotEmpty,
                onTap: () {
                  state.clearNotifications();
                  showSnack(context, tr('Notifications cleared'));
                },
              ),
            ],
          ),
          // Lets a user approve their own ads: never in a store build.
          if (kDebugMode || Legal.showDemoTools) ...[
            const _Header('Admin approval'),
            ZGroup(
              indent: 72,
              children: [
                ListTile(
                  leading: const IconChip(Icons.fact_check_outlined),
                  title: Text(tr('Admin approval (demo)')),
                  subtitle: Text(
                    tr('{n} waiting', {
                      'n':
                          state.adsInReview.length +
                          state.editsInReview.length +
                          (state.pendingProfile == null ? 0 : 1),
                    }),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AdminReviewDemoScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ],
          const _Header('Account & data'),
          ZGroup(
            indent: 72,
            children: [
              ListTile(
                leading: const IconChip(
                  Icons.delete_forever_outlined,
                  color: Colors.red,
                ),
                title: Text(
                  tr('Delete account'),
                  style: TextStyle(color: Colors.red),
                ),
                subtitle: Text(
                  tr('Delete your account and all your data from ZYN'),
                ),
                onTap: () => deleteAccountFlow(context),
              ),
              ListTile(
                leading: const IconChip(Icons.privacy_tip_outlined),
                title: Text(tr('Legal & privacy')),
                subtitle: Text(
                  tr('Privacy Policy, Terms of Use, grievance officer'),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LegalScreen()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
      child: Text(
        tr(text),
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
          color: ZColors.primary,
        ),
      ),
    );
  }
}

class _BlockedScreen extends StatelessWidget {
  const _BlockedScreen();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final blocked = state.blockedSellers.entries.toList();
    return Scaffold(
      appBar: AppBar(title: Text(tr('Blocked users'))),
      body: blocked.isEmpty
          ? EmptyState(
              icon: Icons.block,
              title: tr('No blocked users'),
              message: tr(
                'People you block from a chat or seller profile show up here.',
              ),
            )
          : ListView(
              children: [
                for (final e in blocked)
                  ListTile(
                    leading: UserAvatar(name: e.value),
                    title: Text(e.value),
                    trailing: TextButton(
                      onPressed: () {
                        state.unblockSeller(e.key);
                        showSnack(
                          context,
                          tr('{name} unblocked', {'name': e.value}),
                        );
                      },
                      child: Text(tr('Unblock')),
                    ),
                  ),
              ],
            ),
    );
  }
}
