import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/app_notification.dart';
import '../services/app_i18n.dart';
import '../services/in_app_notification_service.dart';
import '../theme/app_colors.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _inbox = InAppNotificationService.instance;

  @override
  void initState() {
    super.initState();
    _inbox.addListener(_onInbox);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _inbox.markAllRead();
    });
  }

  @override
  void dispose() {
    _inbox.removeListener(_onInbox);
    super.dispose();
  }

  void _onInbox() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final items = _inbox.items;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(AppI18n.t(context, en: 'Notifications', ar: 'الإشعارات')),
      ),
      body: items.isEmpty
          ? Center(
              child: Text(
                AppI18n.t(
                  context,
                  en: 'No notifications yet',
                  ar: 'لا توجد إشعارات بعد',
                ),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                return _NotificationTile(item: items[index]);
              },
            ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item});

  final AppNotification item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final arabic = AppI18n.isArabic(context);
    final stamp = DateFormat('dd MMM yyyy, HH:mm').format(item.createdAt);
    final unread = !item.read;
    return Material(
      color: unread
          ? scheme.primary.withValues(alpha: 0.08)
          : scheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => InAppNotificationService.instance.markRead(item.id),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(_icon(item.type), color: _accent(item.type)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      arabic ? item.titleAr : item.titleEn,
                      style: TextStyle(
                        fontWeight: unread ? FontWeight.w800 : FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      arabic ? item.messageAr : item.messageEn,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      stamp,
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
              if (unread)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(top: 6, left: 8),
                  decoration: const BoxDecoration(
                    color: AppColors.homeExpense,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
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
