import 'dart:math';

import 'isolation_forest.dart';


const kAnomalyScoreThreshold = 0.60;

const kMinCategoryExpenses = 3;

const _trees = IsolationForest.defaultTrees;
const _seed = 0x150F;

class SpendingObservation {
  const SpendingObservation({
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

class ScoredExpense {
  const ScoredExpense({
    required this.id,
    required this.at,
    required this.amountOmr,
    required this.category,
    required this.score,
    required this.judged,
    required this.usualOmr,
  });

  final String id;
  final DateTime at;
  final double amountOmr;
  final String category;

  final double score;

  final bool judged;

  final double usualOmr;

  bool get isAnomaly => judged && score > kAnomalyScoreThreshold;
}

class StudentSpendingDecision {
  const StudentSpendingDecision({
    required this.hasEnoughData,
    required this.scored,
  });

  final bool hasEnoughData;
  final List<ScoredExpense> scored;

  List<ScoredExpense> get anomalies =>
      [for (final row in scored) if (row.isAnomaly) row];
}

StudentSpendingDecision decideStudentSpending(
  List<SpendingObservation> observations,
) {
  final usable = [
    for (final row in observations)
      if (row.amountOmr > 0 && row.category.isNotEmpty) row,
  ];
  final byCategory = <String, List<SpendingObservation>>{};
  for (final row in usable) {
    byCategory.putIfAbsent(row.category, () => []).add(row);
  }

  final scored = <ScoredExpense>[];
  var ready = false;
  for (final entry in byCategory.entries) {
    final points = entry.value;
    if (points.length < kMinCategoryExpenses) {
      for (final point in points) {
        scored.add(
          ScoredExpense(
            id: point.id,
            at: point.at,
            amountOmr: point.amountOmr,
            category: point.category,
            score: 0,
            judged: false,
            usualOmr: 0,
          ),
        );
      }
      continue;
    }
    ready = true;
    final rows = _featureRows(points);
    final forest = IsolationForest.fit(
      [for (final row in rows) row.features],
      trees: _trees,
      random: Random(_seed),
    );
    for (final row in rows) {
      final others = [
        for (final other in rows)
          if (!identical(other, row)) other.point.amountOmr,
      ];
      scored.add(
        ScoredExpense(
          id: row.point.id,
          at: row.point.at,
          amountOmr: row.point.amountOmr,
          category: row.point.category,
          score: forest.score(row.features),
          judged: true,
          usualOmr: _mean(others),
        ),
      );
    }
  }

  return StudentSpendingDecision(hasEnoughData: ready, scored: scored);
}

class _FeatureRow {
  _FeatureRow(this.point, this.features);

  final SpendingObservation point;
  final List<double> features;
}


List<_FeatureRow> _featureRows(List<SpendingObservation> points) {
  final sorted = [...points]..sort((a, b) {
      final byTime = a.at.compareTo(b.at);
      if (byTime != 0) return byTime;
      return a.id.compareTo(b.id);
    });
  final rows = <_FeatureRow>[];
  DateTime? previous;
  for (final point in sorted) {
    final gapDays = previous == null
        ? 0.0
        : point.at.difference(previous).inMinutes / 1440.0;
    previous = point.at;
    rows.add(
      _FeatureRow(point, [
        log(point.amountOmr),
        gapDays,
      ]),
    );
  }
  if (rows.length >= 2) {
    final gaps = [for (var i = 1; i < rows.length; i++) rows[i].features[1]]
      ..sort();
    rows.first.features[1] = gaps[gaps.length ~/ 2];
  }
  return rows;
}

double _mean(List<double> values) {
  if (values.isEmpty) return 0;
  var sum = 0.0;
  for (final value in values) {
    sum += value;
  }
  return sum / values.length;
}
