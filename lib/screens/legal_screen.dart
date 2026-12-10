import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../config/legal.dart';
import '../l10n/tr.dart';
import '../services/launcher.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'login_screen.dart';

/// Asks, then deletes the account and everything it made (profile, ads,
/// photos, chats, payments history) and returns to the login screen.
/// Google Play requires this to be reachable inside the app.
Future<void> deleteAccountFlow(BuildContext context) async {
  final ok = await confirm(
    context,
    title: tr('Delete your account?'),
    message: tr(
      'Your profile, ads, photos, chats, favourites and payment history will be permanently deleted. This cannot be undone.',
    ),
    action: tr('Delete account'),
  );
  if (!ok || !context.mounted) return;
  final nav = Navigator.of(context);
  await AppScope.read(context).deleteAllData();
  nav.pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const LoginScreen()),
    (_) => false,
  );
}

/// Opens a legal page in the browser, or says it isn't available yet.
Future<void> openLegalUrl(BuildContext context, String url) async {
  if (url.isEmpty || !await Launcher.openUrl(url)) {
    if (context.mounted) {
      showSnack(context, tr('This page is not available right now'));
    }
  }
}

/// Privacy policy, terms, account deletion and the grievance officer —
/// what Google Play and the IT Rules 2021 ask an app like ZYN to show.
class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final missing = Legal.missing;
    return Scaffold(
      backgroundColor: ZColors.page,
      appBar: AppBar(title: Text(tr('Legal & privacy'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          if (kDebugMode && missing.isNotEmpty)
            ZCard(
              color: const Color(0xFFFFF3E0),
              child: Text(
                'Set before release (--dart-define): ${missing.join(', ')}',
                style: const TextStyle(color: Color(0xFFE65100), fontSize: 12),
              ),
            ),
          SectionHeader(title: tr('Policies')),
          ZGroup(
            indent: 72,
            children: [
              ListTile(
                leading: const IconChip(Icons.privacy_tip_outlined),
                title: Text(tr('Privacy Policy')),
                subtitle: Text(tr('What we collect and how we use it')),
                trailing: const Icon(Icons.open_in_new, size: 18),
                onTap: () => openLegalUrl(context, Legal.privacyUrl),
              ),
              ListTile(
                leading: const IconChip(Icons.gavel_outlined),
                title: Text(tr('Terms of Use')),
                subtitle: Text(tr('Rules for buying, selling and posting')),
                trailing: const Icon(Icons.open_in_new, size: 18),
                onTap: () => openLegalUrl(context, Legal.termsUrl),
              ),
            ],
          ),
          SectionHeader(title: tr('Grievance officer')),
          ZCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(
                    'For complaints about an ad, a user or your data, contact our grievance officer. We acknowledge complaints within 24 hours and resolve them within 15 days.',
                  ),
                  style: TextStyle(color: ZColors.muted, fontSize: 13),
                ),
                const SizedBox(height: 12),
                if (Legal.grievanceOfficer.isNotEmpty)
                  Text(
                    Legal.grievanceOfficer,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                const SizedBox(height: 2),
                CompanyText('{company}', style: const TextStyle(fontSize: 13)),
                if (Legal.companyAddress.isNotEmpty) Text(Legal.companyAddress),
                if (Legal.grievanceEmail.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: () =>
                        openLegalUrl(context, 'mailto:${Legal.grievanceEmail}'),
                    child: Text(
                      Legal.grievanceEmail,
                      style: const TextStyle(
                        color: ZColors.teal,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          SectionHeader(title: tr('Your account')),
          ZGroup(
            indent: 72,
            children: [
              ListTile(
                leading: const IconChip(
                  Icons.person_remove_outlined,
                  color: Colors.red,
                ),
                title: Text(tr('Delete account')),
                subtitle: Text(
                  tr('Delete your account and all your data from ZYN'),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => deleteAccountFlow(context),
              ),
              if (Legal.deleteAccountUrl.isNotEmpty)
                ListTile(
                  leading: const IconChip(Icons.language),
                  title: Text(tr('Request deletion on the web')),
                  subtitle: Text(tr('If you no longer have the app')),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => openLegalUrl(context, Legal.deleteAccountUrl),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
