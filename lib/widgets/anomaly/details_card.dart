import 'package:flutter/material.dart';

import '../../constants/anomaly_strings.dart';
import '../../utils/anomaly_detector.dart';
import '../category_status.dart';

class DetailsCard extends StatelessWidget {
  const DetailsCard({
    super.key,
    required this.hit,
    required this.categoryLabel,
    this.categoryId,
  });

  final AnomalyHit hit;
  final String categoryLabel;
  final String? categoryId;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    Widget row(String label, String value, {Color? valueColor}) {
      return Padding(
        padding: const EdgeInsetsDirectional.only(bottom: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                label,
                style: textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1,
                ),
              ),
            ),
            Text(
              value,
              textAlign: TextAlign.end,
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                height: 1,
                color: valueColor ?? scheme.onSurface,
              ),
            ),
          ],
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(Icons.warning_rounded, color: scheme.error),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    AnomalyStrings.unusualTitle,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: scheme.error,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              AnomalyStrings.unusualBody(
                category: categoryLabel,
                amount: AnomalyResult.formatAmount(hit.amount),
                percent: hit.percent.round(),
                average: AnomalyResult.formatAmount(hit.average),
              ),
              style: textTheme.bodyMedium?.copyWith(color: scheme.error),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      AnomalyStrings.category,
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1,
                      ),
                    ),
                  ),
                  CategoryNameLine(
                    name: categoryLabel,
                    categoryId: categoryId ?? hit.category,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1,
                    ),
                  ),
                ],
              ),
            ),
            row(AnomalyStrings.expense, AnomalyResult.formatOmr(hit.amount)),
            row(AnomalyStrings.usual, AnomalyResult.formatOmr(hit.average)),
            row(
              AnomalyStrings.difference,
              AnomalyResult.formatOmr(hit.difference, signed: true),
              valueColor: scheme.error,
            ),
            row(AnomalyStrings.date, AnomalyResult.formatDate(hit.at)),
          ],
        ),
      ),
    );
  }
}
