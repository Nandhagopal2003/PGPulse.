import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/features/tenant/tenant_experience.dart';
import 'package:pgpulse/features/tenant/tenant_profile_setup_page.dart';

class TenantOnboardingFlow extends ConsumerStatefulWidget {
  const TenantOnboardingFlow({super.key, required this.startWithProfile});

  final bool startWithProfile;

  @override
  ConsumerState<TenantOnboardingFlow> createState() =>
      _TenantOnboardingFlowState();
}

class _TenantOnboardingFlowState extends ConsumerState<TenantOnboardingFlow> {
  static const _slides = [
    _OnboardingSlideData(
      title: 'Discover your perfect PG',
      description:
          'Find comfortable PG accommodation in your preferred location.',
      illustration: 'assets/branding/tenant_onboarding_discover.png',
    ),
    _OnboardingSlideData(
      title: 'Compare before you choose',
      description:
          'Compare rent, room sharing, amenities, facilities and location.',
      illustration: 'assets/branding/tenant_onboarding_compare.png',
    ),
    _OnboardingSlideData(
      title: 'Your next stay starts here',
      description:
          'Connect with PG owners, send enquiries and request visits with ease.',
      illustration: 'assets/branding/tenant_onboarding_connect.png',
    ),
  ];

  final _pageController = PageController();
  int _page = 0;
  late bool _showProfile = widget.startWithProfile;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _back() {
    if (_page > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    } else {
      setState(() {
        _showProfile = true;
        _error = null;
      });
    }
  }

  Future<void> _next() async {
    if (_page < _slides.length - 1) {
      await _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    await _finish();
  }

  Future<void> _finish() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(tenantExperienceProvider.notifier).completeOnboarding();
    } on Exception catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_showProfile) {
      return TenantProfileSetupPage(
        firstRun: true,
        onSaved: () {
          if (mounted) setState(() => _showProfile = false);
        },
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        leading: IconButton(
          tooltip: _page == 0 ? 'Edit profile' : 'Previous step',
          onPressed: _back,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.home_work_rounded, color: AppColors.primary, size: 20),
            SizedBox(width: 8),
            Text('PGPulse'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => setState(() => _showProfile = true),
            child: const Text('Edit profile'),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
              child: TenantFlowProgress(currentStep: _page + 2),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (value) => setState(() {
                  _page = value;
                  _error = null;
                }),
                itemBuilder: (context, index) {
                  final item = _slides[index];
                  return _OnboardingSlide(key: ValueKey(index), data: item);
                },
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: AppColors.vacant),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _busy ? null : _next,
                      child: _busy
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _page == _slides.length - 1
                                  ? 'Explore PGs'
                                  : 'Next',
                            ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: _busy ? null : _finish,
                      child: const Text('Skip'),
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

class _OnboardingSlideData {
  const _OnboardingSlideData({
    required this.title,
    required this.description,
    required this.illustration,
  });

  final String title;
  final String description;
  final String illustration;
}

class _OnboardingSlide extends StatelessWidget {
  const _OnboardingSlide({super.key, required this.data});

  final _OnboardingSlideData data;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            children: [
              Text(
                data.title,
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.headlineMedium?.copyWith(fontSize: 24),
              ),
              const SizedBox(height: 10),
              Text(
                data.description,
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
              ),
              const SizedBox(height: 28),
              ExcludeSemantics(
                child: Image.asset(
                  data.illustration,
                  key: ValueKey('onboarding-illustration-${data.illustration}'),
                  width: double.infinity,
                  height: 280,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
