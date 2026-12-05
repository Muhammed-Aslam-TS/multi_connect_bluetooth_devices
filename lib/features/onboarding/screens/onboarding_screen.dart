import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../shared/widgets/glass_card.dart';
import '../../../shared/widgets/speaker_illustration.dart';
import '../providers/onboarding_provider.dart';

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.title,
    required this.subtitle,
    required this.highlight,
    required this.formFactor,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final String highlight;
  final SpeakerFormFactor formFactor;
  final IconData icon;
}

/// Walkthrough introducing discovery, multi-speaker management, and audio controls.
/// Bluetooth permissions are requested only when the user initiates scanning.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const List<_OnboardingSlide> _slides = [
    _OnboardingSlide(
      title: 'Discover Nearby Speakers',
      subtitle:
          'Scan for BLE audio peripherals and inspect paired Bluetooth audio devices with live signal strength.',
      highlight: 'Permissions are requested only when you begin scanning.',
      formFactor: SpeakerFormFactor.portable,
      icon: Icons.radar_rounded,
    ),
    _OnboardingSlide(
      title: 'Connect Compatible Hardware',
      subtitle:
          'Inspect real GATT services, battery levels, firmware revisions, and active Classic A2DP audio routes.',
      highlight: 'Protocol-aware drivers prevent guesswork or simulated status.',
      formFactor: SpeakerFormFactor.studio,
      icon: Icons.bluetooth_connected_rounded,
    ),
    _OnboardingSlide(
      title: 'Manage Multiple Speakers',
      subtitle:
          'Organize speakers into room or Party groups, manage independent controls, and monitor real sync support.',
      highlight: 'Honest reporting for LE Audio / Auracast and single-sink A2DP.',
      formFactor: SpeakerFormFactor.partyTower,
      icon: Icons.speaker_group_rounded,
    ),
    _OnboardingSlide(
      title: 'Precision Audio Control',
      subtitle:
          'Adjust system output volume, media transport, and hardware EQ bands wherever supported by your device.',
      highlight: 'Built for Android AudioManager & iOS AVAudioSession.',
      formFactor: SpeakerFormFactor.soundbar,
      icon: Icons.graphic_eq_rounded,
    ),
  ];

  Future<void> _finishOnboarding() async {
    await ref.read(onboardingCompleteProvider.notifier).markComplete();
    if (!mounted) return;
    context.go('/dashboard');
  }

  void _nextPage() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finishOnboarding();
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _currentPage == _slides.length - 1;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.surround_sound_rounded,
                        color: AppColors.primaryCyan,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'SonicSync',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: _finishOnboarding,
                    child: const Text(
                      'Skip',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) {
                  final slide = _slides[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 184,
                          height: 184,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                AppColors.primaryCyan.withValues(alpha: 0.16),
                                AppColors.secondaryPurple.withValues(alpha: 0.06),
                                Colors.transparent,
                              ],
                            ),
                          ),
                          child: Center(
                            child: SpeakerIllustration(
                              formFactor: slide.formFactor,
                              size: 120,
                              isConnected: true,
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryCyan.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: AppColors.primaryCyan.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                slide.icon,
                                size: 15,
                                color: AppColors.primaryCyan,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Step ${index + 1} of ${_slides.length}',
                                style: const TextStyle(
                                  color: AppColors.primaryCyan,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          slide.title,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          slide.subtitle,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                        ),
                        const SizedBox(height: 22),
                        GlassCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.verified_user_outlined,
                                color: AppColors.secondaryPurple,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  slide.highlight,
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: List.generate(_slides.length, (i) {
                      final active = i == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        margin: const EdgeInsets.only(right: 8),
                        width: active ? 26 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.primaryCyan
                              : AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      );
                    }),
                  ),
                  ElevatedButton.icon(
                    onPressed: _nextPage,
                    icon: Icon(
                      isLast ? Icons.arrow_forward_rounded : Icons.chevron_right_rounded,
                    ),
                    label: Text(isLast ? 'Enter SonicSync' : 'Continue'),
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
