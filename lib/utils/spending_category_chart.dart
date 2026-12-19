import '../constants/categories.dart';
import '../core/finance_calculator.dart';
import '../models/transaction_model.dart';

const kSpendingChartSavingsId = 'saving';

class SpendingCategorySlice {
  const SpendingCategorySlice({
    required this.id,
    required this.name,
    required this.amountBaisa,
    required this.percent,
  });

  final String id;
  final String name;
  final int amountBaisa;
  final int percent;
}

List<SpendingCategorySlice> spendingAndSavingsByCategory(
  Iterable<TransactionModel> transactions,
) {
  final sums = <String, int>{};
  var savings = 0;
  for (final tx in transactions) {
    if (tx.amountBaisa <= 0) continue;
    if (tx.isSaving) {
      savings += tx.amountBaisa;
      continue;
    }
    if (tx.isSavingWithdrawal) {
      savings -= tx.amountBaisa;
      continue;
    }
    if (!tx.isExpense) continue;
    final id = normalizeExpenseCategoryId(tx.category);
    sums[id] = (sums[id] ?? 0) + tx.amountBaisa;
  }

  final ids = [
    for (final entry in sums.entries)
      if (entry.value > 0) entry.key,
  ];
  ids.sort((a, b) {
    final byAmount = (sums[b] ?? 0).compareTo(sums[a] ?? 0);
    if (byAmount != 0) return byAmount;
    return a.compareTo(b);
  });

  final amounts = [for (final id in ids) sums[id]!];
  if (savings < 0) savings = 0;
  if (savings > 0) {
    ids.add(kSpendingChartSavingsId);
    amounts.add(savings);
  }

  if (amounts.isEmpty) return const [];

  final ranked = List<int>.generate(amounts.length, (i) => i)
    ..sort((a, b) {
      final byAmount = amounts[b].compareTo(amounts[a]);
      if (byAmount != 0) return byAmount;
      return ids[a].compareTo(ids[b]);
    });

  final sortedIds = [for (final i in ranked) ids[i]];
  final sortedAmounts = [for (final i in ranked) amounts[i]];
  final percents = FinanceCalculator.largestRemainderPercents(sortedAmounts);

  return [
    for (var i = 0; i < sortedIds.length; i++)
      SpendingCategorySlice(
        id: sortedIds[i],
        name: sortedIds[i] == kSpendingChartSavingsId
            ? 'Savings'
            : (expenseCategoryById(sortedIds[i])?.en ?? sortedIds[i]),
        amountBaisa: sortedAmounts[i],
        percent: percents[i],
      ),
  ];
}
