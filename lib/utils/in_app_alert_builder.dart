import '../core/money.dart';
import '../models/app_notification.dart';
import '../models/home_finance_data.dart';
import '../utils/anomaly_detector.dart';
import '../utils/spending_anomaly.dart';
import '../utils/wallet_alerts.dart';

class InAppAlertDraft {
  const InAppAlertDraft({
    required this.eventKey,
    required this.type,
    required this.titleEn,
    required this.titleAr,
    required this.messageEn,
    required this.messageAr,
  });

  final String eventKey;
  final AppNotificationType type;
  final String titleEn;
  final String titleAr;
  final String messageEn;
  final String messageAr;
}

List<InAppAlertDraft> buildInAppAlertDrafts({
  required String uid,
  required List<BudgetLimitHit> budgetWarnings,
  required bool lowBalance,
  required int availableBaisa,
  required int thresholdBaisa,
  required List<BillItem> bills,
  required DateTime now,
  String? lowBalanceEventKey,
  List<SpendingAnomaly> spendingAnomalies = const [],
  List<AnomalyHit> unusualExpenses = const [],
}) {
  final drafts = <InAppAlertDraft>[];

  if (lowBalance &&
      lowBalanceEventKey != null &&
      lowBalanceEventKey.isNotEmpty) {
    final available = Money.format(availableBaisa);
    final threshold = Money.format(thresholdBaisa);
    drafts.add(
      InAppAlertDraft(
        eventKey: lowBalanceEventKey,
        type: AppNotificationType.lowBalance,
        titleEn: 'Low balance',
        titleAr: 'رصيد منخفض',
        messageEn: 'Available $available is at or below $threshold.',
        messageAr: 'الرصيد المتاح $available عند أو أقل من $threshold.',
      ),
    );
  }

  final month = DateTime(now.year, now.month);
  for (final hit in budgetWarnings) {
    final spent = Money.format(hit.spentBaisa);
    final limit = Money.format(hit.budgetBaisa);
    drafts.add(
      InAppAlertDraft(
        eventKey: 'budget_${uid}_${monthKey(month)}_${hit.categoryId}',
        type: AppNotificationType.budgetLimit,
        titleEn: hit.exceeded ? 'Budget exceeded' : 'Budget limit reached',
        titleAr: hit.exceeded ? 'تم تجاوز الميزانية' : 'تم بلوغ حد الميزانية',
        messageEn: '${hit.categoryName}: $spent of $limit',
        messageAr: '${hit.categoryName}: $spent من $limit',
      ),
    );
  }

  for (final bill in bills) {
    if (bill.isPaid) continue;
    final amount = Money.format(bill.amountBaisa);
    final dueKey =
        '${bill.dueDate.year.toString().padLeft(4, '0')}${bill.dueDate.month.toString().padLeft(2, '0')}${bill.dueDate.day.toString().padLeft(2, '0')}';
    if (isBillOverdue(dueDate: bill.dueDate, now: now)) {
      drafts.add(
        InAppAlertDraft(
          eventKey: 'bill_overdue_${uid}_${bill.id}_$dueKey',
          type: AppNotificationType.billOverdue,
          titleEn: 'Overdue bill',
          titleAr: 'فاتورة متأخرة',
          messageEn: '${bill.name} ($amount) is overdue.',
          messageAr: '${bill.name} ($amount) فاتورة متأخرة.',
        ),
      );
    } else if (isBillDueReminder(dueDate: bill.dueDate, now: now)) {
      final days = daysUntilDue(dueDate: bill.dueDate, now: now);
      final whenEn = days == 0 ? 'due today' : 'due in $days day${days == 1 ? '' : 's'}';
      final whenAr = days == 0 ? 'مستحقة اليوم' : 'مستحقة خلال $days يوم';
      drafts.add(
        InAppAlertDraft(
          eventKey: 'bill_due_${uid}_${bill.id}_$dueKey',
          type: AppNotificationType.billDue,
          titleEn: 'Bill due soon',
          titleAr: 'فاتورة قريبة الاستحقاق',
          messageEn: '${bill.name} ($amount) is $whenEn.',
          messageAr: '${bill.name} ($amount) $whenAr.',
        ),
      );
    }
  }

  final anomalyMonth = anomalyMonthKey(now);
  for (final hit in unusualExpenses) {
    final nameEn = categoryLabelEn(hit.category);
    final nameAr = categoryLabelAr(hit.category);
    final amount = AnomalyResult.formatOmr(hit.amount);
    final usual = AnomalyResult.formatOmr(hit.average);
    drafts.add(
      InAppAlertDraft(
        eventKey: 'spike_${uid}_${hit.id}',
        type: AppNotificationType.spendingAnomaly,
        titleEn: 'Warning: unusual expense',
        titleAr: 'تحذير: صرف غير طبيعي',
        messageEn:
            'You spent $amount on $nameEn. Your usual expense there is about $usual. This is much higher than normal.',
        messageAr:
            'صرفتي $amount على $nameAr. عادتك في هذه الفئة حوالي $usual. هذه العملية أكبر بكثير من المعتاد.',
      ),
    );
  }

  for (final hit in spendingAnomalies) {
    final nameEn = categoryLabelEn(hit.categoryId);
    final nameAr = categoryLabelAr(hit.categoryId);
    drafts.add(
      InAppAlertDraft(
        eventKey: 'anomaly_${uid}_${anomalyMonth}_${hit.categoryId}',
        type: AppNotificationType.spendingAnomaly,
        titleEn: 'Unusual spending',
        titleAr: 'إنفاق غير معتاد',
        messageEn:
            '$nameEn is ${hit.percentIncrease}% above your usual average this month.',
        messageAr:
            '$nameAr أعلى من معدلك المعتاد بنسبة ${hit.percentIncrease}% هذا الشهر.',
      ),
    );
  }

  return drafts;
}
