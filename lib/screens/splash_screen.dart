import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/common.dart';
import '../state/app_state.dart';
import 'login_screen.dart';
import 'main_shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl =
      AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 3400),
        )
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed && mounted) {
            final loggedIn = AppScope.read(context).loggedIn;
            Navigator.pushReplacement(
              context,
              PageRouteBuilder(
                transitionDuration: const Duration(milliseconds: 400),
                pageBuilder: (_, _, _) =>
                    loggedIn ? const MainShell() : const LoginScreen(),
                transitionsBuilder: (_, anim, _, child) =>
                    FadeTransition(opacity: anim, child: child),
              ),
            );
          }
        })
        ..forward();

  // Timeline: Z, Y, N fly in one after another, the logo pops once they
  // have landed, then the tagline fades in and the gold line finishes.
  late final Animation<double> _pop = CurvedAnimation(
    parent: _ctrl,
    curve: const Interval(0.5, 0.62),
  );
  late final Animation<double> _india = CurvedAnimation(
    parent: _ctrl,
    curve: const Interval(0.55, 0.75, curve: Curves.easeOut),
  );

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final tile = (width * 0.19).clamp(56.0, 96.0);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFE3E3E0), Color(0xFFD9D9D5), Color(0xFFD3D2D6)],
            ),
          ),
          child: SafeArea(
            child: Stack(
              children: [
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          AnimatedBuilder(
                            animation: _pop,
                            // Quick swell and settle: 1 → 1.08 → 1.
                            builder: (_, child) => Transform.scale(
                              scale: 1 + 0.08 * sin(pi * _pop.value),
                              child: child,
                            ),
                            child: _FlyingLogo(progress: _ctrl, size: tile),
                          ),
                          SizedBox(height: tile * 0.14),
                          // "india" fades in once the letters land.
                          AnimatedBuilder(
                            animation: _india,
                            builder: (_, child) =>
                                Opacity(opacity: _india.value, child: child),
                            child: IndiaMark(fontSize: tile * 0.34),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _ProgressLine(progress: _ctrl, width: width * 0.36),
                        const SizedBox(height: 90),
                        const ZynoraMark(taglineColor: Color(0xFF3F4650)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The ZYN logo assembling itself: Z flies in from the left, Y drops from
/// the top, N comes in from the right, each spinning into its tilt.
class _FlyingLogo extends StatelessWidget {
  const _FlyingLogo({required this.progress, required this.size});

  final Animation<double> progress;
  final double size;

  // Start and end of each tile's flight on the 0–1 timeline.
  static const _windows = [(0.0, 0.22), (0.14, 0.36), (0.28, 0.5)];

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    // Where each tile starts, relative to where it lands.
    final starts = [
      Offset(-screen.width, -size),
      Offset(0, -screen.height / 2),
      Offset(screen.width, size),
    ];
    // Extra spin (radians) each tile sheds while flying in.
    const spins = [-2 * pi, 0.0, 2 * pi];
    final still = MediaQuery.disableAnimationsOf(context);

    return AnimatedBuilder(
      animation: progress,
      builder: (_, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, t) in ZynLogo.tiles.indexed)
            Builder(
              builder: (_) {
                final (from, to) = _windows[i];
                final raw = still
                    ? 1.0
                    : ((progress.value - from) / (to - from)).clamp(0.0, 1.0);
                // Y bounces as it drops; Z and N overshoot slightly.
                final v = (i == 1 ? Curves.bounceOut : Curves.easeOutBack)
                    .transform(raw);
                final travel = 1 - v;
                return Opacity(
                  opacity: raw == 0 ? 0 : 1,
                  child: Transform.translate(
                    offset: starts[i] * travel + Offset(0, t.$5 * size),
                    child: Transform.rotate(
                      angle: t.$4 + spins[i] * travel,
                      child: LetterTile(
                        letter: t.$1,
                        color: t.$2,
                        shade: t.$3,
                        size: size,
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

/// Thin gold loading line that fills over the splash duration.
class _ProgressLine extends StatelessWidget {
  const _ProgressLine({required this.progress, required this.width});

  final Animation<double> progress;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: 3,
      decoration: BoxDecoration(
        color: const Color(0xFFC9C9C9),
        borderRadius: BorderRadius.circular(2),
      ),
      alignment: Alignment.centerLeft,
      child: AnimatedBuilder(
        animation: progress,
        builder: (_, _) => FractionallySizedBox(
          widthFactor: Curves.easeInOut.transform(progress.value),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              gradient: const LinearGradient(
                colors: [Color(0xFFE6CF8B), Color(0xFFB8862B)],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
