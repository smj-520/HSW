import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../constants/categories.dart';
import '../core/finance_calculator.dart';
import '../models/budget_models.dart';
import '../models/home_finance_data.dart';
import '../services/app_i18n.dart';
import '../utils/finance_math.dart';
import '../utils/formatters.dart';
import 'add_expense_sheet.dart';
import 'category_status.dart';
import 'sunburst_layout.dart';

class ExpenseWheel extends StatelessWidget {
  const ExpenseWheel({
    super.key,
    required this.transactions,
    required this.month,
    required this.selectedId,
    required this.onSelect,
    required this.onAddExpense,
    this.budgets = const {},
    this.onSetBudget,
  });

  final List<FinanceTransaction> transactions;
  final DateTime month;
  final String? selectedId;
  final ValueChanged<String?> onSelect;
  final Future<void> Function({
    required ExpenseCategory category,
    required int amountBaisa,
    required String note,
    required DateTime date,
  }) onAddExpense;
  final Map<String, int> budgets;
  final Future<void> Function(ExpenseCategory category)? onSetBudget;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenW = MediaQuery.sizeOf(context).width;
        final maxW = constraints.maxWidth;
        final w = (maxW.isFinite && maxW > 0 ? maxW : screenW).clamp(280.0, 520.0);
        return Center(
          child: SizedBox(
            width: w,
            height: w,
            child: _WheelBoard(
              width: w,
              height: w,
              transactions: transactions,
              month: month,
              selectedId: selectedId,
              onSelect: onSelect,
              onAddExpense: onAddExpense,
              budgets: budgets,
              onSetBudget: onSetBudget,
            ),
          ),
        );
      },
    );
  }
}

class _WheelBoard extends StatefulWidget {
  const _WheelBoard({
    required this.width,
    required this.height,
    required this.transactions,
    required this.month,
    required this.selectedId,
    required this.onSelect,
    required this.onAddExpense,
    required this.budgets,
    this.onSetBudget,
  });

  final double width;
  final double height;
  final List<FinanceTransaction> transactions;
  final DateTime month;
  final String? selectedId;
  final ValueChanged<String?> onSelect;
  final Future<void> Function({
    required ExpenseCategory category,
    required int amountBaisa,
    required String note,
    required DateTime date,
  }) onAddExpense;
  final Map<String, int> budgets;
  final Future<void> Function(ExpenseCategory category)? onSetBudget;

  @override
  State<_WheelBoard> createState() => _WheelBoardState();
}

class _WheelBoardState extends State<_WheelBoard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrance;
  String _ids = '';

  @override
  void initState() {
    super.initState();
    final n = expenseCategories.length;
    _entrance = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 600 + n * 30),
    )..forward();
    _ids = expenseCategories.map((c) => c.id).join(',');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncCatalog();
  }

  @override
  void didUpdateWidget(covariant _WheelBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncCatalog();
  }

  void _syncCatalog() {
    final ids = expenseCategories.map((c) => c.id).join(',');
    if (ids == _ids) return;
    _ids = ids;
    final n = expenseCategories.length;
    _entrance.duration = Duration(milliseconds: 600 + n * 30);
    _entrance.forward(from: 0);
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  FinanceCalculator get _calc =>
      FinanceCalculator.fromFinance(widget.transactions);

  Map<String, int> get _spend {
    final spend = _calc.categorySpend(widget.month);
    return {
      for (final cat in expenseCategories) cat.id: spend[cat.id] ?? 0,
    };
  }

  Future<void> _openSheet(BuildContext context, ExpenseCategory cat) async {
    if (isCategoryUnavailable(cat.id)) {
      showCategoryUnavailableMessage(context);
      return;
    }
    widget.onSelect(cat.id);
    final result = await showAddExpenseSheet(
      context: context,
      category: cat,
      initialDate: DateTime.now(),
      availableBaisa: _calc.availableBalance,
    );
    if (result == null) return;
    await widget.onAddExpense(
      category: cat,
      amountBaisa: result.amountBaisa,
      note: result.note,
      date: result.date,
    );
  }

  List<double> _progressFor(int n) {
    if (n <= 0) return const [];
    final totalMs = 600.0 + n * 30;
    final elapsed = _entrance.value * totalMs;
    return [
      for (var i = 0; i < n; i++)
        Curves.decelerate.transform(
          ((elapsed - i * 30) / 600).clamp(0.0, 1.0),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final spend = _spend;
    final calc = _calc;
    final totals = PeriodTotals(
      income: calc.monthlyIncome(widget.month),
      expense: calc.monthlyExpense(widget.month),
      saving: calc.monthlySaving(widget.month),
    );
    int budgetFor(String id) {
      final direct = widget.budgets[id] ?? 0;
      if (direct > 0) return direct;
      var sum = 0;
      for (final entry in widget.budgets.entries) {
        if (normalizeExpenseCategoryId(entry.key) == id) {
          sum += entry.value;
        }
      }
      return sum;
    }

    final cats = expenseCategories;
    final budgetByCat = <String, int>{
      for (final cat in cats) cat.id: budgetFor(cat.id),
    };
    final totalExpense = [for (final cat in cats) spend[cat.id] ?? 0]
        .fold<int>(0, (sum, n) => sum + n);
    final hasSlices = totalExpense > 0 || totals.income > 0;
    final usage = <String, int?>{};
    final usageColor = <String, Color?>{};
    for (final cat in cats) {
      final pct = budgetUsagePercent(
        spentBaisa: spend[cat.id] ?? 0,
        budgetBaisa: budgetByCat[cat.id] ?? 0,
      );
      usage[cat.id] = pct;
      usageColor[cat.id] = pct == null ? null : budgetUsageColor(pct);
    }

    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: TweenAnimationBuilder<double>(
          key: ValueKey(
            '${widget.month.year}-${widget.month.month}-$totalExpense',
          ),
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOutCubic,
          builder: (context, reveal, _) {
            return AnimatedBuilder(
              animation: _entrance,
              builder: (context, _) {
                final slots = computeSunburstSlots(
                  size: Size(widget.width, widget.height),
                  count: cats.length,
                );
                final progress = _progressFor(cats.length);
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: SunburstRayPainter(
                          slots: slots,
                          categories: cats,
                          progress: progress,
                          guideColor: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.10),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: LayoutBuilder(
                        builder: (context, box) {
                          return GestureDetector(
                            onTap: () {
                              if (widget.selectedId != null) {
                                widget.onSelect(null);
                              }
                            },
                            child: SizedBox.expand(
                              child: CustomPaint(
                                painter: _DonutPainter(
                                  spend: spend,
                                  budgets: budgetByCat,
                                  selectedId: widget.selectedId,
                                  reveal: reveal.clamp(0.2, 1.0),
                                  donutRadius: slots.donutRadius,
                                  donutStroke: slots.donutStroke,
                                  trackColor: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withValues(alpha: 0.10),
                                  monthExpense: totals.expense,
                                  monthIncome: totals.income,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Align(
                      alignment: Alignment.center,
                      child: GestureDetector(
                        onTap: () {
                          if (widget.selectedId != null) {
                            widget.onSelect(null);
                          }
                        },
                        child: SizedBox(
                          width: (slots.donutRadius - slots.donutStroke / 2) * 1.85,
                          height: (slots.donutRadius - slots.donutStroke / 2) * 1.85,
                          child: FittedBox(
                            child: _CenterLabel(
                              selectedId: widget.selectedId,
                              spend: spend,
                              budgets: budgetByCat,
                              income: totals.income,
                              expense: totals.expense,
                              hasSlices: hasSlices,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: SunburstCategoryLayer(
                        categories: cats,
                        slots: slots,
                        progress: progress,
                        selectedId: widget.selectedId,
                        percents: usage,
                        badgeColors: usageColor,
                        onTap: (cat) => _openSheet(context, cat),
                        onLongPress: widget.onSetBudget,
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _CenterLabel extends StatelessWidget {
  const _CenterLabel({
    required this.selectedId,
    required this.spend,
    required this.budgets,
    required this.income,
    required this.expense,
    required this.hasSlices,
  });

  final String? selectedId;
  final Map<String, int> spend;
  final Map<String, int> budgets;
  final int income;
  final int expense;
  final bool hasSlices;

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final selected = expenseCategoryById(selectedId);
    if (selected != null) {
      final amount = spend[selected.id] ?? 0;
      final budget = budgets[selected.id] ?? 0;
      final left = budget - amount;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            selected.label(context),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: muted,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            formatOmr(amount),
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: onSurface,
              height: 1.05,
            ),
          ),
          if (budget > 0) ...[
            Text(
              AppI18n.t(
                context,
                en: 'of ${formatOmr(budget)} OMR',
                ar: 'من ${formatOmr(budget)} ر.ع',
              ),
              style: TextStyle(fontSize: 12, color: muted),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: left >= 0
                    ? const Color(0xFFE0A100)
                    : const Color(0xFFE24B4A),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                left >= 0
                    ? AppI18n.t(
                        context,
                        en: '${formatOmr(left)} left',
                        ar: 'متبقي ${formatOmr(left)}',
                      )
                    : AppI18n.t(
                        context,
                        en: '${formatOmr(-left)} over',
                        ar: 'تجاوز ${formatOmr(-left)}',
                      ),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ],
      );
    }
    if (!hasSlices) {
      return Text(
        AppI18n.t(context, en: 'No expenses yet', ar: 'لا توجد مصاريف'),
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 12, color: muted),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          AppI18n.t(context, en: 'This month', ar: 'هذا الشهر'),
          style: TextStyle(fontSize: 13, color: muted),
        ),
        const SizedBox(height: 2),
        Text(
          formatOmr(expense),
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: onSurface,
            height: 1.05,
          ),
        ),
        Text(
          AppI18n.t(
            context,
            en: 'of ${formatOmr(income)} OMR',
            ar: 'من ${formatOmr(income)} ر.ع',
          ),
          style: TextStyle(fontSize: 12, color: muted),
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({
    required this.spend,
    required this.budgets,
    required this.selectedId,
    required this.reveal,
    required this.donutRadius,
    required this.donutStroke,
    required this.trackColor,
    required this.monthExpense,
    required this.monthIncome,
  });

  final Map<String, int> spend;
  final Map<String, int> budgets;
  final String? selectedId;
  final double reveal;
  final double donutRadius;
  final double donutStroke;
  final Color trackColor;
  final int monthExpense;
  final int monthIncome;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width < 8 || size.height < 8) return;
    final c = Offset(size.width / 2, size.height / 2);
    final r = donutRadius;
    final stroke = donutStroke;
    final rect = Rect.fromCircle(center: c, radius: r);

    canvas.drawCircle(
      c,
      r,
      Paint()
        ..isAntiAlias = true
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );

    Color arcColor = const Color(0xFF7B6CFF);
    var fraction = 0.0;
    final selected = expenseCategoryById(selectedId);
    if (selected != null) {
      arcColor = selected.color;
      final spent = spend[selected.id] ?? 0;
      final budget = budgets[selected.id] ?? 0;
      if (budget > 0) {
        fraction = (spent / budget).clamp(0.0, 1.0);
      } else if (spent > 0) {
        fraction = 1.0;
      }
    } else if (monthIncome > 0) {
      fraction = (monthExpense / monthIncome).clamp(0.0, 1.0);
      arcColor = const Color(0xFF7B6CFF);
    } else if (monthExpense > 0) {
      fraction = 1.0;
      arcColor = const Color(0xFF7B6CFF);
    }

    final sweep = math.pi * 2 * fraction * reveal.clamp(0.0, 1.0);
    if (sweep <= 0.02) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..isAntiAlias = true
        ..color = arcColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.reveal != reveal ||
        oldDelegate.selectedId != selectedId ||
        oldDelegate.spend != spend ||
        oldDelegate.budgets != budgets ||
        oldDelegate.donutRadius != donutRadius ||
        oldDelegate.donutStroke != donutStroke ||
        oldDelegate.monthExpense != monthExpense ||
        oldDelegate.monthIncome != monthIncome;
  }
}
