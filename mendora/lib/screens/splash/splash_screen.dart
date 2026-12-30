import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/mendora_provider.dart';
import '../../widgets/common/mendora_logo.dart';
import '../main_shell.dart';
import '../onboarding/onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    this.minDisplayDuration = const Duration(milliseconds: 2200),
  });

  final Duration minDisplayDuration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _introController;
  late final AnimationController _ambientController;

  late final Animation<double> _logoScale;
  late final Animation<double> _logoFade;
  late final Animation<double> _ringsProgress;
  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _taglineFade;
  late final Animation<Offset> _taglineSlide;
  late final Animation<double> _progressFill;

  MendoraProvider? _provider;
  bool _animationDone = false;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: widget.minDisplayDuration,
    );

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();

    _logoScale = Tween<double>(begin: 0.62, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.42, curve: Curves.easeOutBack),
      ),
    );

    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.24, curve: Curves.easeOut),
      ),
    );

    _ringsProgress = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.08, 0.65, curve: Curves.easeOutCubic),
      ),
    );

    _titleFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.28, 0.56, curve: Curves.easeOut),
      ),
    );

    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.35),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.28, 0.58, curve: Curves.easeOutCubic),
      ),
    );

    _taglineFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.45, 0.72, curve: Curves.easeOut),
      ),
    );

    _taglineSlide = Tween<Offset>(
      begin: const Offset(0, 0.35),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.45, 0.74, curve: Curves.easeOutCubic),
      ),
    );

    _progressFill = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.22, 0.96, curve: Curves.easeInOutCubic),
      ),
    );

    _introController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _animationDone = true;
        _tryNavigate();
      }
    });

    _introController.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = context.read<MendoraProvider>();
    if (_provider != provider) {
      _provider?.removeListener(_onProviderChanged);
      _provider = provider;
      _provider!.addListener(_onProviderChanged);
    }
  }

  void _onProviderChanged() {
    _tryNavigate();
  }

  void _tryNavigate() {
    if (!mounted || _navigated || !_animationDone) {
      return;
    }
    final provider = _provider;
    if (provider != null && provider.isLoading) {
      return;
    }

    _navigated = true;
    final Widget destination = (provider != null && provider.hasSeenOnboarding)
        ? const MainShell()
        : const OnboardingScreen();

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 520),
        pageBuilder: (_, __, ___) => destination,
        transitionsBuilder: (_, animation, __, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.98, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _provider?.removeListener(_onProviderChanged);
    _introController.dispose();
    _ambientController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient:
                isDark ? AppColors.heroGradientDark : AppColors.heroGradient,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Ambient drifting blueprint rings & subtle dot accents
              // Isolated in a RepaintBoundary so backdrop frames never repaint text/logo.
              RepaintBoundary(
                child: AnimatedBuilder(
                  animation: Listenable.merge([
                    _ringsProgress,
                    _ambientController,
                  ]),
                  builder: (context, _) {
                    return CustomPaint(
                      size: Size.infinite,
                      painter: _SplashBackdropPainter(
                        expandProgress: _ringsProgress.value,
                        ambientPhase: _ambientController.value,
                      ),
                    );
                  },
                ),
              ),

              // Center brand lockup: Logo + wordmark + tagline
              SafeArea(
                child: Column(
                  children: [
                    const Spacer(flex: 3),
                    FadeTransition(
                      opacity: _logoFade,
                      child: ScaleTransition(
                        scale: _logoScale,
                        child: AnimatedBuilder(
                          animation: _ambientController,
                          builder: (context, child) {
                            final glow = 0.5 +
                                0.5 *
                                    math.sin(
                                      _ambientController.value * math.pi * 2,
                                    );
                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withAlpha(
                                  (18 + glow * 16).round(),
                                ),
                                border: Border.all(
                                  color: Colors.white.withAlpha(
                                    (40 + glow * 28).round(),
                                  ),
                                  width: 1.5,
                                ),
                              ),
                              child: child,
                            );
                          },
                          child: const MendoraLogo(
                            size: 98,
                            inverted: true,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    FadeTransition(
                      opacity: _titleFade,
                      child: SlideTransition(
                        position: _titleSlide,
                        child: const Text(
                          AppConstants.appName,
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.4,
                            color: Colors.white,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    FadeTransition(
                      opacity: _taglineFade,
                      child: SlideTransition(
                        position: _taglineSlide,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 36),
                          child: Text(
                            AppConstants.appTagline,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.2,
                              color: Colors.white.withAlpha(220),
                              height: 1.35,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const Spacer(flex: 3),

                    // Sleek bottom loading pill
                    FadeTransition(
                      opacity: _taglineFade,
                      child: Column(
                        children: [
                          SizedBox(
                            width: 164,
                            child: AnimatedBuilder(
                              animation: _progressFill,
                              builder: (context, _) {
                                return ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: LinearProgressIndicator(
                                    value: _progressFill.value,
                                    minHeight: 4,
                                    backgroundColor: Colors.white.withAlpha(55),
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Preparing your repair toolkit',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withAlpha(185),
                              letterSpacing: 0.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 36),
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

class _SplashBackdropPainter extends CustomPainter {
  const _SplashBackdropPainter({
    required this.expandProgress,
    required this.ambientPhase,
  });

  final double expandProgress;
  final double ambientPhase;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.43);
    final maxRadius = size.shortestSide * 0.72;

    // Soft top-right decorative disc
    final topDiscPaint = Paint()
      ..color = Colors.white.withAlpha(16)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(
        size.width * 0.92,
        size.height * 0.08 + math.sin(ambientPhase * math.pi * 2) * 8,
      ),
      size.shortestSide * 0.34,
      topDiscPaint,
    );

    // Soft bottom-left decorative disc
    canvas.drawCircle(
      Offset(
        size.width * 0.06,
        size.height * 0.90 - math.sin(ambientPhase * math.pi * 2) * 8,
      ),
      size.shortestSide * 0.30,
      Paint()
        ..color = Colors.white.withAlpha(12)
        ..style = PaintingStyle.fill,
    );

    // Expanding concentric blueprint rings behind logo
    const ringFractions = [0.42, 0.68, 0.96];
    for (var i = 0; i < ringFractions.length; i++) {
      final radius = maxRadius * ringFractions[i] * (0.55 + 0.45 * expandProgress);
      final alpha = ((36 - i * 9) * expandProgress).clamp(0, 40).round();
      final ringPaint = Paint()
        ..color = Colors.white.withAlpha(alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25;
      canvas.drawCircle(center, radius, ringPaint);
    }

    // Rotating subtle engineering arc highlight
    final sweepPaint = Paint()
      ..color = Colors.white.withAlpha((65 * expandProgress).round())
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final startAngle = ambientPhase * math.pi * 2;
    canvas.drawArc(
      Rect.fromCircle(
        center: center,
        radius: maxRadius * 0.42 * (0.55 + 0.45 * expandProgress),
      ),
      startAngle,
      math.pi * 0.32,
      false,
      sweepPaint,
    );

    // Crisp opposite rotating arc
    canvas.drawArc(
      Rect.fromCircle(
        center: center,
        radius: maxRadius * 0.68 * (0.55 + 0.45 * expandProgress),
      ),
      -startAngle + math.pi * 0.6,
      math.pi * 0.22,
      false,
      sweepPaint..color = Colors.white.withAlpha((40 * expandProgress).round()),
    );
  }

  @override
  bool shouldRepaint(covariant _SplashBackdropPainter oldDelegate) {
    return oldDelegate.expandProgress != expandProgress ||
        oldDelegate.ambientPhase != ambientPhase;
  }
}
