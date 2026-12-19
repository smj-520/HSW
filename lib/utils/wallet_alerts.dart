import '../constants/categories.dart';
import '../core/finance_calculator.dart';

const int kDefaultLowBalanceBaisa = 10000;

class BudgetLimitHit {
  const BudgetLimitHit({
    required this.categoryId,
    required this.categoryName,
    required this.spentBaisa,
    required this.budgetBaisa,
  });

  final String categoryId;
  final String categoryName;
  final int spentBaisa;
  final int budgetBaisa;

  bool get exceeded => spentBaisa > budgetBaisa;
}

bool isLowBalance({
  required int availableBaisa,
  required int thresholdBaisa,
  bool hasValidIncome = false,
}) {
  if (thresholdBaisa <= 0) return false;
  if (!hasValidIncome) return false;
  return availableBaisa <= thresholdBaisa;
}

int daysUntilDue({
  required DateTime dueDate,
  required DateTime now,
}) {
  final due = DateTime(dueDate.year, dueDate.month, dueDate.day);
  final today = DateTime(now.year, now.month, now.day);
  return due.difference(today).inDays;
}

bool isUpcomingBillDue({
  required DateTime dueDate,
  required DateTime now,
  int withinDays = 7,
}) {
  return daysUntilDue(dueDate: dueDate, now: now) <= withinDays;
}

bool isBillDueReminder({
  required DateTime dueDate,
  required DateTime now,
  int withinDays = 7,
}) {
  final diff = daysUntilDue(dueDate: dueDate, now: now);
  return diff >= 0 && diff <= withinDays;
}

bool isBillOverdue({
  required DateTime dueDate,
  required DateTime now,
}) {
  return daysUntilDue(dueDate: dueDate, now: now) < 0;
}

bool shouldScheduleAt({
  required DateTime when,
  required DateTime now,
}) {
  return when.isAfter(now);
}

List<BudgetLimitHit> budgetLimitHits({
  required FinanceCalculator calc,
  required DateTime month,
  required Map<String, int> budgets,
  required String Function(ExpenseCategory cat) nameOf,
}) {
  final hits = <BudgetLimitHit>[];
  for (final cat in expenseCategories) {
    final budget = budgets[cat.id] ?? 0;
    if (budget <= 0) continue;
    final spent = calc.categoryExpense(cat.id, month);
    if (spent >= budget) {
      hits.add(
        BudgetLimitHit(
          categoryId: cat.id,
          categoryName: nameOf(cat),
          spentBaisa: spent,
          budgetBaisa: budget,
        ),
      );
    }
  }
  return hits;
}

String monthKey(DateTime month) {
  final y = month.year.toString().padLeft(4, '0');
  final m = month.month.toString().padLeft(2, '0');
  return '$y$m';
}
