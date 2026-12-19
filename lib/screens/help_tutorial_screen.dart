import 'package:flutter/material.dart';

import '../constants/help_tutorials.dart';
import '../services/app_i18n.dart';
import '../theme/app_colors.dart';
import '../widgets/primary_action_button.dart';
import '../widgets/responsive_layout.dart';

class HelpTutorialScreen extends StatefulWidget {
  const HelpTutorialScreen({super.key, required this.tutorial});

  final HelpTutorial tutorial;

  @override
  State<HelpTutorialScreen> createState() => _HelpTutorialScreenState();
}

class _HelpTutorialScreenState extends State<HelpTutorialScreen> {
  int _index = 0;

  HelpTutorial get _tutorial => widget.tutorial;
  HelpTutorialStep get _step => _tutorial.steps[_index];
  bool get _last => _index >= _tutorial.steps.length - 1;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final pad = responsivePagePaddingX(MediaQuery.sizeOf(context).width);
    final total = _tutorial.steps.length;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(
          AppI18n.t(
            context,
            en: _tutorial.titleEn,
            ar: _tutorial.titleAr,
          ),
        ),
      ),
      body: ResponsiveContent(
        child: Padding(
          padding: EdgeInsets.fromLTRB(pad, 8, pad, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                AppI18n.t(
                  context,
                  en: 'Step ${_index + 1} of $total',
                  ar: 'الخطوة ${_index + 1} من $total',
                ),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: (_index + 1) / total,
                  minHeight: 8,
                  backgroundColor: scheme.surfaceContainerHighest,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var i = 0; i < total; i++)
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: i <= _index
                              ? AppColors.primary
                              : scheme.onSurface.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  child: Material(
                    key: ValueKey<int>(_index),
                    color: Theme.of(context).cardColor,
                    elevation: 2,
                    shadowColor: Colors.black.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor:
                                AppColors.primary.withValues(alpha: 0.14),
                            child: Icon(_step.icon, color: AppColors.homeAccent, size: 28),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            AppI18n.t(
                              context,
                              en: _step.titleEn,
                              ar: _step.titleAr,
                            ),
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            AppI18n.t(
                              context,
                              en: _step.bodyEn,
                              ar: _step.bodyAr,
                            ),
                            style: TextStyle(
                              height: 1.45,
                              fontSize: 16,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            AppI18n.t(
                              context,
                              en:
                                  'This is a guide only. It does not save expenses, budgets, bills, or notifications.',
                              ar:
                                  'هذا دليل فقط. لا يحفظ مصروفات أو ميزانيات أو فواتير أو إشعارات.',
                            ),
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _index == 0
                          ? () => Navigator.of(context).pop()
                          : () => setState(() => _index -= 1),
                      child: Text(
                        _index == 0
                            ? AppI18n.t(context, en: 'Back', ar: 'رجوع')
                            : AppI18n.t(context, en: 'Back', ar: 'السابق'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: PrimaryActionButton(
                      label: _last
                          ? AppI18n.t(context, en: 'Finish', ar: 'إنهاء')
                          : AppI18n.t(context, en: 'Next', ar: 'التالي'),
                      onPressed: () {
                        if (_last) {
                          Navigator.of(context).pop();
                          return;
                        }
                        setState(() => _index += 1);
                      },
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
}
