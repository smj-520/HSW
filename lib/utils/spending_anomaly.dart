import '../constants/categories.dart';
import '../models/home_finance_data.dart';
import 'anomaly_detector.dart';

enum SpendingInsightStatus {
  noExpenses,
  insufficientHistory,
  normal,
  anomaly,
}

class CategorySpendRow {
  const CategorySpendRow({
    required this.categoryId,
    required this.amountBaisa,
    required this.percent,
  });

  final String categoryId;
  final int amountBaisa;
  final int percent;
}

class SpendingAnomaly {
  const SpendingAnomaly({
    required this.categoryId,
    required this.currentBaisa,
    required this.averageBaisa,
    required this.percentIncrease,
  });

  final String categoryId;
  final int currentBaisa;
  final int averageBaisa;
  final int percentIncrease;
}

class SpendingInsightsReport {
  const SpendingInsightsReport({
    required this.status,
    required this.thisMonthBaisa,
    required this.lastMonthBaisa,
    required this.categories,
    required this.anomalies,
    this.vsLastMonthPercent,
  });

  final SpendingInsightStatus status;
  final int thisMonthBaisa;
  final int lastMonthBaisa;
  final int? vsLastMonthPercent;
  final List<CategorySpendRow> categories;
  final List<SpendingAnomaly> anomalies;

  bool get hasAnomaly => anomalies.isNotEmpty;
}

int _monthIndex(DateTime d) {
  final local = d.toLocal();
  return local.year * 12 + local.month;
}

String _catId(String? raw) => normalizeExpenseCategoryId(raw);

int? vsLastMonthPercent({required int thisMonth, required int lastMonth}) {
  if (lastMonth <= 0) return thisMonth > 0 ? null : 0;
  return (((thisMonth - lastMonth) * 100) / lastMonth).round();
}

SpendingInsightsReport buildSpendingInsights({
  required List<FinanceTransaction> transactions,
  required DateTime now,
}) {
  final currentIndex = _monthIndex(now);
  final lastIndex = currentIndex - 1;

  final byMonthTotal = <int, int>{};
  final byMonthCat = <int, Map<String, int>>{};

  for (final tx in transactions) {
    if (tx.kind != TransactionKind.expense) continue;
    if (tx.amountBaisa <= 0) continue;
    final idx = _monthIndex(tx.createdAt);
    final cat = _catId(tx.category);
    byMonthTotal[idx] = (byMonthTotal[idx] ?? 0) + tx.amountBaisa;
    final cats = byMonthCat.putIfAbsent(idx, () => {});
    cats[cat] = (cats[cat] ?? 0) + tx.amountBaisa;
  }

  final thisMonth = byMonthTotal[currentIndex] ?? 0;
  final lastMonth = byMonthTotal[lastIndex] ?? 0;
  final currentCats = byMonthCat[currentIndex] ?? const <String, int>{};

  final thisSlices = currentCats.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  final thisTotal = thisMonth <= 0 ? 1 : thisMonth;
  var assigned = 0;
  final rows = <CategorySpendRow>[];
  for (var i = 0; i < thisSlices.length; i++) {
    final pct = i == thisSlices.length - 1
        ? (100 - assigned).clamp(0, 100)
        : ((thisSlices[i].value * 100) / thisTotal).round();
    assigned += i == thisSlices.length - 1 ? 0 : pct;
    rows.add(
      CategorySpendRow(
        categoryId: thisSlices[i].key,
        amountBaisa: thisSlices[i].value,
        percent: pct,
      ),
    );
  }

  if (byMonthTotal.isEmpty) {
    return SpendingInsightsReport(
      status: SpendingInsightStatus.noExpenses,
      thisMonthBaisa: 0,
      lastMonthBaisa: 0,
      vsLastMonthPercent: 0,
      categories: const [],
      anomalies: const [],
    );
  }

  final scan = detectSpendingAnomalies([
    for (final tx in transactions)
      if (tx.kind == TransactionKind.expense && tx.amountBaisa > 0)
        AnomalyExpense(
          id: tx.id,
          at: tx.createdAt,
          amountOmr: tx.amountBaisa / 1000.0,
          category: _catId(tx.category),
        ),
  ]);
  if (scan.state == AnomalyState.notEnoughData) {
    return SpendingInsightsReport(
      status: SpendingInsightStatus.insufficientHistory,
      thisMonthBaisa: thisMonth,
      lastMonthBaisa: lastMonth,
      vsLastMonthPercent: vsLastMonthPercent(
        thisMonth: thisMonth,
        lastMonth: lastMonth,
      ),
      categories: rows,
      anomalies: const [],
    );
  }

  final newestHitByCategory = <String, AnomalyHit>{};
  for (final hit in scan.hits) {
    if (_monthIndex(hit.at) != currentIndex) continue;
    final existing = newestHitByCategory[hit.category];
    if (existing == null || hit.amount > existing.amount) {
      newestHitByCategory[hit.category] = hit;
    }
  }
  final anomalies = [
    for (final hit in newestHitByCategory.values)
      SpendingAnomaly(
        categoryId: hit.category,
        currentBaisa: (hit.amount * 1000).round(),
        averageBaisa: (hit.average * 1000).round(),
        percentIncrease: hit.average <= 0
            ? 0
            : (((hit.amount - hit.average) * 100) / hit.average).round(),
      ),
  ]..sort((a, b) => b.percentIncrease.compareTo(a.percentIncrease));

  return SpendingInsightsReport(
    status: anomalies.isEmpty
        ? SpendingInsightStatus.normal
        : SpendingInsightStatus.anomaly,
    thisMonthBaisa: thisMonth,
    lastMonthBaisa: lastMonth,
    vsLastMonthPercent: vsLastMonthPercent(
      thisMonth: thisMonth,
      lastMonth: lastMonth,
    ),
    categories: rows,
    anomalies: anomalies,
  );
}

String categoryLabelEn(String id) =>
    expenseCategoryById(id)?.en ?? id;

String categoryLabelAr(String id) =>
    expenseCategoryById(id)?.ar ?? id;

String anomalyMonthKey(DateTime now) {
  final d = DateTime(now.year, now.month);
  return '${d.year.toString().padLeft(4, '0')}${d.month.toString().padLeft(2, '0')}';
}
