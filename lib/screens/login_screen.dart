import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/legal.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/premium.dart';
import 'legal_screen.dart';
import 'main_shell.dart';
import '../l10n/tr.dart';

/// Welcome slides, then Create account or Log in. Accounts live on this
/// phone only (no backend yet), so there is no OTP to pretend with.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _pages = PageController();
  int _page = 0;

  /// Colour and the small icons floating round each slide's picture.
  static const _art = [
    (
      Color(0xFF00897B),
      [
        Icons.two_wheeler,
        Icons.smartphone,
        Icons.landscape,
        Icons.devices_other,
      ],
    ),
    (
      Color(0xFFF4511E),
      [
        Icons.photo_camera_outlined,
        Icons.currency_rupee,
        Icons.verified_outlined,
        Icons.speed,
      ],
    ),
    (
      Color(0xFF3949AB),
      [
        Icons.chat_bubble_outline,
        Icons.local_offer_outlined,
        Icons.call_outlined,
        Icons.event_available_outlined,
      ],
    ),
  ];

  static const _slides = [
    (
      Icons.directions_car_filled,
      'Cars, Bikes, Phones, Electronics, Properties',
      'Browse cars, bikes, phones, electronics and properties near you, filter by budget and compare.',
    ),
    (
      Icons.sell_outlined,
      'Sell anything — even land — in minutes',
      'Post an ad with real photos and reach buyers near you instantly.',
    ),
    (
      Icons.event_available_outlined,
      'Chat & make offers',
      'Message sellers, make offers and book site visits for properties.',
    ),
  ];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _open(Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final returning = AppScope.of(context).account != null;
    final tint = _art[_page].$1;
    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.center,
            colors: [tint.withValues(alpha: 0.10), ZColors.page],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                child: Row(
                  children: [
                    const ZynLogo(size: 26),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => pickLanguage(context),
                      icon: Icon(
                        Icons.translate,
                        size: 18,
                        color: tintOr(Icons.translate, ZColors.primary),
                      ),
                      label: Text(tr('Language')),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pages,
                  itemCount: _slides.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (_, i) {
                    final s = _slides[i];
                    return Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _SlideArt(
                              icon: s.$1,
                              color: _art[i].$1,
                              around: _art[i].$2,
                            ),
                            const SizedBox(height: 24),
                            Text(
                              tr(s.$2),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 22,
                                height: 1.25,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                                color: ZColors.primary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              tr(s.$3),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14.5,
                                height: 1.4,
                                color: ZColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              PageDots(
                count: _slides.length,
                index: _page,
                color: ZColors.primary,
                size: 8,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 28, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Someone who logged out sees Log in first.
                    if (returning) ...[
                      FilledButton(
                        onPressed: () => _open(const SignInScreen()),
                        child: Text(tr('Log in')),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: () => _open(const ProfileSetupScreen()),
                        child: Text(tr('Create account')),
                      ),
                    ] else ...[
                      FilledButton(
                        onPressed: () => _open(const ProfileSetupScreen()),
                        child: Text(tr('Create account')),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: () => _open(const SignInScreen()),
                        child: Text(tr('Log in')),
                      ),
                    ],
                    const SizedBox(height: 12),
                    CompanyText(
                      'By continuing you agree to the ZYN Terms of Use and Privacy Policy of {company}.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11.5, color: ZColors.muted),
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
}

/// A slide's picture: soft rings, a gradient disc with the main icon, and
/// four small icons round it that pop in one after another.
class _SlideArt extends StatelessWidget {
  const _SlideArt({
    required this.icon,
    required this.color,
    required this.around,
  });

  final IconData icon;
  final Color color;
  final List<IconData> around;

  static const _spots = [
    Alignment(-0.95, -0.55),
    Alignment(0.95, -0.7),
    Alignment(0.9, 0.75),
    Alignment(-0.85, 0.8),
  ];

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    Widget ring(double d, double a) => Container(
      width: d,
      height: d,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: a),
      ),
    );
    Widget popIn(int i, Widget child) => still
        ? child
        : TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: Duration(milliseconds: 380 + i * 120),
            curve: Curves.easeOutBack,
            builder: (_, v, c) => Opacity(
              opacity: v.clamp(0, 1),
              child: Transform.scale(scale: v, child: c),
            ),
            child: child,
          );
    return SizedBox(
      width: 250,
      height: 220,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ring(220, 0.07),
          ring(170, 0.11),
          popIn(
            0,
            Container(
              width: 116,
              height: 116,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color.lerp(color, Colors.white, 0.2)!, color],
                ),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.4),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Icon(icon, size: 54, color: Colors.white),
            ),
          ),
          for (var i = 0; i < around.length; i++)
            Align(
              alignment: _spots[i],
              child: popIn(
                i + 1,
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: ZColors.card,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.10),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(
                    around[i],
                    size: 22,
                    color: tintOr(around[i], color),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Big title and subtitle at the top of the sign-up and log-in pages.
class _AuthHeader extends StatelessWidget {
  const _AuthHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: ZColors.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: TextStyle(fontSize: 14, height: 1.4, color: ZColors.muted),
          ),
        ],
      ),
    );
  }
}

/// "Already have an account? Log in" style switch at the bottom.
class _SwitchLink extends StatelessWidget {
  const _SwitchLink({
    required this.question,
    required this.action,
    required this.onTap,
  });

  final String question;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Text(question, style: TextStyle(color: ZColors.muted)),
        ),
        TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            foregroundColor: ZColors.blue,
            visualDensity: VisualDensity.compact,
          ),
          child: Text(action),
        ),
      ],
    );
  }
}

/// Password box with a show / hide eye.
class _PasswordField extends StatefulWidget {
  const _PasswordField({
    required this.controller,
    required this.label,
    this.validator,
    this.action = TextInputAction.next,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String>? validator;
  final TextInputAction action;
  final VoidCallback? onSubmitted;

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: _hidden,
      textInputAction: widget.action,
      onFieldSubmitted: (_) => widget.onSubmitted?.call(),
      decoration: InputDecoration(
        labelText: widget.label,
        prefixIcon: Icon(
          Icons.lock_outline,
          color: tintOr(Icons.lock_outline, ZColors.muted),
        ),
        suffixIcon: IconButton(
          tooltip: tr(_hidden ? 'Show password' : 'Hide password'),
          icon: Icon(
            _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            color: ZColors.muted,
          ),
          onPressed: () => setState(() => _hidden = !_hidden),
        ),
      ),
      validator: widget.validator,
    );
  }
}

String? _validatePassword(String? v) {
  v = v ?? '';
  if (v.length < 6) return tr('Use at least 6 characters');
  return null;
}

String? _requiredPhone(String? v) {
  if ((v ?? '').trim().isEmpty) return tr('Enter your mobile number');
  return validatePhone(v);
}

void _goHome(BuildContext context) => Navigator.pushAndRemoveUntil(
  context,
  MaterialPageRoute(builder: (_) => const MainShell()),
  (_) => false,
);

/// Sign up: profile details plus a password for logging back in.
class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _city;
  bool _agreed = false;
  bool _showTermsError = false;

  @override
  void dispose() {
    for (final c in [_name, _phone, _email, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  void _continue() {
    final ok = _formKey.currentState!.validate();
    setState(() => _showTermsError = !_agreed);
    if (!ok || !_agreed) return;
    final state = AppScope.read(context);
    if (_city != null) state.setCity(_city!);
    state.signUp(
      name: _name.text.trim(),
      phone: _phone.text.trim(),
      email: _email.text.trim(),
      password: _password.text,
    );
    _goHome(context);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    _city ??= state.city;

    return Scaffold(
      appBar: AppBar(),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            _AuthHeader(
              title: tr('Create your account'),
              subtitle: tr(
                'Buyers will see your name on your ads. Your phone number is shown only if you allow it.',
              ),
            ),
            ZCard(
              child: Column(
                children: [
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: tr('Your name *'),
                      prefixIcon: Icon(
                        Icons.person_outline,
                        color: tintOr(Icons.person_outline, ZColors.muted),
                      ),
                    ),
                    validator: (v) => (v ?? '').trim().length < 2
                        ? tr('Please enter your name')
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    maxLength: 10,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: tr('Phone number'),
                      prefixIcon: Icon(
                        Icons.phone_outlined,
                        color: tintOr(Icons.phone_outlined, ZColors.muted),
                      ),
                      prefixText: '+91  ',
                      helperText: tr('You log in with this number'),
                      counterText: '',
                    ),
                    validator: (v) {
                      final e = _requiredPhone(v);
                      if (e != null) return e;
                      return state.hasAccount(v!.trim())
                          ? tr(
                              'This number already has an account. Log in instead.',
                            )
                          : null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: tr('Email'),
                      prefixIcon: Icon(
                        Icons.mail_outline,
                        color: tintOr(Icons.mail_outline, ZColors.muted),
                      ),
                    ),
                    validator: (v) {
                      v = (v ?? '').trim();
                      if (v.isEmpty) return null;
                      return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)
                          ? null
                          : tr('Enter a valid email');
                    },
                  ),
                  const SizedBox(height: 14),
                  _PasswordField(
                    controller: _password,
                    label: tr('Password *'),
                    validator: _validatePassword,
                  ),
                  const SizedBox(height: 14),
                  _PasswordField(
                    controller: _confirm,
                    label: tr('Confirm password *'),
                    action: TextInputAction.done,
                    validator: (v) => v != _password.text
                        ? tr('Passwords do not match')
                        : null,
                  ),
                  const SizedBox(height: 14),
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () async {
                      final c = await pickCity(context, _city!);
                      if (c != null) setState(() => _city = c);
                    },
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: tr('City'),
                        prefixIcon: Icon(
                          Icons.location_on_outlined,
                          color: tintOr(
                            Icons.location_on_outlined,
                            ZColors.muted,
                          ),
                        ),
                        suffixIcon: const Icon(Icons.arrow_drop_down),
                      ),
                      child: Text(_city!),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 16, 0),
              child: CheckboxListTile(
                value: _agreed,
                onChanged: (v) => setState(() {
                  _agreed = v ?? false;
                  if (_agreed) _showTermsError = false;
                }),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                title: CompanyText(
                  'I agree to the ZYN Terms of Use and Privacy Policy of {company}',
                  style: const TextStyle(fontSize: 13.5),
                ),
                subtitle: _showTermsError
                    ? Text(
                        tr('Please accept to continue'),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFFE53935),
                        ),
                      )
                    : null,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 44),
              child: Wrap(
                spacing: 4,
                children: [
                  TextButton(
                    onPressed: () => openLegalUrl(context, Legal.termsUrl),
                    child: Text(tr('Terms of Use')),
                  ),
                  TextButton(
                    onPressed: () => openLegalUrl(context, Legal.privacyUrl),
                    child: Text(tr('Privacy Policy')),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: FilledButton(
                onPressed: _continue,
                child: Text(tr('Create account')),
              ),
            ),
            const SizedBox(height: 8),
            _SwitchLink(
              question: tr('Already have an account?'),
              action: tr('Log in'),
              onTap: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const SignInScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Log back in with the phone number and password.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _phone = TextEditingController(
    text: AppScope.read(context).account?.phone ?? '',
  );
  final _password = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  void _login() {
    if (!_formKey.currentState!.validate()) return;
    final error = AppScope.read(
      context,
    ).login(phone: _phone.text.trim(), password: _password.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    _goHome(context);
  }

  Future<void> _forgot() async {
    final state = AppScope.read(context);
    final phone = _phone.text.trim();
    if (!state.hasAccount(phone)) {
      setState(
        () => _error = tr(
          'Enter the mobile number you signed up with, then tap Forgot password.',
        ),
      );
      return;
    }
    final done = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ResetSheet(phone: phone),
    );
    if (done == true && mounted) {
      setState(() => _error = null);
      showSnack(context, tr('Password changed. Log in with the new one.'));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            _AuthHeader(
              title: tr('Welcome back'),
              subtitle: tr('Log in with your mobile number and password.'),
            ),
            ZCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    maxLength: 10,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: tr('Phone number'),
                      prefixIcon: Icon(
                        Icons.phone_outlined,
                        color: tintOr(Icons.phone_outlined, ZColors.muted),
                      ),
                      prefixText: '+91  ',
                      counterText: '',
                    ),
                    validator: _requiredPhone,
                  ),
                  const SizedBox(height: 14),
                  _PasswordField(
                    controller: _password,
                    label: tr('Password'),
                    action: TextInputAction.done,
                    onSubmitted: _login,
                    validator: (v) =>
                        (v ?? '').isEmpty ? tr('Enter your password') : null,
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _forgot,
                      style: TextButton.styleFrom(
                        foregroundColor: ZColors.blue,
                        visualDensity: VisualDensity.compact,
                      ),
                      child: Text(tr('Forgot password?')),
                    ),
                  ),
                  if (_error != null)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE53935).withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            size: 20,
                            color: Color(0xFFE53935),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _error!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFFC62828),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
              child: FilledButton(onPressed: _login, child: Text(tr('Log in'))),
            ),
            const SizedBox(height: 8),
            _SwitchLink(
              question: tr('New to ZYN?'),
              action: tr('Create account'),
              onTap: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const ProfileSetupScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Forgot password: with no server to send an OTP, the account's name
/// confirms it is the owner on this phone.
class _ResetSheet extends StatefulWidget {
  const _ResetSheet({required this.phone});

  final String phone;

  @override
  State<_ResetSheet> createState() => _ResetSheetState();
}

class _ResetSheetState extends State<_ResetSheet> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr('Reset password'),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              tr('Enter the name on your account to set a new password.'),
              style: TextStyle(color: ZColors.muted),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: tr('Name on account')),
              validator: (v) =>
                  (v ?? '').trim().toLowerCase() !=
                      state.account!.name.trim().toLowerCase()
                  ? tr("Name doesn't match this account")
                  : null,
            ),
            const SizedBox(height: 14),
            _PasswordField(
              controller: _password,
              label: tr('New password'),
              action: TextInputAction.done,
              validator: _validatePassword,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                if (!_formKey.currentState!.validate()) return;
                state.resetPassword(widget.phone, _password.text);
                Navigator.pop(context, true);
              },
              child: Text(tr('Save new password')),
            ),
          ],
        ),
      ),
    );
  }
}

/// Empty is allowed; otherwise must be a valid Indian mobile number.
String? validatePhone(String? v) {
  v = (v ?? '').trim();
  if (v.isEmpty) return null;
  if (v.length != 10 || !RegExp(r'^[6-9]').hasMatch(v)) {
    return tr('Enter a valid 10-digit mobile number');
  }
  return null;
}
