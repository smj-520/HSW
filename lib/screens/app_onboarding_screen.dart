import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../widgets/bilingual_caption.dart';
import '../widgets/responsive_layout.dart';

class AppOnboardingScreen extends StatefulWidget {
  const AppOnboardingScreen({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<AppOnboardingScreen> createState() => _AppOnboardingScreenState();
}

class _AppOnboardingScreenState extends State<AppOnboardingScreen> {
  final _controller = PageController();
  int _index = 0;

  List<_OnboardingPage> _pages() {
    return const [
      _OnboardingPage(
        titleEn: 'Welcome to Hostel Student Wallet!',
        titleAr: 'مرحبًا بك في محفظة الطالب السكني!',
        bodyEn: 'Manage your money easily and keep your finances organized.',
        bodyAr: 'أدر أموالك بسهولة وحافظ على تنظيم وضعك المالي.',
        art: _OnboardingHero(
          asset: 'assets/branding/onboarding_welcome.png',
          labelEn: 'Hostel Student Wallet logo on a phone with gold coins',
          labelAr: 'شعار محفظة الطالب السكني على هاتف مع عملات ذهبية',
        ),
      ),
      _OnboardingPage(
        titleEn: 'Track Your Money',
        titleAr: 'تابع أموالك',
        bodyEn: 'Easily record and monitor your income and expenses in one place.',
        bodyAr: 'سجّل دخلك ومصروفاتك وتابعها بسهولة في مكان واحد.',
        art: _OnboardingHero(
          asset: 'assets/branding/onboarding_track.jpg',
          labelEn: 'Phone showing income and expense totals with the wallet logo',
          labelAr: 'هاتف يعرض الدخل والمصروف مع شعار المحفظة',
        ),
      ),
      _OnboardingPage(
        titleEn: 'Manage Your Budget',
        titleAr: 'أدِر ميزانيتك',
        bodyEn: 'Set your budgets, manage your savings, and keep track of your bills.',
        bodyAr: 'حدد ميزانياتك، وأدر مدخراتك، وتابع فواتيرك.',
        art: _OnboardingHero(
          asset: 'assets/branding/onboarding_budget.png',
          labelEn:
              'Wallet logo with piggy bank, budget chart, calendar and bill reminder',
          labelAr: 'شعار المحفظة مع حصالة ومخطط ميزانية وتقويم وتذكير فاتورة',
        ),
      ),
    ];
  }

  void _next(int last) {
    if (_index >= last) {
      widget.onFinished();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = _pages();
    final last = pages.length - 1;
    final scheme = Theme.of(context).colorScheme;
    final w = MediaQuery.sizeOf(context).width;
    final pad = responsivePagePaddingX(w);
    final tablet = MediaQuery.sizeOf(context).shortestSide >= 600;
    final maxW = tablet
        ? w.clamp(280.0, 720.0)
        : responsiveFormMaxWidth(w).clamp(280.0, 560.0);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxW),
            child: Padding(
              padding: EdgeInsets.fromLTRB(pad, 8, pad, 16),
              child: Column(
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: _index == last
                        ? const SizedBox(height: 48)
                        : TextButton(
                            onPressed: widget.onFinished,
                            child: BilingualCaption(
                              english: 'Skip',
                              arabic: 'تخطي',
                              gap: 0,
                              englishStyle: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: scheme.primary,
                              ),
                            ),
                          ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _controller,
                      itemCount: pages.length,
                      onPageChanged: (i) => setState(() => _index = i),
                      itemBuilder: (context, i) {
                        final page = pages[i];
                        return AnimatedSwitcher(
                          duration: const Duration(milliseconds: 280),
                          child: Column(
                            key: ValueKey<int>(i),
                            children: [
                              Expanded(
                                flex: 6,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 4,
                                  ),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? const Color(0xFF1B3D2F)
                                          : const Color(0xFFEFFAF3),
                                      borderRadius: BorderRadius.circular(28),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.primary.withValues(
                                            alpha: 0.12,
                                          ),
                                          blurRadius: 22,
                                          offset: const Offset(0, 10),
                                        ),
                                      ],
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(28),
                                      child: page.art,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Expanded(
                                flex: 4,
                                child: SingleChildScrollView(
                                  child: Column(
                                    children: [
                                      BilingualCaption(
                                        english: page.titleEn,
                                        arabic: page.titleAr,
                                        englishStyle: Theme.of(context)
                                            .textTheme
                                            .headlineSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                              color: scheme.onSurface,
                                              height: 1.25,
                                            ),
                                      ),
                                      const SizedBox(height: 10),
                                      BilingualCaption(
                                        english: page.bodyEn,
                                        arabic: page.bodyAr,
                                        englishStyle: Theme.of(context)
                                            .textTheme
                                            .bodyLarge
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                              height: 1.4,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < pages.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          height: 8,
                          width: i == _index ? 22 : 8,
                          decoration: BoxDecoration(
                            color: i == _index
                                ? AppColors.primary
                                : scheme.onSurface.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => _next(last),
                      child: BilingualCaption(
                        gap: 0,
                        english: _index == last ? 'Get Started' : 'Next',
                        arabic: _index == last ? 'ابدأ الآن' : 'التالي',
                        englishStyle: const TextStyle(fontWeight: FontWeight.w800),
                      ),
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
}

class _OnboardingPage {
  const _OnboardingPage({
    required this.titleEn,
    required this.titleAr,
    required this.bodyEn,
    required this.bodyAr,
    required this.art,
  });

  final String titleEn;
  final String titleAr;
  final String bodyEn;
  final String bodyAr;
  final Widget art;
}

class _OnboardingHero extends StatelessWidget {
  const _OnboardingHero({
    required this.asset,
    required this.labelEn,
    required this.labelAr,
  });

  final String asset;
  final String labelEn;
  final String labelAr;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      fit: BoxFit.contain,
      alignment: Alignment.center,
      filterQuality: FilterQuality.high,
      semanticLabel: '$labelEn. $labelAr',
    );
  }
}
