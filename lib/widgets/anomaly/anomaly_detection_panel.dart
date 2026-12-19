import 'package:flutter/material.dart';

import '../../constants/categories.dart';
import '../../utils/anomaly_detector.dart';
import 'details_card.dart';
import 'status_header.dart';

class AnomalyDetectionPanel extends StatelessWidget {
  const AnomalyDetectionPanel({super.key, required this.expenses});

  final List<AnomalyExpense> expenses;

  String _label(String id) {
    final cat = expenseCategoryById(id);
    if (cat == null || id.isEmpty) return id;
    return cat.shortEn;
  }

  @override
  Widget build(BuildContext context) {
    final scan = detectSpendingAnomalies(expenses);

    return ListView.builder(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 28),
      itemCount: 1 + scan.hits.length,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 12),
            child: StatusHeader(scan: scan),
          );
        }
        final hit = scan.hits[index - 1];
        return Padding(
          padding: const EdgeInsetsDirectional.only(bottom: 12),
          child: DetailsCard(
            key: ValueKey(hit.id),
            hit: hit,
            categoryId: hit.category,
            categoryLabel: _label(hit.category),
          ),
        );
      },
    );
  }
}
