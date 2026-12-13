import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pgpulse/data/models/app_user.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';

class PGPulseSplashScreen extends ConsumerStatefulWidget {
  const PGPulseSplashScreen({super.key, required this.onStartupComplete});

  final ValueChanged<AppUser?> onStartupComplete;

  @override
  ConsumerState<PGPulseSplashScreen> createState() =>
      _PGPulseSplashScreenState();
}

class _PGPulseSplashScreenState extends ConsumerState<PGPulseSplashScreen>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(seconds: 3);
  static const _iconAsset = 'assets/branding/pgpulse_icon.png';
  static const _edgeNavy = Color(0xFF0A1428);
  static const _centerNavy = Color(0xFF14284D);
  static const _cyan = Color(0xFF22B8F0);
  static const _orange = Color(0xFFFF7043);
  static const _wordmarkCyan = Color(0xFF7FE3F0);

  late final AnimationController _controller;
  late final Animation<double> _backgroundFade;
  late final Animation<double> _iconFade;
  late final Animation<double> _iconScale;
  late final Animation<double> _glowFade;
  late final Animation<double> _wordmarkFade;
  late final Animation<Offset> _wordmarkSlide;
  late final Animation<double> _heartbeatScale;
  late final Animation<double> _heartbeatGlow;
  bool _precacheStarted = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _duration);
    _backgroundFade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0, 0.25, curve: Curves.easeOut),
      ),
    );
    _iconFade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.15, 0.5, curve: Curves.easeOutCubic),
      ),
    );
    _iconScale = Tween<double>(begin: 0.85, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.15, 0.5, curve: Curves.easeOutCubic),
      ),
    );
    _glowFade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.3, 0.6, curve: Curves.easeOutCubic),
      ),
    );
    final wordmarkPhase = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.45, 0.7, curve: Curves.easeOutCubic),
    );
    _wordmarkFade = Tween<double>(begin: 0, end: 1).animate(wordmarkPhase);
    _wordmarkSlide = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(wordmarkPhase);

    final heartbeatPhase = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.7, 0.9),
    );
    _heartbeatScale = TweenSequence<double>([
      _heartbeatTween(1, 1.06, Curves.easeOutCubic),
      _heartbeatTween(1.06, 1, Curves.easeInCubic),
      _heartbeatTween(1, 1.03, Curves.easeOutCubic),
      _heartbeatTween(1.03, 1, Curves.easeInCubic),
    ]).animate(heartbeatPhase);
    _heartbeatGlow = TweenSequence<double>([
      _heartbeatTween(1, 1.35, Curves.easeOutCubic),
      _heartbeatTween(1.35, 1, Curves.easeInCubic),
      _heartbeatTween(1, 1.22, Curves.easeOutCubic),
      _heartbeatTween(1.22, 1, Curves.easeInCubic),
    ]).animate(heartbeatPhase);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_finishStartup());
    });
  }

  TweenSequenceItem<double> _heartbeatTween(
    double begin,
    double end,
    Curve curve,
  ) {
    return TweenSequenceItem<double>(
      tween: Tween<double>(
        begin: begin,
        end: end,
      ).chain(CurveTween(curve: curve)),
      weight: 25,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_precacheStarted) return;
    _precacheStarted = true;
    unawaited(precacheImage(const AssetImage(_iconAsset), context));
  }

  Future<void> _finishStartup() async {
    final sessionFuture = Future<AppUser?>.microtask(
      () => ref.read(authProvider),
    );

    try {
      final animationFuture = MediaQuery.of(context).disableAnimations
          ? _showReducedMotionState()
          : _controller.forward().orCancel;
      await Future.wait<void>([
        animationFuture,
        sessionFuture.then<void>((_) {}),
      ]);
    } on TickerCanceled {
      return;
    }

    if (mounted) widget.onStartupComplete(await sessionFuture);
  }

  Future<void> _showReducedMotionState() async {
    _controller.value = 0.9;
    await Future<void>.delayed(const Duration(milliseconds: 800));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _iconLayer(double iconSize) {
    final canvasWidth = iconSize + 100;
    return SizedBox(
      width: canvasWidth,
      height: iconSize,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final scale = _iconScale.value * _heartbeatScale.value;
          final glowStrength = _glowFade.value * _heartbeatGlow.value;
          final radialOpacity = glowStrength.clamp(0.0, 1.0).toDouble();
          final blurredOpacity = (0.55 * glowStrength)
              .clamp(0.0, 1.0)
              .toDouble();

          return Transform.scale(
            scale: scale,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                RepaintBoundary(
                  child: Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: 0,
                        top: iconSize * 0.08,
                        child: Opacity(
                          opacity: radialOpacity,
                          child: _radialGlow(_cyan, iconSize * 0.86),
                        ),
                      ),
                      Positioned(
                        right: 0,
                        top: iconSize * 0.08,
                        child: Opacity(
                          opacity: radialOpacity,
                          child: _radialGlow(_orange, iconSize * 0.86),
                        ),
                      ),
                      Opacity(
                        opacity: blurredOpacity,
                        child: ImageFiltered(
                          imageFilter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                          child: Image.asset(
                            _iconAsset,
                            width: iconSize,
                            height: iconSize,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.high,
                            excludeFromSemantics: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                FadeTransition(
                  opacity: _iconFade,
                  child: Image.asset(
                    _iconAsset,
                    key: const ValueKey('pgpulse-splash-icon'),
                    width: iconSize,
                    height: iconSize,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                    excludeFromSemantics: true,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _radialGlow(Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withValues(alpha: 0.18), color.withValues(alpha: 0)],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shortestSide = MediaQuery.sizeOf(context).shortestSide;
    final iconSize = math.min(340.0, math.max(180.0, shortestSide * 0.62));

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: _edgeNavy,
        body: Stack(
          fit: StackFit.expand,
          children: [
            FadeTransition(
              opacity: _backgroundFade,
              child: DecoratedBox(
                key: const ValueKey('pgpulse-splash-background'),
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0, -0.22),
                    radius: 1.15,
                    colors: [_centerNavy, _edgeNavy],
                  ),
                ),
                child: const SizedBox.expand(),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final contentWidth = math.max(iconSize + 100, 320.0);
                  final contentHeight = iconSize + 28 + 72;

                  return Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth,
                        maxHeight: constraints.maxHeight,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SizedBox(
                          width: contentWidth,
                          height: contentHeight,
                          child: Align(
                            alignment: const Alignment(0, -0.06),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _iconLayer(iconSize),
                                const SizedBox(height: 28),
                                FadeTransition(
                                  opacity: _wordmarkFade,
                                  child: SlideTransition(
                                    position: _wordmarkSlide,
                                    child: _wordmark(),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _wordmark() {
    final baseStyle = GoogleFonts.poppins(
      fontSize: 48,
      letterSpacing: -0.5,
      shadows: const [Shadow(color: Color(0x597FE3F0), blurRadius: 12)],
    );

    return Text.rich(
      key: const ValueKey('pgpulse-splash-wordmark'),
      TextSpan(
        children: [
          TextSpan(
            text: 'PG',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          TextSpan(
            text: 'Pulse',
            style: const TextStyle(
              color: _wordmarkCyan,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
      maxLines: 1,
      softWrap: false,
      style: baseStyle,
    );
  }
}
