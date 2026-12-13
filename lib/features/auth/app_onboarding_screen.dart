import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';

abstract final class AppOnboardingKeys {
  static const complete = 'app_onboarding_complete_v3';
}

class AppOnboardingScreen extends ConsumerStatefulWidget {
  const AppOnboardingScreen({super.key});

  @override
  ConsumerState<AppOnboardingScreen> createState() =>
      _AppOnboardingScreenState();
}

class _AppOnboardingScreenState extends ConsumerState<AppOnboardingScreen> {
  static const _slides = [
    _OnboardingSlideData(
      title: 'Find your perfect PG',
      description: 'Discover comfortable PGs in the locations you care about.',
      illustration: 'assets/branding/tenant_onboarding_discover.png',
    ),
    _OnboardingSlideData(
      title: 'Compare before you choose',
      description:
          'Review rent, sharing, amenities and facilities before deciding.',
      illustration: 'assets/branding/tenant_onboarding_compare.png',
    ),
    _OnboardingSlideData(
      title: 'Stay connected, always',
      description:
          'Connect with PG owners and keep your stay information in one place.',
      illustration: 'assets/branding/tenant_onboarding_connect.png',
    ),
  ];

  final _pageController = PageController();
  int _page = 0;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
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
      final saved = await ref
          .read(sharedPreferencesProvider)
          .setBool(AppOnboardingKeys.complete, true);
      if (!saved) {
        throw StateError('Could not save onboarding progress on this device.');
      }
      if (!mounted) return;
      await Navigator.of(context).pushReplacementNamed('/phone');
    } on Exception catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        actions: [
          if (_page < _slides.length - 1)
            TextButton(
              onPressed: _busy ? null : _finish,
              child: const Text('Skip'),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (value) => setState(() {
                  _page = value;
                  _error = null;
                }),
                itemBuilder: (context, index) {
                  return _OnboardingSlide(
                    key: ValueKey(index),
                    data: _slides[index],
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _slides.length,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: index == _page ? 26 : 8,
                        height: 8,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: index == _page
                              ? AppColors.primary
                              : AppColors.border,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.vacant,
                        ),
                      ),
                    ),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _busy ? null : _next,
                      child: _busy
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _page == _slides.length - 1
                                  ? 'Explore PG'
                                  : 'Next',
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
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ExcludeSemantics(
                  child: Image.asset(
                    data.illustration,
                    key: ValueKey(
                      'app-onboarding-illustration-${data.illustration}',
                    ),
                    height: constraints.maxHeight < 540 ? 220 : 300,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  data.title,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.headlineMedium?.copyWith(fontSize: 26),
                ),
                const SizedBox(height: 10),
                Text(
                  data.description,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
