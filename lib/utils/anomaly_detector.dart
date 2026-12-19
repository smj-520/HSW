import '../ml/spending_anomaly_model.dart';

enum AnomalyState { notEnoughData, normal, unusual }

class AnomalyExpense {
  const AnomalyExpense({
    required this.id,
    required this.at,
    required this.amountOmr,
    required this.category,
  });

  final String id;
  final DateTime at;
  final double amountOmr;
  final String category;
}

class AnomalyHit {
  const AnomalyHit({
    required this.id,
    required this.category,
    required this.amount,
    required this.average,
    required this.difference,
    required this.percent,
    required this.at,
  });

  final String id;
  final String category;
  final double amount;
  final double average;
  final double difference;
  final double percent;
  final DateTime at;
}

class AnomalyScan {
  const AnomalyScan({
    required this.state,
    this.hits = const [],
  });

  final AnomalyState state;
  final List<AnomalyHit> hits;
}

class AnomalyResult {
  static String formatOmr(double amount, {bool signed = false}) {
    final sign = amount < 0 ? '-' : (signed && amount > 0 ? '+' : '');
    return '$sign${amount.abs().toStringAsFixed(3)} OMR';
  }

  static String formatAmount(double amount) => amount.toStringAsFixed(3);

  static String formatDate(DateTime at) {
    final y = at.year.toString().padLeft(4, '0');
    final m = at.month.toString().padLeft(2, '0');
    final d = at.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}

AnomalyScan detectSpendingAnomalies(List<AnomalyExpense> expenses) {
  final decision = decideStudentSpending([
    for (final expense in expenses)
      SpendingObservation(
        id: expense.id,
        at: expense.at,
        amountOmr: expense.amountOmr,
        category: expense.category,
      ),
  ]);
  if (!decision.hasEnoughData) {
    return const AnomalyScan(state: AnomalyState.notEnoughData);
  }
  final hits = [
    for (final row in decision.anomalies)
      AnomalyHit(
        id: row.id,
        category: row.category,
        amount: row.amountOmr,
        average: row.usualOmr,
        difference: row.amountOmr - row.usualOmr,
        percent: row.usualOmr <= 0
            ? 0
            : (row.amountOmr - row.usualOmr) / row.usualOmr * 100,
        at: row.at,
      ),
  ]..sort((a, b) {
      final byTime = b.at.compareTo(a.at);
      if (byTime != 0) return byTime;
      return b.id.compareTo(a.id);
    });
  if (hits.isEmpty) {
    return const AnomalyScan(state: AnomalyState.normal);
  }
  return AnomalyScan(state: AnomalyState.unusual, hits: hits);
}
