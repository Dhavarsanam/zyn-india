/// Legal pages and contacts that Google Play and Indian law require.
///
/// FILL THESE IN BEFORE THE PLAY STORE RELEASE. Each can also be set at
/// build time, e.g.
///
///     flutter build appbundle --dart-define=ZYN_PRIVACY_URL=https://…
///
/// * Privacy policy: Play Console › App content › Privacy policy needs the
///   same URL, and the app must link to it (Account › Legal, sign-up).
/// * Account deletion URL: Play Console › Data safety asks for a web page
///   where people can request deletion without the app.
/// * Grievance officer: IT Rules 2021 (India) — name and contact shown in
///   the app for complaints about listings and users.
class Legal {
  Legal._();

  static const privacyUrl = String.fromEnvironment('ZYN_PRIVACY_URL');
  static const termsUrl = String.fromEnvironment('ZYN_TERMS_URL');
  static const deleteAccountUrl = String.fromEnvironment(
    'ZYN_DELETE_ACCOUNT_URL',
  );

  static const grievanceOfficer = String.fromEnvironment('ZYN_GRIEVANCE_NAME');
  static const grievanceEmail = String.fromEnvironment('ZYN_GRIEVANCE_EMAIL');
  static const companyAddress = String.fromEnvironment('ZYN_COMPANY_ADDRESS');

  /// Settings still missing; debug builds list them on the Legal screen.
  static List<String> get missing => [
    if (privacyUrl.isEmpty) 'ZYN_PRIVACY_URL',
    if (termsUrl.isEmpty) 'ZYN_TERMS_URL',
    if (deleteAccountUrl.isEmpty) 'ZYN_DELETE_ACCOUNT_URL',
    if (grievanceOfficer.isEmpty) 'ZYN_GRIEVANCE_NAME',
    if (grievanceEmail.isEmpty) 'ZYN_GRIEVANCE_EMAIL',
  ];

  /// The admin approval demo lets a user approve their own ads, so it only
  /// shows in debug builds (or with --dart-define=ZYN_DEMO=true).
  static const showDemoTools = bool.fromEnvironment('ZYN_DEMO');
}
