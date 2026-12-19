import 'package:flutter/material.dart';

import '../services/app_i18n.dart';

class ConfirmDialog {
  static Future<bool> show(
    BuildContext context, {
    required String message,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(AppI18n.t(context, en: 'Are you sure?', ar: 'هل أنت متأكد؟')),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(AppI18n.t(context, en: 'Cancel', ar: 'إلغاء')),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(AppI18n.t(context, en: 'Yes', ar: 'نعم')),
            ),
          ],
        );
      },
    );
    return result == true;
  }
}

class OverviewStatCard extends StatefulWidget {
  const OverviewStatCard({
    super.key,
    required this.title,
    required this.value,
    this.subtitle,
    this.icon,
    this.onTap,
    this.accent,
  });

  final String title;
  final String value;
  final String? subtitle;
  final IconData? icon;
  final VoidCallback? onTap;
  final Color? accent;

  @override
  State<OverviewStatCard> createState() => _OverviewStatCardState();
}

class _OverviewStatCardState extends State<OverviewStatCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = widget.accent ?? scheme.primary;
    final fill = Color.alphaBlend(
      accent.withValues(alpha: dark ? 0.22 : 0.12),
      scheme.surface,
    );
    final card = Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 96),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: accent.withValues(alpha: dark ? 0.28 : 0.16)),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: dark ? 0.18 : 0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (widget.icon != null) ...[
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: dark ? 0.28 : 0.18),
                  shape: BoxShape.circle,
                ),
                child: Icon(widget.icon, size: 24, color: accent),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              widget.value,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 28,
                height: 1.1,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              widget.title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
    if (widget.onTap == null) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onTap,
        onHighlightChanged: (v) => setState(() => _pressed = v),
        borderRadius: BorderRadius.circular(22),
        child: AnimatedScale(
          scale: _pressed ? 0.96 : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: card,
        ),
      ),
    );
  }
}

class StaticCardGrid extends StatelessWidget {
  const StaticCardGrid({
    super.key,
    required this.children,
    this.crossAxisCount = 2,
    this.childAspectRatio = 1,
    this.mainAxisSpacing = 12,
    this.crossAxisSpacing = 12,
  });

  final List<Widget> children;
  final int crossAxisCount;
  final double childAspectRatio;
  final double mainAxisSpacing;
  final double crossAxisSpacing;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    if (crossAxisCount <= 1) {
      return Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(height: mainAxisSpacing),
            AspectRatio(aspectRatio: childAspectRatio, child: children[i]),
          ],
        ],
      );
    }
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += crossAxisCount) {
      if (rows.isNotEmpty) rows.add(SizedBox(height: mainAxisSpacing));
      final cells = <Widget>[];
      for (var c = 0; c < crossAxisCount; c++) {
        if (c > 0) cells.add(SizedBox(width: crossAxisSpacing));
        final index = i + c;
        cells.add(
          Expanded(
            child: index < children.length
                ? AspectRatio(
                    aspectRatio: childAspectRatio,
                    child: children[index],
                  )
                : const SizedBox.shrink(),
          ),
        );
      }
      rows.add(Row(crossAxisAlignment: CrossAxisAlignment.start, children: cells));
    }
    return Column(children: rows);
  }
}

class ReportSummaryCard extends StatelessWidget {
  const ReportSummaryCard({
    super.key,
    required this.title,
    required this.value,
  });

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}
