import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../constants/anomaly_strings.dart';
import '../constants/categories.dart';
import '../models/home_finance_data.dart';
import '../services/app_i18n.dart';
import '../services/finance_repository.dart';
import '../theme/app_colors.dart';
import '../widgets/category_status.dart';
import '../utils/anomaly_detector.dart';
import '../utils/formatters.dart';
import '../utils/spending_anomaly.dart';
import '../widgets/anomaly/anomaly_detection_panel.dart';
import '../widgets/report_widgets.dart';
import '../widgets/responsive_layout.dart';

class SpendingInsightsScreen extends StatefulWidget {
  const SpendingInsightsScreen({super.key, this.repository, this.now});

  final FinanceRepository? repository;
  final DateTime? now;

  @override
  State<SpendingInsightsScreen> createState() => _SpendingInsightsScreenState();
}

class _SpendingInsightsScreenState extends State<SpendingInsightsScreen> {
  bool _overview = false;
  bool _loading = true;
  String _error = '';
  List<AnomalyExpense> _expenses = const [];
  StreamSubscription<HomeFinanceData>? _financeSub;
  SpendingInsightsReport _report = const SpendingInsightsReport(
    status: SpendingInsightStatus.noExpenses,
    thisMonthBaisa: 0,
    lastMonthBaisa: 0,
    categories: [],
    anomalies: [],
  );

  @override
  void initState() {
    super.initState();
    _bind();
  }

  @override
  void dispose() {
    _financeSub?.cancel();
    super.dispose();
  }

  void _applyExpenses(HomeFinanceData data) {
    _report = buildSpendingInsights(
      transactions: data.transactions,
      now: widget.now ?? DateTime.now(),
    );
    _expenses = [
      for (final tx in data.transactions)
        if (tx.kind == TransactionKind.expense && tx.amountBaisa > 0)
          AnomalyExpense(
            id: tx.id,
            at: tx.createdAt,
            amountOmr: tx.amountBaisa / 1000.0,
            category: normalizeExpenseCategoryId(tx.category),
          ),
    ];
    _loading = false;
    _error = '';
  }

  Future<void> _bind() async {
    if (Firebase.apps.isEmpty) {
      setState(() {
        _loading = false;
        _error = AnomalyStrings.signedInRequired;
      });
      return;
    }
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() {
        _loading = false;
        _error = AnomalyStrings.signedInRequired;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final repo = widget.repository ?? FinanceRepository();
      _financeSub?.cancel();
      _financeSub = repo.watch(uid).listen(
        (data) {
          if (!mounted) return;
          setState(() => _applyExpenses(data));
        },
        onError: (_) {
          if (!mounted) return;
          setState(() {
            _loading = false;
            _error = AnomalyStrings.loadError;
          });
        },
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AnomalyStrings.loadError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FinanceSurface.pageBg(context),
      appBar: AppBar(
        backgroundColor: FinanceSurface.pageBg(context),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          children: [
            Text(
              AppI18n.t(context, en: 'Spending Insights', ar: 'رؤى الإنفاق'),
            ),
            Text(
              AppI18n.t(
                context,
                en: 'Smart analysis of your spending behavior',
                ar: 'تحليل ذكي لسلوك إنفاقك',
              ),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: FinanceSurface.muted(context),
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: ResponsiveContent(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: _tab(
                        AnomalyStrings.overview,
                        _overview,
                        () => setState(() => _overview = true),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _tab(
                        AnomalyStrings.anomalyDetection,
                        !_overview,
                        () => setState(() => _overview = false),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(child: _body()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(String label, bool selected, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF1F7A4C) : const Color(0xFFE8EDE9),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? Colors.white : const Color(0xFF4A5A52),
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF27AE60)),
      );
    }
    if (_error.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(_error, textAlign: TextAlign.center),
        ),
      );
    }
    if (!_overview) {
      return AnomalyDetectionPanel(expenses: _expenses);
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
      children: _overviewCards(),
    );
  }

  List<Widget> _overviewCards() {
    final report = _report;
    final vs = report.vsLastMonthPercent;
    final up = vs != null && vs > 0;
    return [
      Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        decoration: FinanceSurface.card(context),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFFE7F6EC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.payments_outlined, color: Color(0xFF1F7A4C)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppI18n.t(
                      context,
                      en: 'Total Spending This Month',
                      ar: 'إجمالي الإنفاق هذا الشهر',
                    ),
                    style: TextStyle(
                      color: FinanceSurface.muted(context),
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatOmr(report.thisMonthBaisa),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            if (vs != null)
              Column(
                children: [
                  Icon(
                    up ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                    color: up ? const Color(0xFFE24B4A) : const Color(0xFF27AE60),
                    size: 18,
                  ),
                  Text(
                    '${vs.abs()}%',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: up ? const Color(0xFFE24B4A) : const Color(0xFF27AE60),
                    ),
                  ),
                  Text(
                    AppI18n.t(
                      context,
                      en: 'vs. Last Month\n(${formatOmr(report.lastMonthBaisa)})',
                      ar: 'مقارنة بالشهر الماضي\n(${formatOmr(report.lastMonthBaisa)})',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10,
                      color: FinanceSurface.muted(context),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      Text(
        AppI18n.t(context, en: 'Spending by Category', ar: 'الإنفاق حسب الفئة'),
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
      ),
      const SizedBox(height: 8),
      if (report.categories.isEmpty)
        Text(
          AppI18n.t(
            context,
            en: 'No expenses recorded this month.',
            ar: 'لا توجد مصروفات مسجّلة هذا الشهر.',
          ),
        )
      else
        for (final row in report.categories) _categoryRow(row),
    ];
  }

  Widget _categoryRow(CategorySpendRow row) {
    final cat = expenseCategoryById(row.categoryId);
    final name = cat?.label(context) ?? row.categoryId;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.circle, size: 10, color: cat?.color ?? AppColors.homeAccent),
              const SizedBox(width: 8),
              Expanded(
                child: CategoryNameLine(
                  name: name,
                  categoryId: row.categoryId,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                formatOmr(row.amountBaisa),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              minHeight: 8,
              value: (row.percent / 100).clamp(0, 1),
              color: cat?.color ?? const Color(0xFF27AE60),
              backgroundColor: const Color(0xFFE8EDE9),
            ),
          ),
        ],
      ),
    );
  }
}
