import 'package:flutter/material.dart';

import '../constants/help_tutorials.dart';
import '../navigation/app_transitions.dart';
import '../services/app_i18n.dart';
import '../theme/app_colors.dart';
import '../widgets/responsive_layout.dart';
import './help_tutorial_screen.dart';

class HelpGuideScreen extends StatelessWidget {
  const HelpGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(
          AppI18n.t(
            context,
            en: 'Help & Tutorials',
            ar: 'المساعدة والشروح',
          ),
        ),
      ),
      body: ResponsiveContent(
        child: ListView(
          padding: EdgeInsets.all(
            responsivePagePaddingX(MediaQuery.sizeOf(context).width),
          ),
          children: [
            Text(
              AppI18n.t(
                context,
                en: 'Interactive tutorials',
                ar: 'شروح تفاعلية',
              ),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              AppI18n.t(
                context,
                en:
                    'Step-by-step guides that match the real buttons in Hostel Student Wallet. They do not create expenses, budgets, bills, or notifications.',
                ar:
                    'شروح خطوة بخطوة تطابق أزرار التطبيق الحقيقية. لا تنشئ مصروفات أو ميزانيات أو فواتير أو إشعارات.',
              ),
              style: TextStyle(color: scheme.onSurfaceVariant, height: 1.35),
            ),
            const SizedBox(height: 16),
            for (final tutorial in helpTutorials) ...[
              _TutorialCard(
                tutorial: tutorial,
                onOpen: () {
                  Navigator.of(context).push(
                    AppTransitions.fadeSlideSheet(
                      HelpTutorialScreen(tutorial: tutorial),
                      routeName: '/help/${tutorial.id}',
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 12),
            Text(
              AppI18n.t(context, en: 'More topics', ar: 'مواضيع إضافية'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            for (final section in _moreTopics) ...[
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(section.icon, color: AppColors.homeAccent),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              AppI18n.t(
                                context,
                                en: section.titleEn,
                                ar: section.titleAr,
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        AppI18n.t(
                          context,
                          en: section.bodyEn,
                          ar: section.bodyAr,
                        ),
                        style: const TextStyle(height: 1.4),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _TutorialCard extends StatelessWidget {
  const _TutorialCard({required this.tutorial, required this.onOpen});

  final HelpTutorial tutorial;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Theme.of(context).cardColor,
      elevation: 2,
      shadowColor: Colors.black.withValues(
        alpha: Theme.of(context).brightness == Brightness.dark ? 0.28 : 0.08,
      ),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.primary.withValues(alpha: 0.14),
                child: Icon(tutorial.icon, color: AppColors.homeAccent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppI18n.t(
                        context,
                        en: tutorial.titleEn,
                        ar: tutorial.titleAr,
                      ),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppI18n.t(
                        context,
                        en: tutorial.summaryEn,
                        ar: tutorial.summaryAr,
                      ),
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

const _moreTopics = <({IconData icon, String titleEn, String titleAr, String bodyEn, String bodyAr})>[
  (
    icon: Icons.savings_outlined,
    titleEn: 'Savings',
    titleAr: 'الادخار',
    bodyEn:
        'Add a saving from the + menu with Add Saving. Savings are their own type and reduce available balance.',
    bodyAr:
        'أضف ادخارًا من قائمة + عبر إضافة ادخار. الادخار نوع مستقل ويُطرح من الرصيد المتاح.',
  ),
  (
    icon: Icons.list_alt_outlined,
    titleEn: 'Transactions',
    titleAr: 'المعاملات',
    bodyEn:
        'The Transactions tab lists income, expenses, and savings. Filter by type and open an item to edit or delete it when wallet rules allow.',
    bodyAr:
        'تبويب المعاملات يعرض الدخل والمصروفات والادخار. صفِّ حسب النوع وافتح عنصرًا للتعديل أو الحذف وفق قواعد المحفظة.',
  ),
  (
    icon: Icons.insights_outlined,
    titleEn: 'Reports',
    titleAr: 'التقارير',
    bodyEn:
        'Reports summarize this month from your real transactions. You can export or print a PDF from that screen.',
    bodyAr:
        'تلخص التقارير هذا الشهر من معاملاتك الحقيقية. يمكنك تصدير أو طباعة PDF من تلك الشاشة.',
  ),
];
