import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/tr.dart';
import 'screens/splash_screen.dart';
import 'state/app_state.dart';
import 'theme.dart';
import 'widgets/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Category pictures come from Microsoft Fluent Emoji (MIT licence).
  LicenseRegistry.addLicense(
    () => Stream.value(
      const LicenseEntryWithLineBreaks(['fluentui-emoji'], _fluentLicense),
    ),
  );
  final prefs = await SharedPreferences.getInstance();
  runApp(ZynApp(state: AppState(prefs)));
}

class ZynApp extends StatefulWidget {
  const ZynApp({super.key, required this.state});

  final AppState state;

  @override
  State<ZynApp> createState() => _ZynAppState();
}

class _ZynAppState extends State<ZynApp> with WidgetsBindingObserver {
  static final _light = buildTheme(dark: false);
  static final _dark = buildTheme(dark: true);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // "System" theme follows the phone's dark mode switch.
  @override
  void didChangePlatformBrightness() => setState(() {});

  bool get _isDark => switch (widget.state.themeMode) {
    ThemeMode.dark => true,
    ThemeMode.light => false,
    ThemeMode.system =>
      WidgetsBinding.instance.platformDispatcher.platformBrightness ==
          Brightness.dark,
  };

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return AppScope(
      state: state,
      child: ListenableBuilder(
        listenable: state,
        builder: (_, _) {
          final dark = _isDark;
          if (dark != ZColors.dark) {
            ZColors.dark = dark;
            // ZColors are read at build time, so repaint every screen.
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => rebuildAllScreens(),
            );
          }
          return MaterialApp(
            title: 'ZYN',
            debugShowCheckedModeBanner: false,
            theme: _light,
            darkTheme: _dark,
            themeMode: dark ? ThemeMode.dark : ThemeMode.light,
            // No cross-fade: hand-coloured widgets switch instantly anyway.
            themeAnimationDuration: Duration.zero,
            locale: Locale(state.language.code),
            supportedLocales: [
              for (final l in AppLanguage.values) Locale(l.code),
            ],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}

const _fluentLicense = '''MIT License

Copyright (c) Microsoft Corporation.

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.''';
