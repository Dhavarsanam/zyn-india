import 'ta.dart';

/// App languages. The English text itself is the translation key, so screens
/// stay readable: `Text(tr('Sell your car'))`.
enum AppLanguage {
  english('en', 'English'),
  tamil('ta', 'தமிழ்');

  const AppLanguage(this.code, this.label);
  final String code;
  final String label;
}

/// Set by [AppState]; the whole app is rebuilt when it changes.
AppLanguage currentLanguage = AppLanguage.english;

/// Translates [en] to the current language. `{name}` placeholders are
/// filled from [args]. Missing translations fall back to English.
String tr(String en, [Map<String, Object?> args = const {}]) {
  var s = currentLanguage == AppLanguage.tamil ? (tamil[en] ?? en) : en;
  args.forEach((k, v) => s = s.replaceAll('{$k}', '$v'));
  return s;
}
