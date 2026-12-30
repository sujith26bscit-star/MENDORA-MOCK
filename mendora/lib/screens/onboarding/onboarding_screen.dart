import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/mendora_provider.dart';
import '../../widgets/common/mendora_logo.dart';
import '../auth/register_screen.dart';
import '../main_shell.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    this.isReplay = false,
  });

  /// When `true`, finishing or skipping pops back instead of replacing root.
  final bool isReplay;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const int _pageCount = 3;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finishOnboarding() async {
    final provider = context.read<MendoraProvider>();
    await provider.completeOnboarding();
    if (!mounted) {
      return;
    }

    if (widget.isReplay) {
      Navigator.of(context).pop();
      return;
    }

    final Widget destination = provider.isRegistered
        ? const MainShell()
        : const RegisterScreen();

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 460),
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

  void _onPrimaryPressed() {
    if (_currentPage < _pageCount - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finishOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isLastPage = _currentPage == _pageCount - 1;

    final pages = [
      const _OnboardingSlide(
        badge: '01 • RECOMMENDATIONS',
        title: 'Smart Repair\nRecommendations',
        description:
            'Get personalized fix suggestions tailored to your focus topics, quick wins, and estimated DIY savings.',
        highlights: ['Tailored feed', 'Time & cost estimates'],
        illustration: _RecommendationsIllustration(),
      ),
      const _OnboardingSlide(
        badge: '02 • GUIDED STEPS',
        title: 'Step-by-Step\nTopic Guidance',
        description:
            'Explore 10 everyday repair topics with safety notes, tool lists, and interactive checklists you can tap off.',
        highlights: ['10 repair topics', 'Built-in safety notes'],
        illustration: _GuidanceIllustration(),
      ),
      const _OnboardingSlide(
        badge: '03 • PROGRESS LOG',
        title: 'Track Every\nCompleted Fix',
        description:
            'Log duration, personal notes, and money saved automatically in your offline Work Log — ready anytime.',
        highlights: ['100% offline SQLite', 'Maintenance history'],
        illustration: _TrackerIllustration(),
      ),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: Stack(
          children: [
            // Soft decorative blue backdrop accents
            Positioned(
              top: -70,
              right: -60,
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.colorScheme.primary.withAlpha(isDark ? 30 : 14),
                ),
              ),
            ),
            Positioned(
              bottom: 90,
              left: -80,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.colorScheme.secondary.withAlpha(
                    isDark ? 26 : 14,
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  // Top bar with compact logo & Skip action
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppConstants.spacingMd,
                      12,
                      AppConstants.spacingMd,
                      4,
                    ),
                    child: Row(
                      children: [
                        const MendoraLogo(
                          size: 34,
                          showShadow: false,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          AppConstants.appName,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const Spacer(),
                        if (!isLastPage)
                          TextButton(
                            onPressed: _finishOnboarding,
                            child: const Text('Skip'),
                          )
                        else if (widget.isReplay)
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Close'),
                          )
                        else
                          const SizedBox(width: 56),
                      ],
                    ),
                  ),

                  // Swipeable 3-screen PageView
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: pages.length,
                      onPageChanged: (index) {
                        setState(() => _currentPage = index);
                      },
                      itemBuilder: (context, index) => pages[index],
                    ),
                  ),

                  // Bottom navigation controls: dots + primary button
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppConstants.spacingLg,
                      8,
                      AppConstants.spacingLg,
                      AppConstants.spacingLg,
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(_pageCount, (index) {
                            final active = index == _currentPage;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 240),
                              curve: Curves.easeOutCubic,
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              height: 8,
                              width: active ? 28 : 8,
                              decoration: BoxDecoration(
                                color: active
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.primary.withAlpha(
                                        isDark ? 65 : 45,
                                      ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 22),
                        FilledButton(
                          onPressed: _onPrimaryPressed,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                isLastPage
                                    ? (widget.isReplay ? 'Done' : 'Get Started')
                                    : 'Next',
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                isLastPage
                                    ? Icons.check_rounded
                                    : Icons.arrow_forward_rounded,
                                size: 20,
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
    );
  }
}

class _OnboardingSlide extends StatelessWidget {
  const _OnboardingSlide({
    required this.badge,
    required this.title,
    required this.description,
    required this.highlights,
    required this.illustration,
  });

  final String badge;
  final String title;
  final String description;
  final List<String> highlights;
  final Widget illustration;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppConstants.spacingLg),
      child: Column(
        children: [
          const SizedBox(height: 16),
          // Framed blue-and-white feature mockup stage
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 270),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [
                        AppColors.primaryContainerDark,
                        AppColors.surfaceDark,
                      ]
                    : [
                        AppColors.primaryContainerLight,
                        const Color(0xFFF0F6FF),
                      ],
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: theme.colorScheme.primary.withAlpha(isDark ? 70 : 38),
              ),
            ),
            child: Center(child: illustration),
          ),
          const SizedBox(height: 28),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              badge,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontSize: 27,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            description,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.textTheme.bodyMedium?.color,
              fontSize: 14.5,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: highlights
                .map(
                  (label) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: theme.colorScheme.outline),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 15,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          label,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

/// Visual 1: Personalized repair recommendation card mockup.
class _RecommendationsIllustration extends StatelessWidget {
  const _RecommendationsIllustration();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: theme.colorScheme.outline),
            boxShadow: isDark ? null : AppColors.cardShadowLight,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withAlpha(22),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.plumbing_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Recommended pick',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Stop a Dripping Faucet',
                          style: theme.textTheme.titleSmall,
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.auto_awesome_rounded,
                    color: AppColors.primary,
                    size: 18,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _MiniPill(
                    label: 'Easy',
                    color: AppColors.success,
                  ),
                  const SizedBox(width: 8),
                  _MiniPill(
                    label: '35 min',
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  _MiniPill(
                    label: '~\$95 saved',
                    color: AppColors.accent,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withAlpha(isDark ? 210 : 230),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: theme.colorScheme.outline),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.bolt_rounded,
                  color: AppColors.accent,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Reset a Tripped GFCI Safely',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                Icon(
                  Icons.bookmark_rounded,
                  size: 17,
                  color: theme.colorScheme.primary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Visual 2: Topic icons + interactive checklist preview.
class _GuidanceIllustration extends StatelessWidget {
  const _GuidanceIllustration();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _TopicTileIcon(icon: Icons.plumbing_rounded, color: Color(0xFF1565C0)),
            SizedBox(width: 10),
            _TopicTileIcon(icon: Icons.bolt_rounded, color: Color(0xFF0284C7)),
            SizedBox(width: 10),
            _TopicTileIcon(icon: Icons.chair_rounded, color: Color(0xFF4338CA)),
            SizedBox(width: 10),
            _TopicTileIcon(icon: Icons.devices_rounded, color: Color(0xFF1D4ED8)),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: theme.colorScheme.outline),
            boxShadow: isDark ? null : AppColors.cardShadowLight,
          ),
          child: const Column(
            children: [
              _MiniCheckRow(
                done: true,
                stepNumber: '1',
                label: 'Shut off water supply valves',
              ),
              SizedBox(height: 10),
              _MiniCheckRow(
                done: false,
                stepNumber: '2',
                label: 'Inspect worn cartridge or washer',
              ),
              SizedBox(height: 10),
              _MiniCheckRow(
                done: false,
                stepNumber: '3',
                label: 'Reassemble and test for leaks',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Visual 3: Blue gradient savings summary + verified completion log.
class _TrackerIllustration extends StatelessWidget {
  const _TrackerIllustration();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            gradient:
                isDark ? AppColors.heroGradientDark : AppColors.heroGradient,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withAlpha(60),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '12 Repairs',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Completed & logged',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFFDBEAFE),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  '\$840 saved',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.colorScheme.outline),
            boxShadow: isDark ? null : AppColors.cardShadowLight,
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.success.withAlpha(24),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.verified_rounded,
                  color: AppColors.success,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Clean Refrigerator Coils',
                      style: theme.textTheme.titleSmall,
                    ),
                    Text(
                      'Today • 25 min • ~\$90 saved',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MiniPill extends StatelessWidget {
  const _MiniPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha(24),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _TopicTileIcon extends StatelessWidget {
  const _TopicTileIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        boxShadow: isDark ? null : AppColors.cardShadowLight,
      ),
      child: Icon(
        icon,
        color: isDark ? const Color(0xFF93C5FD) : color,
        size: 22,
      ),
    );
  }
}

class _MiniCheckRow extends StatelessWidget {
  const _MiniCheckRow({
    required this.done,
    required this.stepNumber,
    required this.label,
  });

  final bool done;
  final String stepNumber;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done
                ? AppColors.success
                : theme.colorScheme.primaryContainer,
          ),
          alignment: Alignment.center,
          child: done
              ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
              : Text(
                  stepNumber,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.primary,
                  ),
                ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: done
                  ? theme.textTheme.bodySmall?.color
                  : theme.colorScheme.onSurface,
              decoration: done ? TextDecoration.lineThrough : null,
              fontWeight: done ? FontWeight.w400 : FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
