import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:groot/Onboarding/OnBoardingController.dart';
import 'package:groot/utility/ColorCode.dart';

const String _font = 'GTWalsheimPro';
const Color _green = Color(0xFF00C896);
const Color _panel = Color(0xFF090D26);
const Color _field = Color(0xFF141831);

const double _canvasW = 320;
const double _canvasH = 640;

const int _totalSteps = 9;

const BorderRadius _cardRadius = BorderRadius.only(
  topLeft: Radius.circular(32),
  topRight: Radius.circular(32),
  bottomLeft: Radius.circular(80),
  bottomRight: Radius.circular(80),
);

double _k(BuildContext c) {
  final Size size = MediaQuery.sizeOf(c);
  final double w = size.shortestSide / 390;
  final double h = size.height / 800;
  return math.min(w, h).clamp(0.75, 1.25);
}

TextStyle _t(
    double size, {
      Color color = Colors.white,
      FontWeight weight = FontWeight.w500,
      double? height,
    }) =>
    TextStyle(
      fontFamily: _font,
      fontSize: size,
      color: color,
      fontWeight: weight,
      height: height,
    );

String _rupee(double v) => '₹ ${v.toStringAsFixed(2)}';

String _inr(int v) {
  final String s = v.toString();
  if (s.length <= 3) return s;
  final String last3 = s.substring(s.length - 3);
  final String rest = s.substring(0, s.length - 3);
  final String grouped = rest.replaceAllMapped(
    RegExp(r'\B(?=(\d{2})+(?!\d))'),
        (m) => ',',
  );
  return '$grouped,$last3';
}

class OnnBoardingMobileView extends GetView<OnBoardingController> {
  const OnnBoardingMobileView({super.key});

  void _advanceFrom(OnBoardingController ctrl, int expectedStep) {
    if (ctrl.currentIndex == expectedStep) {
      ctrl.nextPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<OnBoardingController>()) {
      Get.put(OnBoardingController());
    }

    return GetBuilder<OnBoardingController>(
      init: Get.find<OnBoardingController>(),
      builder: (ctrl) {
        final MediaQueryData media = MediaQuery.of(context);
        final double k = _k(context);
        final bool isTablet = media.size.shortestSide >= 600;

        final int step = ctrl.currentIndex;
        final bool isLast = step == _totalSteps - 1;
        final Color activeColor =
        step == 1 ? ColorCode.redColor : ColorCode.topBlue;

        return MediaQuery(
          data: media.copyWith(
            textScaler: media.textScaler
                .clamp(minScaleFactor: 0.9, maxScaleFactor: 1.12),
          ),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              width: double.infinity,
              height: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    activeColor.withAlpha(30),
                    ColorCode.backgroundColor,
                    ColorCode.blackColor,
                  ],
                ),
              ),
              child: SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                        maxWidth: isTablet ? 520 : double.infinity),
                    child: Column(
                      children: [
                        _TopBar(
                          step: step,
                          isLast: isLast,
                          k: k,
                          onSkip: ctrl.skipOnboarding,
                        ),
                        Expanded(
                          child: PageView(
                            controller: ctrl.pageController,
                            physics: const BouncingScrollPhysics(),
                            onPageChanged: ctrl.onPageChanged,
                            children: [
                              const _WelcomePage(),
                              const _DemoPage(
                                title: 'Custom & Default Categories',
                                description:
                                'Tap your profile photo to open the drawer, then use Manage Categories to create, edit or hide categories.',
                                demo: _DrawerDemo(),
                              ),
                              _DemoPage(
                                title: 'Record Income & Expenses',
                                description:
                                'Tap + on your card, choose Income or Expense, pick a category and tap Save. Try it below!',
                                demo: _AddDemo(
                                  onComplete: () => _advanceFrom(ctrl, 2),
                                ),
                              ),
                              _DemoPage(
                                title: 'Track Your Cash Flow',
                                description:
                                'Tap the graph button to see every transaction you add, with income and expense totals.',
                                demo: _TxnDemo(
                                  onComplete: () => _advanceFrom(ctrl, 3),
                                ),
                              ),
                              _DemoPage(
                                title: 'Manage Your Categories',
                                description:
                                'Reorder categories with the arrows, hide the ones you don\'t need with the eye, or add a new one below.',
                                demo: _CategoriesDemo(
                                  onComplete: () => _advanceFrom(ctrl, 4),
                                ),
                              ),
                              _DemoPage(
                                title: 'Create Multiple Cards',
                                description:
                                'Tap + to create a new card. Set optional credit and debit limits, or hide a card you don\'t use.',
                                demo: _CardsDemo(
                                  onComplete: () => _advanceFrom(ctrl, 5),
                                ),
                              ),
                              _DemoPage(
                                title: 'Set Savings Goals',
                                description:
                                'Pick a target amount, deduction day and completion time, then tap Create Goal to see your plan.',
                                demo: _GoalDemo(
                                  onComplete: () => _advanceFrom(ctrl, 6),
                                ),
                              ),
                              _DemoPage(
                                title: 'Set Deduction Rules',
                                description:
                                'Choose Auto-Split Equally or Custom % Split across your cards and save your plan.',
                                demo: _DeductionDemo(
                                  onComplete: () => _advanceFrom(ctrl, 7),
                                ),
                              ),
                              const _DemoPage(
                                title: 'Understand Your Spending',
                                description:
                                'Switch between Income and Expense to see a chart and a category breakdown of where your money goes.',
                                demo: _AnalyticsDemo(),
                              ),
                            ],
                          ),
                        ),
                        _BottomBar(
                          step: step,
                          isLast: isLast,
                          k: k,
                          activeColor: activeColor,
                          onNext: ctrl.nextPage,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TopBar extends StatelessWidget {
  final int step;
  final bool isLast;
  final double k;
  final VoidCallback onSkip;

  const _TopBar({
    required this.step,
    required this.isLast,
    required this.k,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(22 * k, 6 * k, 12 * k, 2 * k),
      child: SizedBox(
        height: 40 * k,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding:
              EdgeInsets.symmetric(horizontal: 12 * k, vertical: 6 * k),
              decoration: BoxDecoration(
                color: Colors.white10,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${step + 1} / $_totalSteps',
                style: _t(12.5 * k,
                    color: Colors.white70, weight: FontWeight.w600),
              ),
            ),
            AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: isLast ? 0 : 1,
              child: IgnorePointer(
                ignoring: isLast,
                child: TextButton(
                  onPressed: onSkip,
                  child: Text(
                    'Skip',
                    style: _t(14 * k,
                        color: Colors.white70, weight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomBar extends StatefulWidget {
  final int step;
  final bool isLast;
  final double k;
  final Color activeColor;
  final VoidCallback onNext;

  const _BottomBar({
    required this.step,
    required this.isLast,
    required this.k,
    required this.activeColor,
    required this.onNext,
  });

  @override
  State<_BottomBar> createState() => _BottomBarState();
}

class _BottomBarState extends State<_BottomBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctaAnim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void initState() {
    super.initState();
    if (widget.isLast) _ctaAnim.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _BottomBar old) {
    super.didUpdateWidget(old);
    if (widget.isLast && !old.isLast) {
      _ctaAnim.repeat(reverse: true);
    } else if (!widget.isLast && old.isLast) {
      _ctaAnim.stop();
      _ctaAnim.reset();
    }
  }

  @override
  void dispose() {
    _ctaAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double k = widget.k;
    final bool isLast = widget.isLast;
    final Color activeColor = widget.activeColor;

    return Padding(
      padding: EdgeInsets.fromLTRB(24 * k, 8 * k, 24 * k, 16 * k),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_totalSteps, (i) {
              final bool on = widget.step == i;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                margin: EdgeInsets.symmetric(horizontal: 3.5 * k),
                height: 7 * k,
                width: on ? 22 * k : 7 * k,
                decoration: BoxDecoration(
                  color: on ? activeColor : Colors.white24,
                  borderRadius: BorderRadius.circular(10),
                ),
              );
            }),
          ),
          SizedBox(height: 14 * k),
          AnimatedBuilder(
            animation: _ctaAnim,
            builder: (_, __) {
              final double v = Curves.easeInOut.transform(_ctaAnim.value);
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                width: double.infinity,
                height: 50 * k,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: isLast
                      ? [
                    BoxShadow(
                      color: _green.withOpacity(0.28 + 0.25 * v),
                      blurRadius: 16 + 8 * v,
                      offset: const Offset(0, 4),
                    ),
                  ]
                      : null,
                ),
                child: ElevatedButton(
                  onPressed: widget.onNext,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isLast ? _green : activeColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.92, end: 1.0)
                            .animate(anim),
                        child: child,
                      ),
                    ),
                    child: Row(
                      key: ValueKey<bool>(isLast),
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          isLast ? 'Get Started' : 'Next',
                          style: _t(16 * k, weight: FontWeight.w700),
                        ),
                        SizedBox(width: 6 * k),
                        Icon(
                          isLast
                              ? Icons.check_rounded
                              : Icons.arrow_forward_rounded,
                          size: 19 * k,
                        ),
                      ],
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

class _WelcomePage extends StatefulWidget {
  const _WelcomePage();

  @override
  State<_WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<_WelcomePage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
  )..forward();

  @override
  void dispose() {
    _enter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double k = _k(context);
    final Size size = MediaQuery.sizeOf(context);
    final double logo =
        math.min(size.shortestSide * 0.38, 184.0) * (k < 0.9 ? 0.9 : 1.0);
    final int cachePx = (logo * MediaQuery.devicePixelRatioOf(context)).round();
    final Animation<double> fade = CurvedAnimation(
      parent: _enter,
      curve: Curves.easeOutCubic,
    );

    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: c.maxHeight),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 28 * k, vertical: 10 * k),
            child: FadeTransition(
              opacity: fade,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.05),
                  end: Offset.zero,
                ).animate(fade),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: EdgeInsets.all(14 * k),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.black,
                      ),
                      child: Image.asset(
                        'Assets/logo.webp',
                        width: logo,
                        height: logo,
                        cacheWidth: cachePx > 0 ? cachePx : null,
                        gaplessPlayback: true,
                        fit: BoxFit.contain,
                      ),
                    ),
                    SizedBox(height: 28 * k),
                    Text(
                      'Welcome to Groot',
                      textAlign: TextAlign.center,
                      style: _t(27 * k, weight: FontWeight.w800),
                    ),
                    SizedBox(height: 12 * k),
                    Text(
                      'Your personal money tracker to manage daily income, expenses, and categories effortlessly.',
                      textAlign: TextAlign.center,
                      style: _t(15 * k, color: Colors.white70, height: 1.5),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DemoPage extends StatefulWidget {
  final String title;
  final String description;
  final Widget demo;

  const _DemoPage({
    required this.title,
    required this.description,
    required this.demo,
  });

  @override
  State<_DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<_DemoPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  )..forward();

  @override
  void dispose() {
    _enter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double k = _k(context);
    final Animation<double> fade = CurvedAnimation(
      parent: _enter,
      curve: Curves.easeOutCubic,
    );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 22 * k),
      child: FadeTransition(
        opacity: fade,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final Widget header = Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(height: 2 * k),
                Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _t(20.5 * k, weight: FontWeight.w800, height: 1.2),
                ),
                SizedBox(height: 6 * k),
                Text(
                  widget.description,
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: _t(12.5 * k, color: Colors.white70, height: 1.4),
                ),
                SizedBox(height: 10 * k),
              ],
            );

            if (constraints.maxHeight < 290) {
              return SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: Column(
                  children: [
                    header,
                    SizedBox(height: 360, child: widget.demo),
                    SizedBox(height: 4 * k),
                  ],
                ),
              );
            }

            return Column(
              children: [
                header,
                Expanded(child: widget.demo),
                SizedBox(height: 4 * k),
              ],
            );
          },
        ),
      ),
    );
  }
}

class BalanceCardClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final Path path = Path();

    const double cornerRadius = 40;
    const double sideInset = 10;
    const double verticalRadius = 42;

    path.moveTo(cornerRadius, 0);
    path.lineTo(size.width - cornerRadius, 0);
    path.quadraticBezierTo(size.width, 0, size.width, verticalRadius);
    path.lineTo(size.width - sideInset, size.height - verticalRadius);
    path.quadraticBezierTo(
      size.width - sideInset,
      size.height,
      size.width - 40,
      size.height,
    );
    path.lineTo(40, size.height);
    path.quadraticBezierTo(10, size.height, 10, size.height - verticalRadius);
    path.lineTo(0, verticalRadius);
    path.quadraticBezierTo(0, 0, cornerRadius, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant BalanceCardClipper oldClipper) => false;
}

class _PhoneFrame extends StatelessWidget {
  final Widget child;
  const _PhoneFrame({required this.child});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: FittedBox(
        fit: BoxFit.contain,
        child: Container(
          width: 336,
          height: 672,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(36),
            border: Border.all(color: Colors.white24, width: 2),
            boxShadow: [
              BoxShadow(
                color: ColorCode.topBlue.withOpacity(0.25),
                blurRadius: 40,
                spreadRadius: 2,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Container(
              color: Colors.black,
              child: MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.noScaling),
                child: Column(
                  children: [
                    Container(
                      height: 16,
                      alignment: Alignment.center,
                      child: Container(
                        width: 64,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                    Expanded(
                      child: SizedBox(
                        width: _canvasW,
                        child: ClipRect(child: child),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Pulse extends StatefulWidget {
  final Widget child;
  final bool active;
  final bool circle;

  const _Pulse({
    required this.child,
    required this.active,
    this.circle = true,
  });

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  AnimationController? _c;

  @override
  void initState() {
    super.initState();
    if (widget.active) {
      _c = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1400),
      )..repeat();
    }
  }

  @override
  void didUpdateWidget(covariant _Pulse old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) {
      _c ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1400),
      );
      _c!.repeat();
    } else if (!widget.active && old.active) {
      _c?.stop();
      _c?.reset();
    }
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AnimationController? controller = _c;
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        if (widget.active && controller != null)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: controller,
                builder: (_, __) {
                  final double v = controller.value;
                  return Transform.scale(
                    scale: 1 + 0.52 * v,
                    child: Container(
                      decoration: BoxDecoration(
                        shape:
                        widget.circle ? BoxShape.circle : BoxShape.rectangle,
                        borderRadius:
                        widget.circle ? null : BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withOpacity((1 - v) * 0.9),
                          width: 2,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        widget.child,
      ],
    );
  }
}
class _MockLogo extends StatelessWidget {
  final double size;
  const _MockLogo(this.size);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(
        child: Container(
          color: ColorCode.white,
          child: Image.asset(
            'Assets/DrawerLogo.webp',
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Container(
              color: Colors.white,
              alignment: Alignment.center,
              child: Text(
                '',
                style: _t(size * 0.55,
                    color: ColorCode.topBlue, weight: FontWeight.w900),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Types [text] letter by letter (with a cursor) while [run] is true.
/// Shows [hint] while [run] is false.
class _TypeText extends StatefulWidget {
  final String text;
  final String hint;
  final bool run;
  final TextStyle style;
  final Duration speed;

  const _TypeText({
    super.key,
    required this.text,
    required this.run,
    required this.style,
    this.hint = '',
    this.speed = const Duration(milliseconds: 120),
  });

  @override
  State<_TypeText> createState() => _TypeTextState();
}

class _TypeTextState extends State<_TypeText> {
  int _n = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.run) _start();
  }

  @override
  void didUpdateWidget(covariant _TypeText old) {
    super.didUpdateWidget(old);
    if (widget.run && (!old.run || old.text != widget.text)) {
      _start();
    } else if (!widget.run && old.run) {
      _timer?.cancel();
      _n = 0;
    }
  }

  void _start() {
    _timer?.cancel();
    _n = 0;
    _timer = Timer.periodic(widget.speed, (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_n >= widget.text.length) {
        t.cancel();
        setState(() {});
        return;
      }
      setState(() => _n++);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool typing = widget.run && _n < widget.text.length;
    final String shown = !widget.run
        ? widget.hint
        : widget.text.substring(0, math.min(_n, widget.text.length));
    return Text(
      typing ? '$shown|' : shown,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: widget.style,
    );
  }
}

class _CoachBox extends StatelessWidget {
  final String text;
  const _CoachBox(this.text);

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: Container(
          key: ValueKey<String>(text),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            text,
            style: _t(11.5, color: Colors.black87, weight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  final String message;
  const _ErrorBox(this.message);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: ColorCode.redColor.withOpacity(0.16),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ColorCode.redColor.withOpacity(0.75)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded,
              size: 16, color: ColorCode.redColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: _t(10.5,
                  color: Colors.white, weight: FontWeight.w600, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  final bool selected;
  final VoidCallback onTap;

  const _Chip(this.text, this.selected, this.onTap);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? ColorCode.topBlue : _field,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(text, style: _t(11.5)),
      ),
    );
  }
}

class _TxnTile extends StatelessWidget {
  final DemoTxn t;
  final String when;
  const _TxnTile(this.t, {required this.when});

  @override
  Widget build(BuildContext context) {
    final Color c = t.isIncome ? _green : ColorCode.redColor;
    final String timeLabel = when.isEmpty ? 'Just now' : when;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(t.isIncome ? Icons.south_west : Icons.north_east,
                  size: 14, color: c),
              const SizedBox(width: 4),
              Text(t.isIncome ? 'Income' : 'Expense',
                  style: _t(12, color: c, weight: FontWeight.w700)),
              const SizedBox(width: 6),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8EEFF),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  t.mode,
                  style: _t(9.5,
                      color: const Color(0xFF2F5BFF),
                      weight: FontWeight.w700),
                ),
              ),
              const Spacer(),
              Text(timeLabel, style: _t(10, color: const Color(0xFF6A71A8))),
            ],
          ),
          const SizedBox(height: 4),
          Text(t.category, style: _t(11, color: c, weight: FontWeight.w700)),
          Row(
            children: [
              Expanded(
                child: Text(
                  t.note,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(13, color: Colors.black, weight: FontWeight.w700),
                ),
              ),
              Text(
                '₹ ${t.amount.toStringAsFixed(1)}',
                style: _t(15, color: c, weight: FontWeight.w800),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  final VoidCallback? onPlus;
  final bool pulsePlus;

  const _BalanceCard({this.onPlus, this.pulsePlus = false});

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: BalanceCardClipper(),
      child: Container(
        width: 170,
        height: 176,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              ColorCode.topBlue,
              Color.lerp(ColorCode.topBlue, Colors.black, 0.35)!,
            ],
          ),
        ),
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Default',
                      style: _t(14,
                          color: Colors.white70, weight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  GetBuilder<OnBoardingController>(
                    id: OnBoardingController.demoId,
                    builder: (c) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(end: c.balance),
                          duration: const Duration(milliseconds: 420),
                          curve: Curves.easeOutCubic,
                          builder: (_, v, __) => Text(_rupee(v),
                              style: _t(24, weight: FontWeight.w800)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  GestureDetector(
                    onTap: onPlus,
                    child: _Pulse(
                      active: pulsePlus,
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(color: Colors.black26, blurRadius: 8),
                          ],
                        ),
                        child: Icon(Icons.add,
                            size: 28, color: ColorCode.topBlue),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final double value;
  final Color color;
  final IconData icon;

  const _StatTile(this.label, this.value, this.color, this.icon);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.07),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 14, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(10, color: Colors.white60)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: value),
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) => Text(_rupee(v),
                        style: _t(12.5, weight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MockHome extends StatelessWidget {
  final VoidCallback? onAvatar;
  final VoidCallback? onPlus;
  final VoidCallback? onFab;
  final bool pulseAvatar;
  final bool pulsePlus;
  final bool pulseFab;

  const _MockHome({
    this.onAvatar,
    this.onPlus,
    this.onFab,
    this.pulseAvatar = false,
    this.pulsePlus = false,
    this.pulseFab = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
            child: Column(
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: onAvatar,
                      child: _Pulse(
                        active: pulseAvatar,
                        child: const _MockLogo(42),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('John Doe',
                              style: _t(15, weight: FontWeight.w700)),
                          Text('Hi, good afternoon',
                              style: _t(11, color: Colors.white60)),
                        ],
                      ),
                    ),
                    Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        color: Colors.white10,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.notifications_rounded,
                          size: 19, color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _BalanceCard(onPlus: onPlus, pulsePlus: pulsePlus),
                const SizedBox(height: 16),
                GetBuilder<OnBoardingController>(
                  id: OnBoardingController.demoId,
                  builder: (c) => Row(
                    children: [
                      Expanded(
                        child: _StatTile("Today's Income", c.income, _green,
                            Icons.south_west_rounded),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatTile("Today's Expense", c.expense,
                            ColorCode.redColor, Icons.north_east_rounded),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: GetBuilder<OnBoardingController>(
                    id: OnBoardingController.demoId,
                    builder: (c) {
                      if (c.txns.isEmpty) {
                        return Center(
                          child: SingleChildScrollView(
                            physics: const NeverScrollableScrollPhysics(),
                            padding: const EdgeInsets.only(bottom: 50),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.receipt_long_outlined,
                                    size: 36, color: Colors.white38),
                                const SizedBox(height: 8),
                                Text('No transactions today for this card',
                                    textAlign: TextAlign.center,
                                    style: _t(11, color: Colors.white54)),
                              ],
                            ),
                          ),
                        );
                      }
                      final List<DemoTxn> list = c.txns.toList();
                      return ListView.separated(
                        padding: const EdgeInsets.only(top: 14, bottom: 80),
                        physics: const ClampingScrollPhysics(),
                        itemCount: list.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, i) => _TxnTile(list[i], when: ''),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            right: 14,
            bottom: 14,
            child: GestureDetector(
              onTap: onFab,
              child: _Pulse(
                active: pulseFab,
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: ColorCode.topBlue,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: ColorCode.topBlue.withOpacity(0.5),
                        blurRadius: 14,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.bar_chart_rounded,
                      size: 26, color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawerDemo extends StatefulWidget {
  const _DrawerDemo();

  @override
  State<_DrawerDemo> createState() => _DrawerDemoState();
}

class _DrawerDemoState extends State<_DrawerDemo>
    with AutomaticKeepAliveClientMixin {
  bool open = false;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final items = <(IconData, String)>[
      (Icons.home_filled, 'Home'),
      (Icons.credit_card, 'Manage Card'),
      (Icons.grid_view_rounded, 'Manage Categories'),
      (Icons.bar_chart_rounded, 'Create Goal'),
      (Icons.donut_large, 'Analytics'),
      (Icons.settings, 'Settings'),
    ];

    return _PhoneFrame(
      child: Stack(
        fit: StackFit.expand,
        children: [
          _MockHome(
            onAvatar: () => setState(() => open = true),
            pulseAvatar: !open,
          ),
          Positioned.fill(
            child: IgnorePointer(
              ignoring: !open,
              child: GestureDetector(
                onTap: () => setState(() => open = false),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 250),
                  opacity: open ? 1 : 0,
                  child: Container(color: Colors.black54),
                ),
              ),
            ),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            left: open ? 0 : -240,
            top: 0,
            bottom: 0,
            width: 230,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [ColorCode.topBlue, const Color(0xFF1565C8)],
                ),
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(70),
                  bottomRight: Radius.circular(70),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(14, 24, 30, 12),
              child: Column(
                children: [
                  const _MockLogo(64),
                  const SizedBox(height: 8),
                  Text('John Doe', style: _t(15, weight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.emoji_events,
                            size: 14, color: Color(0xFFD9A441)),
                        const SizedBox(width: 5),
                        Text('Life Time Earnings',
                            style: _t(11,
                                color: Colors.black, weight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      child: Column(
                        children: [
                          for (int i = 0; i < items.length; i++)
                            GestureDetector(
                              onTap: () => setState(() => open = false),
                              child: Container(
                                width: double.infinity,
                                height: 38,
                                margin:
                                const EdgeInsets.symmetric(vertical: 2),
                                padding:
                                const EdgeInsets.symmetric(horizontal: 10),
                                decoration: BoxDecoration(
                                  color: i == 0
                                      ? Colors.white24
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Row(
                                  children: [
                                    Icon(items[i].$1,
                                        size: 17, color: Colors.white),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        items[i].$2,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: _t(12.5,
                                            weight: FontWeight.w600),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (!open)
            const Positioned(
              left: 14,
              right: 36,
              top: 64,
              child: _CoachBox('Tap your profile photo to open the drawer'),
            ),
        ],
      ),
    );
  }
}

class _AddDemo extends StatefulWidget {
  final VoidCallback onComplete;
  const _AddDemo({required this.onComplete});

  @override
  State<_AddDemo> createState() => _AddDemoState();
}

class _AddDemoState extends State<_AddDemo>
    with AutomaticKeepAliveClientMixin {
  bool sheetOpen = false;
  bool saved = false;
  bool isIncome = true;
  bool isCash = false;
  int catIndex = 0;
  int amount = 1000;
  String? error;
  bool _advanced = false;
  Timer? _nextTimer;

  static const List<(IconData, String)> incomeCats = [
    (Icons.card_giftcard_rounded, 'Gift & Grants'),
    (Icons.trending_up_rounded, 'Investment'),
    (Icons.storefront_rounded, 'My Business'),
    (Icons.payments_rounded, 'Salary'),
  ];
  static const List<(IconData, String)> expenseCats = [
    (Icons.restaurant_rounded, 'Food'),
    (Icons.shopping_bag_rounded, 'Shopping'),
    (Icons.receipt_long_rounded, 'Bills'),
    (Icons.flight_takeoff_rounded, 'Travel'),
  ];
  static const List<int> amounts = [500, 1000, 2000];
  static const String _note = 'First entry';

  List<(IconData, String)> get cats => isIncome ? incomeCats : expenseCats;
  Color get accent => isIncome ? ColorCode.topBlue : ColorCode.redColor;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _nextTimer?.cancel();
    super.dispose();
  }

  void _save() {
    final OnBoardingController ctrl = Get.find<OnBoardingController>();
    if (!isIncome && amount > ctrl.balance) {
      setState(() => error =
      'Not enough balance. Available: ${_rupee(ctrl.balance)}. Add income first.');
      return;
    }
    ctrl.add(
      DemoTxn(
        isIncome: isIncome,
        amount: amount.toDouble(),
        category: cats[catIndex].$2,
        mode: isCash ? 'Cash' : 'Online',
        note: _note,
      ),
    );
    setState(() {
      sheetOpen = false;
      saved = true;
      error = null;
    });
    if (!_advanced) {
      _advanced = true;
      _nextTimer?.cancel();
      _nextTimer = Timer(const Duration(milliseconds: 1100), () {
        if (mounted) widget.onComplete();
      });
    }
  }

  Widget _toggleSeg(
      String label, bool active, Color color, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? color : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Text(label, style: _t(13, weight: FontWeight.w800)),
        ),
      ),
    );
  }

  Widget _lbl(String text) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 7),
    child: Text(text, style: _t(12.5)),
  );

  Widget _modeChip(String text, bool sel, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
          color: sel ? accent : _field,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(text, style: _t(12)),
      ),
    );
  }

  Widget _sheet() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      color: accent,
      child: Column(
        children: [
          SizedBox(
            height: 120,
            child: Stack(
              children: [
                Positioned(
                  left: 16,
                  top: 18,
                  child: GestureDetector(
                    onTap: () => setState(() {
                      sheetOpen = false;
                      error = null;
                    }),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.arrow_back_ios_new_rounded,
                          size: 16, color: accent),
                    ),
                  ),
                ),
                const Positioned(
                  left: 62,
                  right: 12,
                  top: 16,
                  child: _CoachBox(
                      'Pick type, category and amount, then tap SAVE'),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      child: Text(
                        '₹ $amount',
                        key: ValueKey<int>(amount),
                        style: _t(36, weight: FontWeight.w800),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              decoration: const BoxDecoration(
                color: _panel,
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 220,
                        height: 40,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.white, width: 1.5),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Row(
                          children: [
                            _toggleSeg('Income', isIncome, ColorCode.topBlue,
                                    () {
                                  setState(() {
                                    isIncome = true;
                                    catIndex = 0;
                                    error = null;
                                  });
                                }),
                            _toggleSeg(
                                'Expense', !isIncome, ColorCode.redColor, () {
                              setState(() {
                                isIncome = false;
                                catIndex = 0;
                                error = null;
                              });
                            }),
                          ],
                        ),
                      ),
                    ),
                    _lbl('Select Date'),
                    Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: _field,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 26,
                            height: 26,
                            decoration: const BoxDecoration(
                              color: Color(0xFF1E2340),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.calendar_today_outlined,
                                size: 12, color: Colors.white),
                          ),
                          const SizedBox(width: 12),
                          Text('Today', style: _t(13)),
                        ],
                      ),
                    ),
                    _lbl('Select Category'),
                    SizedBox(
                      height: 62,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: cats.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, i) {
                          final bool sel = i == catIndex;
                          return GestureDetector(
                            onTap: () => setState(() => catIndex = i),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 86,
                              decoration: BoxDecoration(
                                color: sel ? accent : _field,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 24,
                                    height: 24,
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(cats[i].$1,
                                        size: 14,
                                        color: sel
                                            ? accent
                                            : const Color(0xFFA3768D)),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(cats[i].$2,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: _t(10)),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    _lbl('Select Amount'),
                    Row(
                      children: [
                        for (final a in amounts) ...[
                          GestureDetector(
                            onTap: () => setState(() {
                              amount = a;
                              error = null;
                            }),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: a == amount ? accent : _field,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text('₹ $a', style: _t(11.5)),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                    _lbl('Add Note'),
                    Container(
                      height: 44,
                      padding: const EdgeInsets.only(left: 14, right: 12),
                      decoration: BoxDecoration(
                        color: _field,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _TypeText(
                              text: _note,
                              run: sheetOpen,
                              hint: 'description',
                              style: _t(13),
                              speed: const Duration(milliseconds: 90),
                            ),
                          ),
                          Text('${_note.length}/15',
                              style: _t(10, color: Colors.white54)),
                          const SizedBox(width: 10),
                          const Icon(Icons.photo_camera_outlined,
                              size: 18, color: Colors.white),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text(isIncome ? 'Money In' : 'Money Out',
                            style: _t(13, weight: FontWeight.w700)),
                        const SizedBox(width: 8),
                        const CircleAvatar(
                            radius: 2.5, backgroundColor: Colors.white38),
                        const SizedBox(width: 8),
                        GetBuilder<OnBoardingController>(
                          id: OnBoardingController.demoId,
                          builder: (c) => Text(
                            'Available: ${_rupee(c.balance)}',
                            style: _t(11, color: Colors.white54),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _modeChip('Cash', isCash,
                                () => setState(() => isCash = true)),
                        const SizedBox(width: 8),
                        _modeChip('Online', !isCash,
                                () => setState(() => isCash = false)),
                      ],
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 10),
                      _ErrorBox(error!),
                    ],
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ),
          GestureDetector(
            onTap: _save,
            child: Container(
              width: double.infinity,
              height: 54,
              color: ColorCode.topBlue,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.check, size: 20, color: Colors.white),
                  const SizedBox(width: 8),
                  Text('SAVE', style: _t(16, weight: FontWeight.w800)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return _PhoneFrame(
      child: Stack(
        fit: StackFit.expand,
        children: [
          _MockHome(
            onPlus: () => setState(() => sheetOpen = true),
            pulsePlus: !sheetOpen && !saved,
          ),
          Positioned(
            left: 14,
            right: 76,
            bottom: 14,
            child: _CoachBox(
              saved
                  ? 'Saved! Your balance and the small list update instantly.'
                  : 'Tap + to add your first transaction',
            ),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            left: 0,
            right: 0,
            top: sheetOpen ? 0 : _canvasH,
            height: _canvasH,
            child: _sheet(),
          ),
        ],
      ),
    );
  }
}

// Transaction list
class _TxnDemo extends StatefulWidget {
  final VoidCallback onComplete;
  const _TxnDemo({required this.onComplete});

  @override
  State<_TxnDemo> createState() => _TxnDemoState();
}

class _TxnDemoState extends State<_TxnDemo>
    with AutomaticKeepAliveClientMixin {
  bool open = false;
  bool showIncome = true;
  int cardIdx = 0;
  int periodIdx = 0;
  bool _advanced = false;
  Timer? _nextTimer;

  static const List<String> _cards = ['Default', 'SALARY'];
  static const List<String> _periods = ['Today', 'This Month'];

  static const DemoTxn _sample = DemoTxn(
    isIncome: true,
    amount: 1000,
    category: 'Gift & Grants',
    mode: 'Online',
    note: 'Gift from Broth',
  );
  static const DemoTxn _salary = DemoTxn(
    isIncome: true,
    amount: 10000,
    category: 'Salary',
    mode: 'Online',
    note: 'Monthly salary',
  );
  static const DemoTxn _older = DemoTxn(
    isIncome: false,
    amount: 450,
    category: 'Food',
    mode: 'Cash',
    note: 'Lunch with team',
  );

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _nextTimer?.cancel();
    super.dispose();
  }

  void _completeTask() {
    if (_advanced) return;
    _advanced = true;
    _nextTimer?.cancel();
    _nextTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) widget.onComplete();
    });
  }

  List<(DemoTxn, String)> _rows(OnBoardingController c) {
    final List<(DemoTxn, String)> r = [];
    if (cardIdx == 0) {
      final List<DemoTxn> live = c.txns.toList();
      if (live.isEmpty) {
        r.add((_sample, 'Just now'));
      } else {
        for (final DemoTxn t in live) {
          r.add((t, 'Just now'));
        }
      }
    } else {
      r.add((_salary, 'Today'));
    }
    if (periodIdx == 1) r.add((_older, 'Earlier this month'));
    return r;
  }

  Widget _dropdown(String text, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 124,
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF30365A)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(text, style: _t(12, weight: FontWeight.w600)),
            const Icon(Icons.keyboard_arrow_down_rounded,
                size: 18, color: Colors.white),
          ],
        ),
      ),
    );
  }

  Widget _tab(String label, double amt, bool active, Color color,
      VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 62,
          decoration: BoxDecoration(
            color: active ? color : const Color(0xFF080C27),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(label, style: _t(13, weight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(_rupee(amt), style: _t(14, weight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _screen() {
    return GetBuilder<OnBoardingController>(
      id: OnBoardingController.demoId,
      builder: (c) {
        final List<(DemoTxn, String)> all = _rows(c);
        final double inc = all
            .where((e) => e.$1.isIncome)
            .fold(0.0, (s, e) => s + e.$1.amount);
        final double exp = all
            .where((e) => !e.$1.isIncome)
            .fold(0.0, (s, e) => s + e.$1.amount);
        final List<(DemoTxn, String)> list =
        all.where((e) => e.$1.isIncome == showIncome).toList();

        return Container(
          color: _panel,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Column(
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () => setState(() => open = false),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        color: Color(0xFF1B1F3A),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.arrow_back_ios_new_rounded,
                          size: 15, color: Colors.white),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Text('Transactions',
                          style: _t(17, weight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(width: 36),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _dropdown(
                    _cards[cardIdx],
                        () {
                      setState(() {
                        cardIdx = (cardIdx + 1) % _cards.length;
                      });
                      _completeTask();
                    },
                  ),
                  _dropdown(
                    _periods[periodIdx],
                        () {
                      setState(() {
                        periodIdx = (periodIdx + 1) % _periods.length;
                      });
                      _completeTask();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _tab('Income', inc, showIncome, ColorCode.topBlue, () {
                    setState(() => showIncome = true);
                    _completeTask();
                  }),
                  const SizedBox(width: 10),
                  _tab('Expense', exp, !showIncome, ColorCode.redColor, () {
                    setState(() => showIncome = false);
                    _completeTask();
                  }),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: list.isEmpty
                    ? Padding(
                  padding: const EdgeInsets.only(bottom: 70),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.receipt_long_outlined,
                            size: 34, color: Colors.white38),
                        const SizedBox(height: 8),
                        Text('No transactions found',
                            style: _t(12, color: Colors.white54)),
                      ],
                    ),
                  ),
                )
                    : ListView.separated(
                  padding: const EdgeInsets.only(bottom: 80),
                  physics: const BouncingScrollPhysics(),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) =>
                      _TxnTile(list[i].$1, when: list[i].$2),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return _PhoneFrame(
      child: Stack(
        fit: StackFit.expand,
        children: [
          _MockHome(
            onFab: () => setState(() => open = true),
            pulseFab: !open,
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            left: open ? 0 : _canvasW,
            top: 0,
            width: _canvasW,
            height: _canvasH,
            child: _screen(),
          ),
          Positioned(
            left: 14,
            right: open ? 14 : 76,
            bottom: 14,
            child: _CoachBox(
              open
                  ? 'Tap Default / Today to switch card or time. Tap Income or Expense to filter.'
                  : 'Tap the graph button to see all transactions',
            ),
          ),
        ],
      ),
    );
  }
}

// Manage categories
class _Cat {
  final String name;
  final IconData icon;
  final Color color;
  bool visible;
  bool fresh;

  _Cat(this.name, this.icon, this.color,
      {this.visible = true, this.fresh = false});
}

class _CategoriesDemo extends StatefulWidget {
  final VoidCallback onComplete;
  const _CategoriesDemo({required this.onComplete});

  @override
  State<_CategoriesDemo> createState() => _CategoriesDemoState();
}

class _CategoriesDemoState extends State<_CategoriesDemo>
    with AutomaticKeepAliveClientMixin {
  static const int _maxCats = 4;
  static const List<String> _incomeSuggested = ['Freelance', 'Bonus'];
  static const List<String> _expenseSuggested = ['Health', 'Utilities'];

  bool isIncome = true;
  bool touched = false;
  int _fillNonce = 0;
  bool _advanced = false;
  Timer? _nextTimer;

  final List<_Cat> incomeList = [
    _Cat('Salary', Icons.payments_rounded, const Color(0xFF4CAF50)),
    _Cat('Dividend', Icons.savings_rounded, const Color(0xFF26C6DA)),
    _Cat('Gift & Grants', Icons.card_giftcard_rounded, const Color(0xFFD1789C)),
  ];

  final List<_Cat> expenseList = [
    _Cat('Food', Icons.restaurant_rounded, const Color(0xFFFF8A65)),
    _Cat('Shopping', Icons.shopping_bag_rounded, const Color(0xFFBA68C8)),
    _Cat('Bills', Icons.receipt_long_rounded, const Color(0xFF4DB6AC)),
  ];

  List<_Cat> get list => isIncome ? incomeList : expenseList;
  bool get _canAdd => list.length < _maxCats;

  String get _nextCatName {
    final List<String> pool = isIncome ? _incomeSuggested : _expenseSuggested;
    final int addedCount = math.max(0, list.length - 3);
    return pool[addedCount % pool.length];
  }

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _nextTimer?.cancel();
    super.dispose();
  }

  void _move(int i, int dir) {
    final int j = i + dir;
    if (j < 0 || j >= list.length) return;
    setState(() {
      final _Cat tmp = list[i];
      list[i] = list[j];
      list[j] = tmp;
      touched = true;
    });
  }

  void _save() {
    if (!_canAdd) return;
    final String name = _nextCatName;
    setState(() {
      list.add(_Cat(
        name,
        isIncome ? Icons.work_outline_rounded : Icons.favorite_rounded,
        const Color(0xFFFFC107),
        fresh: true,
      ));
      touched = true;
    });
    if (!_advanced) {
      _advanced = true;
      _nextTimer?.cancel();
      _nextTimer = Timer(const Duration(milliseconds: 1000), () {
        if (mounted) widget.onComplete();
      });
    }
  }

  Widget _typeTab(String label, IconData icon, bool active, Color color,
      VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? color : Colors.black,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: Colors.white),
              const SizedBox(width: 6),
              Text(label, style: _t(13, weight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final List<_Cat> items = list;
    final String coach = !_canAdd
        ? 'Category added! Switch tab or use the eye to hide it anytime.'
        : touched
        ? 'Nice! Tap Save to add "$_nextCatName", or use the eye to hide one.'
        : 'Use the arrows to reorder, or tap Save to add "$_nextCatName".';

    return _PhoneFrame(
      child: Container(
        color: _panel,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Column(
                children: [
                  Row(
                    children: [
                      const _MockLogo(36),
                      Expanded(
                        child: Center(
                          child: Text('Manage Categories',
                              style: _t(16, weight: FontWeight.w700)),
                        ),
                      ),
                      const SizedBox(width: 36),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _typeTab('Income', Icons.arrow_downward_rounded, isIncome,
                          ColorCode.topBlue, () {
                            setState(() => isIncome = true);
                          }),
                      const SizedBox(width: 10),
                      _typeTab('Expense', Icons.arrow_upward_rounded, !isIncome,
                          ColorCode.redColor, () {
                            setState(() => isIncome = false);
                          }),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _CoachBox(coach),
                  const SizedBox(height: 10),
                ],
              ),
            ),
            Expanded(
              child: ClipRect(
                child: SingleChildScrollView(
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Column(
                      key: ValueKey<bool>(isIncome),
                      children: [
                        for (int i = 0; i < items.length; i++)
                          Opacity(
                            opacity: items[i].visible ? 1 : 0.45,
                            child: Container(
                              height: 54,
                              margin: const EdgeInsets.only(bottom: 6),
                              padding:
                              const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: Colors.black,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: items[i].color.withOpacity(0.22),
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                    child: Icon(items[i].icon,
                                        size: 18, color: items[i].color),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      items[i].name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: _t(13, weight: FontWeight.w700),
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () => _move(i, -1),
                                    child: Icon(
                                        Icons.keyboard_arrow_up_rounded,
                                        size: 22,
                                        color: i == 0
                                            ? Colors.white24
                                            : Colors.white),
                                  ),
                                  GestureDetector(
                                    onTap: () => _move(i, 1),
                                    child: Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        size: 22,
                                        color: i == items.length - 1
                                            ? Colors.white24
                                            : Colors.white),
                                  ),
                                  GestureDetector(
                                    onTap: () => setState(() {
                                      items[i].visible = !items[i].visible;
                                      touched = true;
                                    }),
                                    child: Padding(
                                      padding: const EdgeInsets.only(left: 4),
                                      child: Icon(
                                        items[i].visible
                                            ? Icons.visibility_rounded
                                            : Icons.visibility_off_rounded,
                                        size: 19,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Container(
              height: 60,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: ColorCode.topBlue,
                borderRadius:
                const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.add_circle_outline_rounded,
                      size: 20, color: Colors.white70),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _fillNonce++),
                      behavior: HitTestBehavior.opaque,
                      child: _TypeText(
                        key: ValueKey<String>(
                            '${isIncome}_${list.length}_$_fillNonce'),
                        text: _canAdd ? _nextCatName : 'Category',
                        run: _canAdd,
                        hint: 'Category',
                        style: _t(14, color: Colors.white70),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _save,
                    child: _Pulse(
                      active: _canAdd,
                      circle: false,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 9),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text('Save',
                            style: _t(12,
                                color: ColorCode.topBlue,
                                weight: FontWeight.w700)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Manage cards
class _YesNo extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const _YesNo({required this.value, required this.onChanged});

  Widget _seg(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF4285F4) : Colors.white12,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: _t(11,
              color: active ? Colors.white : Colors.white54,
              weight: FontWeight.w700),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _seg('Yes', value, () => onChanged(true)),
        const SizedBox(width: 6),
        _seg('No', !value, () => onChanged(false)),
      ],
    );
  }
}

const List<Color> _cardPalette = [
  Color(0xFF0284C7),
  Color(0xFF7C4DFF),
  Color(0xFF00897B),
  Color(0xFFE0701B),
];

Color _paletteColor(int i) =>
    i == 0 ? ColorCode.topBlue : _cardPalette[(i - 1) % _cardPalette.length];

class _DemoCard {
  final String name;
  final double balance;
  final int palette;
  final bool credit;
  final bool debit;
  final bool hidden;
  final bool isDefault;
  final int creditLimit;
  final int debitLimit;

  const _DemoCard(
      this.name, {
        this.balance = 0,
        this.palette = 0,
        this.credit = false,
        this.debit = false,
        this.hidden = false,
        this.isDefault = false,
        this.creditLimit = 1000,
        this.debitLimit = 1000,
      });

  _DemoCard copyWith({
    bool? credit,
    bool? debit,
    bool? hidden,
    int? creditLimit,
    int? debitLimit,
  }) =>
      _DemoCard(
        name,
        balance: balance,
        palette: palette,
        isDefault: isDefault,
        credit: credit ?? this.credit,
        debit: debit ?? this.debit,
        hidden: hidden ?? this.hidden,
        creditLimit: creditLimit ?? this.creditLimit,
        debitLimit: debitLimit ?? this.debitLimit,
      );
}

class _CardsDemo extends StatefulWidget {
  final VoidCallback onComplete;
  const _CardsDemo({required this.onComplete});

  @override
  State<_CardsDemo> createState() => _CardsDemoState();
}

class _CardsDemoState extends State<_CardsDemo>
    with AutomaticKeepAliveClientMixin {
  static const int _maxCards = 4;
  static const List<String> _suggested = [
    'Travel',
    'Shopping',
    'Savings',
    'Bills'
  ];

  final List<_DemoCard> cards = [
    const _DemoCard('Default', balance: 25000, palette: 0, isDefault: true),
    const _DemoCard('SALARY', balance: 10000, palette: 1),
  ];

  bool dialog = false;
  int? editIndex;
  String draftName = '';
  bool dCredit = false;
  bool dDebit = false;
  bool dHide = false;
  int dCreditLimit = 1000;
  int dDebitLimit = 1000;

  bool created = false;
  bool _advanced = false;
  Timer? _nextTimer;

  bool toastOn = false;
  String toastText = '';
  Timer? _toastTimer;

  bool get _isCreate => editIndex == null;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _toastTimer?.cancel();
    _nextTimer?.cancel();
    super.dispose();
  }

  void _toast(String msg) {
    _toastTimer?.cancel();
    setState(() {
      toastText = msg;
      toastOn = true;
    });
    _toastTimer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => toastOn = false);
    });
  }

  void _openCreate() {
    if (cards.length >= _maxCards) {
      _toast('Demo limit reached ($_maxCards cards)');
      return;
    }
    setState(() {
      editIndex = null;
      draftName = _suggested[(cards.length - 1) % _suggested.length];
      dCredit = false;
      dDebit = false;
      dHide = false;
      dCreditLimit = 1000;
      dDebitLimit = 1000;
      dialog = true;
    });
  }

  void _openEdit(int i) {
    final _DemoCard c = cards[i];
    setState(() {
      editIndex = i;
      draftName = c.name;
      dCredit = c.credit;
      dDebit = c.debit;
      dHide = c.hidden;
      dCreditLimit = c.creditLimit;
      dDebitLimit = c.debitLimit;
      dialog = true;
    });
  }

  void _submit() {
    final bool wasCreate = _isCreate;
    setState(() {
      if (wasCreate) {
        cards.add(_DemoCard(
          draftName,
          palette: 1 + (cards.length - 1) % _cardPalette.length,
          credit: dCredit,
          debit: dDebit,
          hidden: dHide,
          creditLimit: dCreditLimit,
          debitLimit: dDebitLimit,
        ));
        created = true;
      } else {
        final int i = editIndex!;
        if (i < cards.length) {
          cards[i] = cards[i].copyWith(
            credit: dCredit,
            debit: dDebit,
            hidden: dHide,
            creditLimit: dCreditLimit,
            debitLimit: dDebitLimit,
          );
        }
      }
      dialog = false;
    });
    _toast(wasCreate ? 'Card created successfully' : 'Card updated successfully');
    if (wasCreate && !_advanced) {
      _advanced = true;
      _nextTimer?.cancel();
      _nextTimer = Timer(const Duration(milliseconds: 1150), () {
        if (mounted) widget.onComplete();
      });
    }
  }

  void _delete(int i) {
    setState(() => cards.removeAt(i));
    _toast('Card deleted successfully');
  }

  Widget _roundBtn(IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 34,
        height: 34,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 17, color: color),
      ),
    );
  }

  Widget _badge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white24,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: _t(8.5, weight: FontWeight.w700)),
    );
  }

  Widget _cardTile(int i) {
    final _DemoCard c = cards[i];
    final Color base = _paletteColor(c.palette);
    final Color color =
    c.hidden ? Color.lerp(base, Colors.white, 0.14)! : base;

    return ClipPath(
      clipper: BalanceCardClipper(),
      child: Container(
        width: 140,
        height: 152,
        color: color,
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                    BorderRadius.vertical(bottom: Radius.circular(3)),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: 116,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            c.name,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _t(13, weight: FontWeight.w600),
                          ),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _rupee(c.balance),
                              textAlign: TextAlign.center,
                              style: _t(18, weight: FontWeight.w800),
                            ),
                          ),
                          if (c.credit || c.debit) ...[
                            const SizedBox(height: 6),
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 4,
                              runSpacing: 3,
                              children: [
                                if (c.credit)
                                  _badge('Credit ₹${c.creditLimit}'),
                                if (c.debit) _badge('Debit ₹${c.debitLimit}'),
                              ],
                            ),
                          ],
                          if (!c.isDefault) ...[
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _roundBtn(Icons.edit_rounded, base,
                                        () => _openEdit(i)),
                                const SizedBox(width: 12),
                                _roundBtn(Icons.delete_outline_rounded, base,
                                        () => _delete(i)),
                              ],
                            ),
                          ],
                        ],
                      ),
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

  Widget _carousel(List<int> idx) {
    return SizedBox(
      height: 152,
      child: Center(
        child: ListView.separated(
          shrinkWrap: true,
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: idx.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (_, n) => _cardTile(idx[n]),
        ),
      ),
    );
  }

  Widget _emptyBox(IconData icon, String text) {
    return Container(
      width: double.infinity,
      height: 96,
      decoration: BoxDecoration(
        color: const Color(0xFF0E1230),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF1E2340)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 26, color: Colors.white38),
          const SizedBox(height: 6),
          Text(text, style: _t(12, color: Colors.white54)),
        ],
      ),
    );
  }

  Widget _section(String title, int count, double total) {
    return Row(
      children: [
        Text(title, style: _t(15, weight: FontWeight.w700)),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          decoration: BoxDecoration(
            color: _field,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text('$count', style: _t(11, weight: FontWeight.w700)),
        ),
        const Spacer(),
        Text(_rupee(total),
            style: _t(11.5, color: Colors.white54, weight: FontWeight.w600)),
      ],
    );
  }

  Widget _switch(bool on, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 40,
        height: 22,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: on ? ColorCode.topBlue : Colors.white12,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white, width: 1.2),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 200),
          alignment: on ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: on ? Colors.white : Colors.white54,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }

  Widget _stepBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: Colors.white12,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 15, color: Colors.white),
      ),
    );
  }

  Widget _limitBlock(
      String label,
      bool on,
      ValueChanged<bool> onChanged,
      int amount,
      VoidCallback minus,
      VoidCallback plus,
      ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2340),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 30,
            child: Row(
              children: [
                Expanded(
                    child: Text(label, style: _t(13, weight: FontWeight.w700))),
                _YesNo(
                    value: on, onChanged: (v) => setState(() => onChanged(v))),
              ],
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            alignment: Alignment.topCenter,
            child: on
                ? Container(
              margin: const EdgeInsets.only(top: 8),
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF0E1230),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label,
                            style: _t(9, color: Colors.white54)),
                        Text('₹ $amount',
                            style: _t(13, weight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  _stepBtn(Icons.remove_rounded, minus),
                  const SizedBox(width: 8),
                  _stepBtn(Icons.add_rounded, plus),
                ],
              ),
            )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  int _step(int v, int d) => (v + d).clamp(500, 100000);

  Widget _dialog() {
    return GestureDetector(
      onTap: () {},
      child: Container(
        width: 270,
        constraints: const BoxConstraints(maxHeight: 540),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF111733),
          borderRadius: BorderRadius.circular(22),
        ),
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_isCreate ? 'Create New Card' : 'Edit Card Details',
                  style: _t(15, weight: FontWeight.w700)),
              const SizedBox(height: 12),
              Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: const Color(0xFF1B2140),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _isCreate ? Colors.white : Colors.white24,
                    width: 1.2,
                  ),
                ),
                child: _isCreate
                    ? _TypeText(
                  text: draftName,
                  run: dialog,
                  hint: 'Card Name',
                  style: _t(13),
                )
                    : Text(draftName, style: _t(13)),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(top: 4, right: 8, bottom: 8),
                  child: Text('${draftName.length}/15',
                      style: _t(10, color: Colors.white70)),
                ),
              ),
              _limitBlock(
                'Credit Limit',
                dCredit,
                    (v) => dCredit = v,
                dCreditLimit,
                    () => setState(() => dCreditLimit = _step(dCreditLimit, -500)),
                    () => setState(() => dCreditLimit = _step(dCreditLimit, 500)),
              ),
              _limitBlock(
                'Debit Limit',
                dDebit,
                    (v) => dDebit = v,
                dDebitLimit,
                    () => setState(() => dDebitLimit = _step(dDebitLimit, -500)),
                    () => setState(() => dDebitLimit = _step(dDebitLimit, 500)),
              ),
              Container(
                height: 54,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E2340),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(
                      dHide
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Hide Card',
                              style: _t(13, weight: FontWeight.w700)),
                          Text(dHide ? 'Status: Hidden' : 'Status: Visible',
                              style: _t(10, color: Colors.white54)),
                        ],
                      ),
                    ),
                    _switch(dHide, () => setState(() => dHide = !dHide)),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  GestureDetector(
                    onTap: () => setState(() => dialog = false),
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child:
                      Text('Cancel', style: _t(13, color: Colors.white54)),
                    ),
                  ),
                  const SizedBox(width: 16),
                  GestureDetector(
                    onTap: _submit,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 11),
                      decoration: BoxDecoration(
                        color: ColorCode.topBlue,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(_isCreate ? 'Create Card' : 'Update',
                          style: _t(13, weight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _toastBox() {
    return Positioned(
      left: 14,
      right: 14,
      bottom: 62,
      child: IgnorePointer(
        child: AnimatedSlide(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          offset: toastOn ? Offset.zero : const Offset(0, 0.4),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 220),
            opacity: toastOn ? 1 : 0,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF080C27),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF1E2340)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: const BoxDecoration(
                      color: Color(0xFF0B3B34),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.check_circle_rounded,
                        size: 20, color: _green),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Success',
                            style: _t(12.5, weight: FontWeight.w700)),
                        Text(toastText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _t(11, color: Colors.white70)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final List<int> activeIdx = [
      for (int i = 0; i < cards.length; i++)
        if (!cards[i].hidden) i
    ];
    final List<int> hiddenIdx = [
      for (int i = 0; i < cards.length; i++)
        if (cards[i].hidden) i
    ];
    double sum(List<int> l) => l.fold(0.0, (s, i) => s + cards[i].balance);

    final bool hasHidden = hiddenIdx.isNotEmpty;
    final String coach = dialog
        ? (_isCreate
        ? 'Name your card, set optional limits, then tap Create Card'
        : 'Change the details, or turn on Hide Card, then tap Update')
        : hasHidden
        ? 'Hidden cards move to the Hidden Cards section. Edit one to show it again.'
        : created
        ? 'Card created! Tap the pencil to edit or the bin to delete.'
        : 'Tap + to create a card, or the pencil to edit one';

    return _PhoneFrame(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            color: Colors.black,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Column(
              children: [
                Row(
                  children: [
                    const _MockLogo(36),
                    Expanded(
                      child: Center(
                        child: Text('Manage Cards',
                            style: _t(16, weight: FontWeight.w700)),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(4),
                      child: GestureDetector(
                        onTap: _openCreate,
                        child: _Pulse(
                          active: !dialog && !created,
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.add,
                                size: 22, color: ColorCode.topBlue),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ClipRect(
                    child: SingleChildScrollView(
                      physics: const NeverScrollableScrollPhysics(),
                      child: Column(
                        children: [
                          _section('Active Cards', activeIdx.length,
                              sum(activeIdx)),
                          const SizedBox(height: 10),
                          activeIdx.isEmpty
                              ? _emptyBox(Icons.credit_card_off_rounded,
                              'No active cards')
                              : _carousel(activeIdx),
                          const SizedBox(height: 16),
                          _section('Hidden Cards', hiddenIdx.length,
                              sum(hiddenIdx)),
                          const SizedBox(height: 10),
                          hiddenIdx.isEmpty
                              ? _emptyBox(Icons.visibility_off_outlined,
                              'No hidden cards')
                              : _carousel(hiddenIdx),
                          const SizedBox(height: 90),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 14,
            right: 14,
            bottom: 14,
            child: _CoachBox(coach),
          ),
          _toastBox(),
          Positioned.fill(
            child: IgnorePointer(
              ignoring: !dialog,
              child: GestureDetector(
                onTap: () => setState(() => dialog = false),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 220),
                  opacity: dialog ? 1 : 0,
                  child: Container(
                    color: Colors.black54,
                    alignment: Alignment.center,
                    child: AnimatedScale(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutBack,
                      scale: dialog ? 1 : 0.88,
                      child: _dialog(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Create Goals screen (Image 1)
class _GoalListScreen extends StatelessWidget {
  final int amount;
  final int day;
  final int monthly;
  final String targetDate;
  final String coachText;
  final VoidCallback onAddNew;
  final VoidCallback onManageDeduction;

  const _GoalListScreen({
    required this.amount,
    required this.day,
    required this.monthly,
    required this.targetDate,
    required this.coachText,
    required this.onAddNew,
    required this.onManageDeduction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _panel,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              children: [
                Row(
                  children: [
                    const _MockLogo(36),
                    Expanded(
                      child: Center(
                        child: Text('Create Goals',
                            style: _t(16, weight: FontWeight.w700)),
                      ),
                    ),
                    GestureDetector(
                      onTap: onAddNew,
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(Icons.add,
                            size: 20, color: Color(0xFF1B1F3A)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 72),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFF082B6B),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: Colors.white12,
                                      borderRadius: BorderRadius.circular(7),
                                    ),
                                    child: const Icon(
                                        Icons.account_balance_wallet_rounded,
                                        size: 14,
                                        color: Colors.white),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text('TOTAL SAVINGS PROGRESS',
                                        style: _t(9.5, weight: FontWeight.w700)),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                          color: Colors.white70, width: 1),
                                    ),
                                    child: Text('0% Saved', style: _t(9)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text('₹ 0.00',
                                  style: _t(22, weight: FontWeight.w800)),
                              Text('Target: ₹ ${_inr(amount)}.00',
                                  style: _t(11.5, color: Colors.white70)),
                              const SizedBox(height: 10),
                              Container(
                                height: 7,
                                decoration: BoxDecoration(
                                  color: Colors.white24,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 7),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0A2050),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.flag_rounded,
                                        size: 12, color: Colors.white),
                                    const SizedBox(width: 6),
                                    Text('1 Active Goals',
                                        style: _t(10, weight: FontWeight.w600)),
                                    const SizedBox(width: 14),
                                    const Icon(Icons.trending_up_rounded,
                                        size: 12, color: Colors.white),
                                    const SizedBox(width: 5),
                                    Text('On Track',
                                        style: _t(10, weight: FontWeight.w600)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Text('My Goals',
                                style: _t(14.5, weight: FontWeight.w700)),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF5B62F5),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text('1',
                                  style: _t(10.5, weight: FontWeight.w700)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _field,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF0B3B34),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Icon(Icons.flag_rounded,
                                        size: 18, color: _green),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Text('Goal',
                                            style: _t(13.5,
                                                weight: FontWeight.w700)),
                                        Text('MacBook',
                                            style: _t(10.5,
                                                color: Colors.white54)),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF0B3B34),
                                      borderRadius: BorderRadius.circular(8),
                                      border:
                                      Border.all(color: _green, width: 1),
                                    ),
                                    child: Text('ACTIVE',
                                        style: _t(9,
                                            color: _green,
                                            weight: FontWeight.w800)),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(Icons.more_vert,
                                      size: 16, color: Colors.white54),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('₹ 0.00 / ₹ ${_inr(amount)}.00',
                                      style: _t(11, weight: FontWeight.w700)),
                                  Text('Left: ₹ ${_inr(amount)}.00',
                                      style: _t(10, color: Colors.white54)),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      const CircleAvatar(
                                          radius: 3, backgroundColor: _green),
                                      const SizedBox(width: 5),
                                      Text('0% Completed',
                                          style: _t(9.5,
                                              color: _green,
                                              weight: FontWeight.w600)),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      const CircleAvatar(
                                          radius: 3,
                                          backgroundColor: Colors.white38),
                                      const SizedBox(width: 5),
                                      Text('100% Remaining',
                                          style:
                                          _t(9.5, color: Colors.white54)),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Container(
                                height: 6,
                                decoration: BoxDecoration(
                                  color: Colors.white12,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                              const SizedBox(height: 9),
                              Row(
                                children: [
                                  const Icon(Icons.calendar_today_rounded,
                                      size: 11, color: Colors.white54),
                                  const SizedBox(width: 5),
                                  Text(targetDate,
                                      style: _t(9.5, color: Colors.white70)),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF1F264A),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text('31d left',
                                        style: _t(9, weight: FontWeight.w700)),
                                  ),
                                  const Spacer(),
                                  Text('View >',
                                      style: _t(9.5,
                                          color: Colors.white70,
                                          weight: FontWeight.w700)),
                                ],
                              ),
                              const SizedBox(height: 7),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0B3B34),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text('₹ ${_inr(monthly)}.00/mo',
                                    style: _t(9.5,
                                        color: _green,
                                        weight: FontWeight.w700)),
                              ),
                              const SizedBox(height: 10),
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: onManageDeduction,
                                child: _Pulse(
                                  active: true,
                                  circle: false,
                                  child: Container(
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF252A48),
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                      MainAxisAlignment.center,
                                      children: [
                                        const Icon(Icons.tune_rounded,
                                            size: 14, color: Colors.white),
                                        const SizedBox(width: 8),
                                        Text('Manage Deduction Amount',
                                            style: _t(11,
                                                weight: FontWeight.w700)),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 14,
            right: 126,
            bottom: 12,
            child: _CoachBox(coachText),
          ),
          Positioned(
            right: 14,
            bottom: 12,
            child: GestureDetector(
              onTap: onAddNew,
              child: Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF6C63FF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.add, size: 16, color: Colors.white),
                    const SizedBox(width: 5),
                    Text('New Goal', style: _t(11.5, weight: FontWeight.w700)),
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

class _DeductionRuleScreen extends StatelessWidget {
  final int monthly;
  final int monthsLeft;
  final int day;
  final bool autoSplit;
  final int defaultPct;
  final int salaryPct;
  final bool saved;
  final bool showBack;
  final VoidCallback? onBack;
  final ValueChanged<bool> onModeChanged;
  final VoidCallback onDefaultMinus;
  final VoidCallback onDefaultPlus;
  final VoidCallback onSalaryMinus;
  final VoidCallback onSalaryPlus;
  final VoidCallback onSave;

  const _DeductionRuleScreen({
    required this.monthly,
    required this.monthsLeft,
    required this.day,
    required this.autoSplit,
    required this.defaultPct,
    required this.salaryPct,
    required this.saved,
    this.showBack = false,
    this.onBack,
    required this.onModeChanged,
    required this.onDefaultMinus,
    required this.onDefaultPlus,
    required this.onSalaryMinus,
    required this.onSalaryPlus,
    required this.onSave,
  });

  String _daySuffix(int d) {
    if (d == 1) return '1st';
    if (d == 2) return '2nd';
    if (d == 3) return '3rd';
    return '${d}th';
  }

  Widget _pillTag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFF1B2140),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(text, style: _t(9.5, color: Colors.white70)),
    );
  }

  Widget _modeCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 112,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: selected ? ColorCode.topBlue : const Color(0xFF0E1330),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? Colors.white30 : Colors.white12,
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: selected
                          ? Colors.white24
                          : const Color(0xFF1B2140),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 13, color: Colors.white),
                  ),
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 16,
                    color: selected ? Colors.white : Colors.white38,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _t(11, weight: FontWeight.w700),
              ),
              const SizedBox(height: 3),
              Expanded(
                child: Text(
                  subtitle,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: _t(9,
                      color: selected ? Colors.white70 : Colors.white54,
                      height: 1.25),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pctBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          color: const Color(0xFFE8EEFF),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon, size: 14, color: ColorCode.topBlue),
      ),
    );
  }

  Widget _cardRow({
    required String name,
    required int pct,
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required VoidCallback onMinus,
    required VoidCallback onPlus,
  }) {
    final double cardAmount = monthly * pct / 100.0;
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, size: 16, color: iconColor),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style:
                    _t(12.5, color: Colors.black, weight: FontWeight.w700)),
                Text('$pct% of target',
                    style: _t(10, color: const Color(0xFF6A71A8))),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween<double>(end: cardAmount),
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                builder: (_, v, __) => Text('₹${_inr(v.round())}/mo',
                    style: _t(11.5, color: _green, weight: FontWeight.w800)),
              ),
              if (!autoSplit) ...[
                const SizedBox(height: 3),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _pctBtn(Icons.remove_rounded, onMinus),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text('$pct%',
                          style: _t(10,
                              color: Colors.black87, weight: FontWeight.w700)),
                    ),
                    _pctBtn(Icons.add_rounded, onPlus),
                  ],
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int dPct = autoSplit ? 50 : defaultPct;
    final int sPct = autoSplit ? 50 : salaryPct;
    final int eachAuto = (monthly / 2).round();

    return Container(
      color: _panel,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        children: [
          Row(
            children: [
              if (showBack)
                GestureDetector(
                  onTap: onBack,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: Color(0xFF1B1F3A),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.arrow_back_ios_new_rounded,
                        size: 15, color: Colors.white),
                  ),
                )
              else
                const _MockLogo(36),
              Expanded(
                child: Center(
                  child: Text('Deduction Rule',
                      style: _t(16, weight: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: 36),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E1330),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                            color: Color(0xFFE8EEFF),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.account_balance_wallet_outlined,
                              size: 19, color: ColorCode.topBlue),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('MacBook',
                                  style: _t(13.5, weight: FontWeight.w700)),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 5,
                                runSpacing: 4,
                                children: [
                                  _pillTag(
                                      '$monthsLeft ${monthsLeft == 1 ? 'mo' : 'mos'} left'),
                                  _pillTag('Every ${_daySuffix(day)}'),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('MONTHLY TARGET',
                                style: _t(8.5,
                                    color: Colors.white54,
                                    weight: FontWeight.w700)),
                            Text('₹${_inr(monthly)}',
                                style: _t(15,
                                    color: _green, weight: FontWeight.w800)),
                            Text('/ month',
                                style: _t(9, color: Colors.white54)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text('Split Mode', style: _t(13, weight: FontWeight.w700)),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      _modeCard(
                        title: 'Auto-Split Equally',
                        subtitle:
                        'Divides ₹${_inr(monthly)} equally on the ${_daySuffix(day)}.',
                        icon: Icons.bolt_rounded,
                        selected: autoSplit,
                        onTap: () => onModeChanged(true),
                      ),
                      const SizedBox(width: 8),
                      _modeCard(
                        title: 'Custom % Split',
                        subtitle:
                        'Choose what % each card contributes monthly.',
                        icon: Icons.view_week_rounded,
                        selected: !autoSplit,
                        onTap: () => onModeChanged(false),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text('Active Cards',
                          style: _t(13, weight: FontWeight.w700)),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0B3B34),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          autoSplit
                              ? '2 Cards • ₹${_inr(eachAuto)}/mo each'
                              : '2 Cards • ${dPct + sPct}% split',
                          style: _t(9, color: _green, weight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _cardRow(
                    name: 'Default',
                    pct: dPct,
                    icon: Icons.star_rounded,
                    iconBg: const Color(0xFFE8EEFF),
                    iconColor: ColorCode.topBlue,
                    onMinus: onDefaultMinus,
                    onPlus: onDefaultPlus,
                  ),
                  _cardRow(
                    name: 'SALARY',
                    pct: sPct,
                    icon: Icons.credit_card_rounded,
                    iconBg: const Color(0xFFEDE7F6),
                    iconColor: const Color(0xFF7C4DFF),
                    onMinus: onSalaryMinus,
                    onPlus: onSalaryPlus,
                  ),
                  const SizedBox(height: 4),
                  _CoachBox(
                    saved
                        ? 'Saved! ${autoSplit ? 'Auto-Split Equally' : 'Custom $dPct% / $sPct%'} is active.'
                        : autoSplit
                        ? 'Switch to Custom % Split to set manual card % or save now.'
                        : 'Adjust % with - / + for each card, then tap Save.',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: onSave,
            child: _Pulse(
              active: !saved,
              circle: false,
              child: Container(
                width: double.infinity,
                height: 44,
                decoration: BoxDecoration(
                  color: ColorCode.topBlue,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Save Deduction Plan',
                        style: _t(13, weight: FontWeight.w700)),
                    const SizedBox(width: 6),
                    const Icon(Icons.check_rounded,
                        size: 16, color: Colors.white),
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

// Create Savings Goal (Images 2 & 3) -> slides to Create Goals (Image 1)
class _GoalDemo extends StatefulWidget {
  final VoidCallback onComplete;
  const _GoalDemo({required this.onComplete});

  @override
  State<_GoalDemo> createState() => _GoalDemoState();
}

class _GoalDemoState extends State<_GoalDemo>
    with AutomaticKeepAliveClientMixin {
  static const Color _goalGreen = Color(0xFF1B8A3E);
  static const List<(int, String)> amounts = [
    (25000, '₹ 25,000'),
    (50000, '₹ 50,000 (50k)'),
    (100000, '₹ 1,00,000 (1L)'),
    (200000, '₹ 2,00,000 (2L)'),
  ];
  static const List<int> days = [1, 2, 3, 4, 5];
  static const List<int> months = [1, 3, 6, 12];
  static const List<String> monthLabels = [
    '1 Month',
    '3 Months',
    '6 Months',
    '1 Year',
  ];
  static const List<String> targetDates = [
    '1 Jan 2027',
    '1 Mar 2027',
    '1 Jun 2027',
    '1 Dec 2027',
  ];

  int amount = 25000;
  int day = 1;
  int monthIdx = 0;
  bool listOpen = false;

  @override
  bool get wantKeepAlive => true;

  int get monthly => (amount / months[monthIdx]).ceil();

  void _createGoal() {
    setState(() => listOpen = true);
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 5),
      child: Text(text, style: _t(11, color: Colors.white60)),
    );
  }

  Widget _fieldBox({
    required IconData icon,
    required String text,
    Color iconColor = _green,
  }) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: _field,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 15, color: iconColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _t(12.5, weight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _goalChip(String text, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF0B3B34) : _field,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? _green : Colors.transparent,
            width: 1,
          ),
        ),
        child: Text(
          text,
          style: _t(10.5,
              color: selected ? _green : Colors.white70,
              weight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _form() {
    return Container(
      color: _panel,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(
                  color: Color(0xFF1B1F3A),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.arrow_back_ios_new_rounded,
                    size: 14, color: Colors.white),
              ),
              Expanded(
                child: Center(
                  child: Text('Create Savings Goal',
                      style: _t(15.5, weight: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: 34),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F1634),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0xFFF7D774),
                                    Color(0xFFC89B2B),
                                  ],
                                ),
                              ),
                              child: const Icon(Icons.emoji_events_rounded,
                                  size: 17, color: Color(0xFF5A3F00)),
                            ),
                            const SizedBox(width: 10),
                            Text('MacBook',
                                style: _t(14, weight: FontWeight.w700)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text('Target Amount',
                            style: _t(10, color: Colors.white54)),
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(end: amount.toDouble()),
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOutCubic,
                          builder: (_, v, __) => Text('₹ ${_inr(v.round())}',
                              style: _t(21, weight: FontWeight.w800)),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 5),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0B2C32),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.event_repeat_rounded,
                                      size: 12, color: _green),
                                  const SizedBox(width: 5),
                                  Text('Day $day / mo',
                                      style: _t(10, weight: FontWeight.w700)),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 5),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0B2C32),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.calendar_today_rounded,
                                      size: 11, color: _green),
                                  const SizedBox(width: 5),
                                  Text(targetDates[monthIdx],
                                      style: _t(10, weight: FontWeight.w700)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  _label('Goal Name *'),
                  _fieldBox(
                    icon: Icons.bookmark_border_rounded,
                    text: 'MacBook',
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 3, right: 4),
                      child:
                      Text('7/15', style: _t(9.5, color: Colors.white54)),
                    ),
                  ),
                  _label('Goal Description *'),
                  _fieldBox(
                    icon: Icons.notes_rounded,
                    text: 'New MacBook Pro',
                  ),
                  _label('Target Amount *'),
                  Container(
                    height: 38,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: _field,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Text('₹',
                            style: _t(13,
                                color: _green, weight: FontWeight.w700)),
                        const SizedBox(width: 8),
                        Text('${_inr(amount)}',
                            style: _t(13, weight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final a in amounts)
                        _goalChip(a.$2, a.$1 == amount,
                                () => setState(() => amount = a.$1)),
                    ],
                  ),
                  _label('Monthly Deduction Day * (1 - 28)'),
                  _fieldBox(
                    icon: Icons.calendar_today_rounded,
                    text: '$day',
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 30,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: days.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 6),
                      itemBuilder: (_, i) => _goalChip('Day ${days[i]}',
                          days[i] == day, () => setState(() => day = days[i])),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Target Completion Date *',
                          style: _t(11, color: Colors.white60)),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0B3B34),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text('${months[monthIdx]} mo left',
                            style: _t(9.5,
                                color: _green, weight: FontWeight.w700)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _field,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: const Color(0xFF0B3B34),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.calendar_month_rounded,
                              size: 15, color: _green),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Target Date',
                                  style: _t(9, color: Colors.white54)),
                              Text(targetDates[monthIdx],
                                  style: _t(12, weight: FontWeight.w700)),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0B3B34),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('Change',
                                  style: _t(10,
                                      color: _green, weight: FontWeight.w700)),
                              const SizedBox(width: 4),
                              const Icon(Icons.edit_calendar_rounded,
                                  size: 11, color: _green),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (int i = 0; i < months.length; i++)
                        _goalChip(monthLabels[i], i == monthIdx,
                                () => setState(() => monthIdx = i)),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: Container(
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _field,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text('Cancel',
                      style: _t(12,
                          color: Colors.white70, weight: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 5,
                child: GestureDetector(
                  onTap: _createGoal,
                  child: _Pulse(
                    active: !listOpen,
                    circle: false,
                    child: Container(
                      height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _goalGreen,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Create Goal • ₹${_inr(monthly)}/mo',
                        style: _t(12, weight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return _PhoneFrame(
      child: Stack(
        fit: StackFit.expand,
        children: [
          _form(),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            left: listOpen ? 0 : _canvasW,
            top: 0,
            width: _canvasW,
            height: _canvasH,
            child: _GoalListScreen(
              amount: amount,
              day: day,
              monthly: monthly,
              targetDate: targetDates[monthIdx],
              coachText: 'Tap Manage Deduction Amount to split cards',
              onAddNew: () => setState(() => listOpen = false),
              onManageDeduction: widget.onComplete,
            ),
          ),
        ],
      ),
    );
  }
}

// Deduction Rule onboarding step (starts directly on Deduction Rule screen)
class _DeductionDemo extends StatefulWidget {
  final VoidCallback onComplete;
  const _DeductionDemo({required this.onComplete});

  @override
  State<_DeductionDemo> createState() => _DeductionDemoState();
}

class _DeductionDemoState extends State<_DeductionDemo>
    with AutomaticKeepAliveClientMixin {
  bool autoSplit = true;
  int defaultPct = 60;
  bool saved = false;
  bool _advanced = false;
  Timer? _nextTimer;

  static const int _months = 3;
  static const int _day = 5;
  static const int _monthly = 20000;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _nextTimer?.cancel();
    super.dispose();
  }

  void _shiftDefault(int delta) {
    setState(() {
      defaultPct = (defaultPct + delta).clamp(10, 90);
      saved = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return _PhoneFrame(
      child: _DeductionRuleScreen(
        monthly: _monthly,
        monthsLeft: _months,
        day: _day,
        autoSplit: autoSplit,
        defaultPct: defaultPct,
        salaryPct: 100 - defaultPct,
        saved: saved,
        onModeChanged: (v) => setState(() {
          autoSplit = v;
          saved = false;
        }),
        onDefaultMinus: () => _shiftDefault(-10),
        onDefaultPlus: () => _shiftDefault(10),
        onSalaryMinus: () => _shiftDefault(10),
        onSalaryPlus: () => _shiftDefault(-10),
        onSave: () {
          setState(() => saved = true);
          if (!_advanced) {
            _advanced = true;
            _nextTimer?.cancel();
            _nextTimer = Timer(const Duration(milliseconds: 1000), () {
              if (mounted) widget.onComplete();
            });
          }
        },
      ),
    );
  }
}

// Analytics
class _AnaItem {
  final String name;
  final int amount;
  final Color color;
  final IconData icon;

  const _AnaItem(this.name, this.amount, this.color, this.icon);
}

class _DonutPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;
  final double progress;

  _DonutPainter(this.values, this.colors, this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    const double stroke = 16;
    final Rect rect = Offset.zero & size;
    final Rect arcRect = rect.deflate(stroke / 2);
    final double total = values.fold(0.0, (s, v) => s + v);
    if (total <= 0) return;

    double start = -math.pi / 2;
    for (int i = 0; i < values.length; i++) {
      final double full = values[i] / total * 2 * math.pi;
      final double gap = values.length > 1 ? 0.05 : 0;
      final double sweep = math.max(0.0, (full - gap) * progress);
      final Paint p = Paint()
        ..color = colors[i]
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(arcRect, start + gap / 2, sweep, false, p);
      start += full;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.progress != progress || old.values != values;
}

class _AnalyticsDemo extends StatefulWidget {
  const _AnalyticsDemo();

  @override
  State<_AnalyticsDemo> createState() => _AnalyticsDemoState();
}

class _AnalyticsDemoState extends State<_AnalyticsDemo>
    with AutomaticKeepAliveClientMixin {
  bool isIncome = true;
  bool touched = false;
  int cardIdx = 0;
  int periodIdx = 1;

  static const List<String> _cards = ['Default', 'SALARY'];
  static const List<String> _periods = ['Week', 'Month', 'Year'];

  static const List<_AnaItem> incomeItems = [
    _AnaItem(
        'Gift & Grants', 1000, Color(0xFFA2788E), Icons.card_giftcard_rounded),
    _AnaItem('Salary', 1000, Color(0xFF2E7D32), Icons.payments_rounded),
  ];

  static const List<_AnaItem> expenseItems = [
    _AnaItem('Food', 1200, Color(0xFFEB6464), Icons.restaurant_rounded),
    _AnaItem('Shopping', 800, Color(0xFFF5A623), Icons.shopping_bag_rounded),
  ];

  static const List<_AnaItem> salaryIncome = [
    _AnaItem('Salary', 10000, Color(0xFF2E7D32), Icons.payments_rounded),
  ];
  static const List<_AnaItem> salaryExpense = [
    _AnaItem('Bills', 2500, Color(0xFF4DB6AC), Icons.receipt_long_rounded),
    _AnaItem('Travel', 1500, Color(0xFFF5A623), Icons.flight_takeoff_rounded),
  ];

  @override
  bool get wantKeepAlive => true;

  List<_AnaItem> get _income => cardIdx == 0 ? incomeItems : salaryIncome;
  List<_AnaItem> get _expense => cardIdx == 0 ? expenseItems : salaryExpense;
  List<_AnaItem> get items => isIncome ? _income : _expense;

  Widget _pill(String text, VoidCallback onTap, {double w = 100}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: w,
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF30365A)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(text, style: _t(11, weight: FontWeight.w600)),
            const Icon(Icons.keyboard_arrow_down_rounded,
                size: 15, color: Colors.white),
          ],
        ),
      ),
    );
  }

  Widget _tab(String label, int amt, bool active, Color activeColor,
      VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        height: 54,
        decoration: BoxDecoration(
          color: active ? activeColor : _panel,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label,
                style: _t(11, color: active ? Colors.white : Colors.white54)),
            const SizedBox(height: 2),
            Text(_rupee(amt.toDouble()),
                style: _t(14, weight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final List<_AnaItem> list = items;
    final int total = list.fold(0, (s, e) => s + e.amount);
    final int incomeTotal = _income.fold(0, (s, e) => s + e.amount);
    final int expenseTotal = _expense.fold(0, (s, e) => s + e.amount);
    final Color accent = isIncome ? _green : ColorCode.redColor;

    return _PhoneFrame(
      child: Container(
        color: Colors.black,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 20),
          child: Column(
            children: [
              Row(
                children: [
                  const _MockLogo(36),
                  Expanded(
                    child: Center(
                      child: Text('Analytics',
                          style: _t(16, weight: FontWeight.w700)),
                    ),
                  ),
                  _pill(_periods[periodIdx], () {
                    setState(() {
                      periodIdx = (periodIdx + 1) % _periods.length;
                    });
                  }, w: 88),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.credit_card_rounded,
                      size: 16, color: Colors.white54),
                  const SizedBox(width: 8),
                  Text('Select Card', style: _t(12, color: Colors.white54)),
                  const Spacer(),
                  _pill(_cards[cardIdx], () {
                    setState(() {
                      cardIdx = (cardIdx + 1) % _cards.length;
                      touched = true;
                    });
                  }, w: 120),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _tab(
                        'Income', incomeTotal, isIncome, ColorCode.topBlue, () {
                      setState(() {
                        isIncome = true;
                        touched = true;
                      });
                    }),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _Pulse(
                      active: !touched,
                      circle: false,
                      child: _tab('Expense', expenseTotal, !isIncome,
                          ColorCode.redColor, () {
                            setState(() {
                              isIncome = false;
                              touched = true;
                            });
                          }),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _CoachBox(
                touched
                    ? 'Tap Get Started below to register and start using Groot.'
                    : 'Tap Expense to switch the chart',
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: 130,
                height: 130,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    TweenAnimationBuilder<double>(
                      key: ValueKey<String>('$isIncome$cardIdx'),
                      tween: Tween<double>(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 650),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, __) => CustomPaint(
                        size: const Size(130, 130),
                        painter: _DonutPainter(
                          list.map((e) => e.amount.toDouble()).toList(),
                          list.map((e) => e.color).toList(),
                          v,
                        ),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(isIncome ? 'Income' : 'Expense', style: _t(11)),
                        const SizedBox(height: 2),
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(end: total.toDouble()),
                          duration: const Duration(milliseconds: 420),
                          curve: Curves.easeOutCubic,
                          builder: (_, v, __) => Text(_rupee(v),
                              style: _t(14, weight: FontWeight.w800)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 14,
                runSpacing: 6,
                children: [
                  for (final e in list)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: e.color,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(e.name, style: _t(10)),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 10),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                child: Column(
                  key: ValueKey<String>('${isIncome}_$cardIdx'),
                  children: [
                    for (final e in list)
                      Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: e.color.withOpacity(0.18),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(e.icon, size: 16, color: e.color),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Text(e.name,
                                          style: _t(12,
                                              color: Colors.black,
                                              weight: FontWeight.w700)),
                                      const Spacer(),
                                      Text(_rupee(e.amount.toDouble()),
                                          style: _t(12,
                                              color: accent,
                                              weight: FontWeight.w700)),
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: ClipRRect(
                                          borderRadius:
                                          BorderRadius.circular(4),
                                          child: TweenAnimationBuilder<double>(
                                            key: ValueKey<String>(
                                                '${e.name}$isIncome$cardIdx'),
                                            tween: Tween<double>(
                                                begin: 0,
                                                end: e.amount / total),
                                            duration: const Duration(
                                                milliseconds: 520),
                                            curve: Curves.easeOutCubic,
                                            builder: (_, val, __) =>
                                                LinearProgressIndicator(
                                                  value: val,
                                                  minHeight: 6,
                                                  color: e.color,
                                                  backgroundColor:
                                                  const Color(0xFFEDEFF3),
                                                ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text('${(e.amount / total * 100).round()}%',
                                          style: _t(10, color: Colors.black)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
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