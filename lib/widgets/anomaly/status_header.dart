import 'package:flutter/material.dart';

import '../../constants/anomaly_strings.dart';
import '../../utils/anomaly_detector.dart';

class StatusHeader extends StatelessWidget {
  const StatusHeader({super.key, required this.scan});

  final AnomalyScan scan;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (scan.state == AnomalyState.unusual) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          AnomalyStrings.foundHeader(scan.hits.length),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
      );
    }

    final normal = scan.state == AnomalyState.normal;
    final icon = normal ? Icons.check_circle_rounded : Icons.insights_outlined;
    final badge = normal ? scheme.primary : scheme.outline;
    final title =
        normal ? AnomalyStrings.normalTitle : AnomalyStrings.notEnoughTitle;
    final body =
        normal ? AnomalyStrings.normalBody : AnomalyStrings.notEnoughBody;

    return Column(
      children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: badge.withValues(alpha: 0.18),
          child: Icon(icon, color: badge, size: 32),
        ),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: normal ? scheme.primary : null,
              ),
        ),
        if (body != title) ...[
          const SizedBox(height: 6),
          Text(
            body,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
        ],
      ],
    );
  }
}
