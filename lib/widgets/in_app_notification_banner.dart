import 'dart:async';

import 'package:flutter/material.dart';

import '../models/app_notification.dart';
import '../services/app_i18n.dart';
import '../services/in_app_notification_service.dart';
import '../theme/app_colors.dart';

class InAppNotificationBannerHost extends StatefulWidget {
  const InAppNotificationBannerHost({super.key});

  @override
  State<InAppNotificationBannerHost> createState() =>
      _InAppNotificationBannerHostState();
}

class _InAppNotificationBannerHostState
    extends State<InAppNotificationBannerHost> {
  static const _visibleFor = Duration(milliseconds: 4500);
  static const _slide = Duration(milliseconds: 280);

  final _inbox = InAppNotificationService.instance;
  bool _visible = false;
  String? _shownId;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    _inbox.addListener(_onInbox);
    WidgetsBinding.instance.addPostFrameCallback((_) => _onInbox());
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _inbox.removeListener(_onInbox);
    super.dispose();
  }

  void _onInbox() {
    if (!mounted) return;
    final banner = _inbox.activeBanner;
    if (banner == null) {
      if (_visible) setState(() => _visible = false);
      _inbox.showNextBannerIfIdle();
      return;
    }
    if (_shownId == banner.id) return;
    _shownId = banner.id;
    setState(() => _visible = true);
    _hideTimer?.cancel();
    _hideTimer = Timer(_visibleFor, _autoHide);
  }

  void _autoHide() {
    if (!mounted) return;
    setState(() => _visible = false);
    Future<void>.delayed(_slide, () {
      if (!mounted) return;
      if (_inbox.activeBanner?.id == _shownId) {
        _shownId = null;
        _inbox.dismissActiveBanner();
      }
    });
  }

  void _dismiss() {
    _hideTimer?.cancel();
    _autoHide();
  }

  @override
  Widget build(BuildContext context) {
    final banner = _inbox.activeBanner;
    return IgnorePointer(
      ignoring: !_visible || banner == null,
      child: Align(
        alignment: Alignment.topCenter,
        child: SafeArea(
          bottom: false,
          child: AnimatedSlide(
            duration: _slide,
            curve: Curves.easeOutCubic,
            offset: _visible && banner != null ? Offset.zero : const Offset(0, -1.2),
            child: AnimatedOpacity(
              duration: _slide,
              opacity: _visible && banner != null ? 1 : 0,
              child: banner == null
                  ? const SizedBox(width: double.infinity)
                  : _BannerCard(
                      notification: banner,
                      onDismiss: _dismiss,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({
    required this.notification,
    required this.onDismiss,
  });

  final AppNotification notification;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final arabic = AppI18n.isArabic(context);
    final accent = _accent(notification.type);
    final icon = _icon(notification.type);
    return Material(
      color: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: Theme.of(context).brightness == Brightness.dark
                      ? 0.35
                      : 0.12,
                ),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: accent.withValues(alpha: 0.16),
                  child: Icon(icon, color: accent, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        arabic ? notification.titleAr : notification.titleEn,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        arabic ? notification.messageAr : notification.messageEn,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.25,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onDismiss,
                  icon: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _accent(AppNotificationType type) {
    switch (type) {
      case AppNotificationType.lowBalance:
        return AppColors.homeExpense;
      case AppNotificationType.budgetLimit:
        return const Color(0xFFE2A03A);
      case AppNotificationType.billDue:
        return AppColors.homeAccent;
      case AppNotificationType.billOverdue:
        return AppColors.homeExpense;
      case AppNotificationType.spendingAnomaly:
        return AppColors.homeExpense;
    }
  }

  IconData _icon(AppNotificationType type) {
    switch (type) {
      case AppNotificationType.lowBalance:
        return Icons.account_balance_wallet_outlined;
      case AppNotificationType.budgetLimit:
        return Icons.pie_chart_outline_rounded;
      case AppNotificationType.billDue:
        return Icons.event_outlined;
      case AppNotificationType.billOverdue:
        return Icons.warning_amber_rounded;
      case AppNotificationType.spendingAnomaly:
        return Icons.warning_amber_rounded;
    }
  }
}
