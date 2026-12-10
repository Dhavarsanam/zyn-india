import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/tr.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import 'payment_models.dart';

/// Opens the animated receipt for a paid [record].
///
/// With [animate] the paper prints out of a printer and a PAID stamp lands
/// on it (used right after a payment). Without it the finished receipt shows
/// at once (used from the payment history).
Future<void> openReceiptScreen(
  BuildContext context,
  PaymentRecord record, {
  bool animate = true,
}) {
  return Navigator.of(context).push(
    PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 600),
      reverseTransitionDuration: const Duration(milliseconds: 350),
      pageBuilder: (_, _, _) => ReceiptScreen(record: record, animate: animate),
      transitionsBuilder: (_, a, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: a, curve: Curves.easeInOut),
        child: child,
      ),
    ),
  );
}

const _paper = Color(0xFFF4F1EA);
const _ink = Color(0xFF1A1A1A);
const _feedSteps = 18;

class ReceiptScreen extends StatefulWidget {
  const ReceiptScreen({super.key, required this.record, this.animate = true});

  final PaymentRecord record;
  final bool animate;

  @override
  State<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends State<ReceiptScreen>
    with TickerProviderStateMixin {
  late final _print = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );
  late final _stamp = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final _ui = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );
  late final Animation<double> _feed = CurvedAnimation(
    parent: _print,
    curve: const _FeedCurve(),
  );

  final _receiptKey = GlobalKey();
  bool _started = false;
  bool _sharing = false;
  int _lastStep = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (!widget.animate || reduceMotion) {
      _print.value = 1;
      _stamp.value = 1;
      _ui.value = 1;
    } else {
      _feed.addListener(_tick);
      _run();
    }
  }

  // A light click each time the paper moves one step, like a printer motor.
  void _tick() {
    final step = (_feed.value * _feedSteps).floor();
    if (step != _lastStep) {
      _lastStep = step;
      HapticFeedback.selectionClick();
    }
  }

  Future<void> _run() async {
    await Future.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    await _print.forward();
    await Future.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;
    await _stamp.forward();
    if (!mounted) return;
    HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 200));
    if (!mounted) return;
    _ui.forward();
  }

  Future<void> _share() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    final r = widget.record;
    final text = [
      tr('Payment receipt'),
      '${tr('Plan')}: ${tr(r.planTitle)}',
      '${tr('Total')}: ${rupeeText(r.paise)}',
      '${tr('Receipt no.')}: ${r.receipt}',
      if (r.paymentId != null) '${tr('Payment ID')}: ${r.paymentId}',
    ].join('\n');
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    try {
      final boundary =
          _receiptKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              bytes!.buffer.asUint8List(),
              mimeType: 'image/png',
              name: '${r.receipt}.png',
            ),
          ],
          text: text,
          sharePositionOrigin: origin,
        ),
      );
    } catch (_) {
      // Some browsers cannot share files: share the text instead.
      await SharePlus.instance.share(
        ShareParams(text: text, sharePositionOrigin: origin),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  void dispose() {
    _print.dispose();
    _stamp.dispose();
    _ui.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = AppScope.of(context).user?.name ?? '';
    return Scaffold(
      backgroundColor: const Color(0xFF061416),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          tr('Payment receipt'),
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.7),
            radius: 1.2,
            colors: [ZColors.brand, Color(0xFF061416)],
          ),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 24, 22, 16),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 380),
                      child: Stack(
                        children: [
                          // The paper sits under the printer, so it looks
                          // like it comes out of the slot.
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 46, 16, 0),
                            child: _feedingReceipt(name),
                          ),
                          _printer(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              _bottom(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _printer() {
    return AnimatedBuilder(
      animation: _print,
      builder: (_, child) {
        // Small motor shake, only while printing.
        final dx = _print.isAnimating
            ? math.sin(_print.value * 140) * 0.7
            : 0.0;
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF7F7F7), Color(0xFFD3D7D7)],
          ),
          boxShadow: const [
            BoxShadow(
              color: Colors.black54,
              blurRadius: 24,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: Stack(
          children: [
            const Positioned(
              left: 16,
              top: 11,
              child: Text(
                'ZYN',
                style: TextStyle(
                  fontSize: 8,
                  letterSpacing: 2,
                  fontWeight: FontWeight.w700,
                  color: Colors.black26,
                ),
              ),
            ),
            Positioned(
              right: 16,
              top: 12,
              child: AnimatedBuilder(
                animation: _print,
                builder: (_, _) {
                  final on =
                      !_print.isAnimating || (_print.value * 20).floor().isEven;
                  return Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: on ? ZColors.teal : const Color(0xFF0E6E69),
                      boxShadow: on
                          ? [
                              BoxShadow(
                                color: ZColors.teal.withValues(alpha: 0.6),
                                blurRadius: 6,
                              ),
                            ]
                          : null,
                    ),
                  );
                },
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 9,
              child: Container(
                height: 6,
                decoration: BoxDecoration(
                  color: const Color(0xFF151515),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _feedingReceipt(String name) {
    return ClipRect(
      child: AnimatedBuilder(
        animation: Listenable.merge([_feed, _stamp]),
        builder: (_, child) {
          // The paper jolts a little when the stamp lands.
          final hit = const Interval(0.8, 1).transform(_stamp.value);
          return Transform.translate(
            offset: Offset(0, math.sin(hit * math.pi) * 3),
            // Bottom-aligned with a growing heightFactor: the end of the
            // receipt comes out first, like paper leaving a printer.
            child: Align(
              alignment: Alignment.bottomCenter,
              heightFactor: _feed.value,
              child: child,
            ),
          );
        },
        child: Stack(
          children: [
            RepaintBoundary(
              key: _receiptKey,
              child: ClipPath(
                clipper: _ZigZagBottomClipper(),
                child: _ReceiptBody(
                  record: widget.record,
                  name: name,
                  stamp: _stamp,
                ),
              ),
            ),
            // Shadow the slot casts on the paper.
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 14,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.28),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bottom() {
    final shown = CurvedAnimation(parent: _ui, curve: Curves.easeOutCubic);
    return SizedBox(
      height: 84,
      child: Stack(
        alignment: Alignment.center,
        children: [
          FadeTransition(
            opacity: ReverseAnimation(shown),
            child: Text(
              tr('Printing your receipt…'),
              style: const TextStyle(color: Colors.white38, fontSize: 12),
            ),
          ),
          FadeTransition(
            opacity: shown,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, .5),
                end: Offset.zero,
              ).animate(shown),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _sharing ? null : _share,
                        icon: const Icon(Icons.ios_share_rounded, size: 18),
                        label: Text(tr('Share')),
                        style: OutlinedButton.styleFrom(
                          // The app theme fills outlined buttons white.
                          backgroundColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white54),
                          minimumSize: const Size.fromHeight(48),
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.maybePop(context),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: ZColors.brand,
                          minimumSize: const Size.fromHeight(48),
                          shape: const StadiumBorder(),
                        ),
                        child: Text(tr('Done')),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptBody extends StatelessWidget {
  const _ReceiptBody({
    required this.record,
    required this.name,
    required this.stamp,
  });

  final PaymentRecord record;
  final String name;
  final Animation<double> stamp;

  static const _mono = TextStyle(
    fontFamily: 'monospace',
    fontFamilyFallback: ['Courier', 'Courier New'],
    fontSize: 10,
    color: _ink,
    height: 1.5,
  );

  Widget _kv(String k, String v, {TextStyle? style}) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(k, style: style ?? _mono.copyWith(color: Colors.black54)),
      const SizedBox(width: 12),
      Expanded(
        child: Text(v, textAlign: TextAlign.right, style: style ?? _mono),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final r = record;
    final amount = rupeeText(r.paise);
    return Container(
      width: double.infinity,
      color: _paper,
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 30),
      child: Column(
        children: [
          if (r.test)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFFB8C00).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                tr('TEST'),
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                  color: Color(0xFFE65100),
                ),
              ),
            ),
          // The same ZYN tiles and tricolour "india" as the splash.
          const ZynLogo(size: 30, light: true),
          const SizedBox(height: 6),
          Text(
            tr('Payment receipt').toUpperCase(),
            style: _mono.copyWith(
              fontSize: 8,
              letterSpacing: 2,
              color: Colors.black45,
            ),
          ),
          const _Dashed(),
          _kv(tr('Receipt no.'), r.receipt),
          _kv(tr('Date'), '${formatDate(r.at)} · ${formatTime(r.at)}'),
          if (name.isNotEmpty) _kv(tr('Name'), name),
          const _Dashed(),
          _kv(tr(r.planTitle), amount, style: _mono),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              tr('Incl. GST'),
              style: _mono.copyWith(fontSize: 8, color: Colors.black45),
            ),
          ),
          if (r.validUntil != null) ...[
            const SizedBox(height: 4),
            _kv(tr('Valid till'), formatDate(r.validUntil!)),
          ],
          const SizedBox(height: 8),
          const Divider(height: 1, thickness: 1, color: _ink),
          const SizedBox(height: 10),
          Stack(
            clipBehavior: Clip.none,
            children: [
              Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        tr('Total').toUpperCase(),
                        style: _mono.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        amount,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: _ink,
                        ),
                      ),
                    ],
                  ),
                  _kv(
                    'RAZORPAY',
                    tr('Paid').toUpperCase(),
                    style: _mono.copyWith(
                      fontSize: 8,
                      color: Colors.black45,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                top: -22,
                child: Center(
                  child: _PaidStamp(animation: stamp, at: r.at),
                ),
              ),
            ],
          ),
          const _Dashed(),
          SizedBox(
            height: 36,
            width: double.infinity,
            child: CustomPaint(painter: _BarcodePainter(r.receipt)),
          ),
          const SizedBox(height: 4),
          Text(r.receipt, style: _mono.copyWith(fontSize: 8, letterSpacing: 2)),
          if (r.paymentId != null)
            Text(
              '${tr('Payment ID')}: ${r.paymentId}',
              style: _mono.copyWith(fontSize: 7.5, color: Colors.black45),
            ),
          const SizedBox(height: 10),
          Text(
            tr('Thank you for choosing ZYN.'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'serif',
              fontFamilyFallback: ['Georgia', 'Times New Roman'],
              fontStyle: FontStyle.italic,
              fontSize: 13,
              color: _ink,
            ),
          ),
          const SizedBox(height: 8),
          CompanyText(
            'Paid to {company}',
            textAlign: TextAlign.center,
            style: _mono.copyWith(fontSize: 8.5, color: Colors.black54),
          ),
        ],
      ),
    );
  }
}

/// Slams in: large and clear, then normal size. The fast ease-in reads as a
/// thud.
class _PaidStamp extends StatelessWidget {
  const _PaidStamp({required this.animation, required this.at});

  final Animation<double> animation;
  final DateTime at;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (_, child) {
        final t = Curves.easeInCubic.transform(animation.value);
        final opacity = const Interval(0, .35).transform(animation.value);
        return Opacity(
          opacity: opacity * .85,
          child: Transform.rotate(
            angle: -0.25 + (1 - t) * 0.2,
            child: Transform.scale(scale: 2.4 - 1.4 * t, child: child),
          ),
        );
      },
      child: Container(
        width: 66,
        height: 66,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: ZColors.success, width: 2),
        ),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: ZColors.success, width: 1),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FittedBox(
                child: Text(
                  tr('Paid').toUpperCase(),
                  style: const TextStyle(
                    color: ZColors.success,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
              ),
              Text(
                formatDate(at).toUpperCase(),
                style: const TextStyle(
                  color: ZColors.success,
                  fontSize: 5.5,
                  letterSpacing: .5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Paper feed: an overall ease-out cut into small move-and-pause steps.
class _FeedCurve extends Curve {
  const _FeedCurve();

  @override
  double transformInternal(double t) {
    final eased = Curves.easeOutCubic.transform(t) * _feedSteps;
    final whole = eased.floorToDouble();
    return (whole + Curves.easeInOut.transform(eased - whole)) / _feedSteps;
  }
}

class _ZigZagBottomClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size s) {
    const tooth = 8.0;
    const depth = 5.0;
    final p = Path()
      ..lineTo(s.width, 0)
      ..lineTo(s.width, s.height - depth);
    var x = s.width;
    var down = true;
    while (x > 0) {
      x = math.max(0, x - tooth / 2);
      p.lineTo(x, down ? s.height : s.height - depth);
      down = !down;
    }
    return p..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _Dashed extends StatelessWidget {
  const _Dashed();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 10),
    child: SizedBox(
      height: 1,
      width: double.infinity,
      child: CustomPaint(painter: _DashPainter()),
    ),
  );
}

class _DashPainter extends CustomPainter {
  const _DashPainter();

  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = Colors.black38
      ..strokeWidth = 1;
    for (double x = 0; x < s.width; x += 6) {
      c.drawLine(Offset(x, 0), Offset(math.min(x + 3, s.width), 0), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Decorative barcode, seeded from the receipt number so it never changes.
class _BarcodePainter extends CustomPainter {
  const _BarcodePainter(this.code);

  final String code;

  @override
  void paint(Canvas c, Size s) {
    final r = math.Random(code.hashCode);
    final p = Paint()..color = _ink;
    var x = 0.0;
    while (true) {
      final w = (r.nextInt(3) + 1) * 1.3;
      if (x + w > s.width) break;
      c.drawRect(Rect.fromLTWH(x, 0, w, s.height), p);
      x += w + (r.nextInt(3) + 1) * 1.3;
    }
  }

  @override
  bool shouldRepaint(covariant _BarcodePainter old) => old.code != code;
}
