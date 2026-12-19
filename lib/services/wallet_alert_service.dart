import 'package:shared_preferences/shared_preferences.dart';

import '../core/finance_calculator.dart';
import '../core/money.dart';
import '../models/home_finance_data.dart';
import '../constants/categories.dart';
import '../utils/anomaly_detector.dart';
import '../utils/finance_math.dart';
import '../utils/in_app_alert_builder.dart';
import '../utils/spending_anomaly.dart';
import '../utils/wallet_alerts.dart';
import 'app_settings_controller.dart';
import 'bill_reminder_service.dart';
import 'budget_service.dart';
import 'in_app_notification_service.dart';
import 'notification_preference_service.dart';
import 'user_profile_repository.dart';

class WalletAlertSnapshot {
  const WalletAlertSnapshot({
    required this.budgetWarnings,
    required this.lowBalance,
    required this.availableBaisa,
    required this.thresholdBaisa,
  });

  final List<BudgetLimitHit> budgetWarnings;
  final bool lowBalance;
  final int availableBaisa;
  final int thresholdBaisa;
}

class WalletAlertService {
  WalletAlertService({
    BudgetService? budgets,
    UserProfileRepository? profiles,
  })  : _budgets = budgets ?? BudgetService(),
        _profiles = profiles ?? UserProfileRepository();

  final BudgetService _budgets;
  final UserProfileRepository _profiles;

  Future<int> loadLowBalanceThreshold(String uid) async {
    try {
      final profile = await _profiles.getUserProfile(uid);
      final raw = profile?['lowBalanceBaisa'];
      if (raw is int && raw > 0) return raw;
      if (raw is num && raw > 0) return raw.toInt();
    } catch (_) {}
    try {
      final prefs = await SharedPreferences.getInstance();
      final local = prefs.getInt('low_balance_baisa_$uid');
      if (local != null && local > 0) return local;
    } catch (_) {}
    return kDefaultLowBalanceBaisa;
  }

  Future<void> saveLowBalanceThreshold(String uid, int baisa) async {
    final value = baisa > 0 ? baisa : kDefaultLowBalanceBaisa;
    try {
      await _profiles.setLowBalanceBaisa(uid, value);
    } catch (_) {}
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('low_balance_baisa_$uid', value);
    } catch (_) {}
  }

  Future<WalletAlertSnapshot> evaluate({
    required String uid,
    required HomeFinanceData data,
    DateTime? now,
    bool notify = true,
  }) async {
    final origin = now ?? DateTime.now();
    final month = DateTime(origin.year, origin.month);
    final calc = FinanceCalculator.fromFinance(data.transactions);
    Map<String, int> budgets = {};
    try {
      final list = await _budgets.loadBudgetList(uid);
      budgets = _budgets.categoryBudgetMap(
        list.where((b) => sameMonth(b.date ?? origin, month)).toList(),
      );
    } catch (_) {}

    final hits = budgetLimitHits(
      calc: calc,
      month: month,
      budgets: budgets,
      nameOf: (cat) => cat.en,
    );
    final threshold = await loadLowBalanceThreshold(uid);
    final available = calc.availableBalance;
    final hasValidIncome = calc.totalIncome > 0;
    final low = isLowBalance(
      availableBaisa: available,
      thresholdBaisa: threshold,
      hasValidIncome: hasValidIncome,
    );

    await InAppNotificationService.instance.bind(uid);
    final alertsAllowed =
        notify && await NotificationPreferenceService.instance.isEnabledFor(uid);
    if (alertsAllowed) {
      final lowKey = await _lowBalanceEventKey(uid: uid, low: low);
      final insights = buildSpendingInsights(
        transactions: data.transactions,
        now: origin,
      );
      final unusual = detectSpendingAnomalies([
        for (final tx in data.transactions)
          if (tx.kind == TransactionKind.expense && tx.amountBaisa > 0)
            AnomalyExpense(
              id: tx.id,
              at: tx.createdAt,
              amountOmr: tx.amountBaisa / 1000.0,
              category: normalizeExpenseCategoryId(tx.category),
            ),
      ]);
      final drafts = buildInAppAlertDrafts(
        uid: uid,
        budgetWarnings: hits,
        lowBalance: low,
        availableBaisa: available,
        thresholdBaisa: threshold,
        bills: data.bills,
        now: origin,
        lowBalanceEventKey: lowKey,
        spendingAnomalies: insights.anomalies,
        unusualExpenses: unusual.hits,
      );
      await InAppNotificationService.instance.ingest(drafts, now: origin);
      for (final hit in hits) {
        await _notifyBudgetOnce(
          uid: uid,
          month: month,
          hit: hit,
        );
      }
      await _notifyLowBalanceOnce(
        uid: uid,
        low: low,
        availableBaisa: available,
        thresholdBaisa: threshold,
      );
      await _notifyBillsOnce(uid: uid, bills: data.bills, now: origin);
      await _notifyUnusualExpenses(uid: uid, hits: unusual.hits);
    }

    return WalletAlertSnapshot(
      budgetWarnings: hits,
      lowBalance: low,
      availableBaisa: available,
      thresholdBaisa: threshold,
    );
  }

  Future<void> _notifyBudgetOnce({
    required String uid,
    required DateTime month,
    required BudgetLimitHit hit,
  }) async {
    final key = 'budget_alert_${uid}_${monthKey(month)}_${hit.categoryId}';
    if (await _already(key)) return;
    final spent = Money.format(hit.spentBaisa);
    final limit = Money.format(hit.budgetBaisa);
    await BillReminderService.instance.showNow(
      id: 710000 + (hit.categoryId.hashCode & 0xffff),
      title: hit.exceeded ? 'Budget exceeded' : 'Budget limit reached',
      body: '${hit.categoryName}: $spent of $limit',
      channelId: 'budget',
      channelName: 'Budget alerts',
    );
    await _mark(key);
  }

  Future<void> _notifyLowBalanceOnce({
    required String uid,
    required bool low,
    required int availableBaisa,
    required int thresholdBaisa,
  }) async {
    final flag = 'low_balance_active_$uid';
    if (!low) {
      await _clear(flag);
      return;
    }
    if (await _already(flag)) return;
    await BillReminderService.instance.showNow(
      id: 720001,
      title: 'Low balance',
      body:
          'Available ${Money.format(availableBaisa)} is at or below ${Money.format(thresholdBaisa)}.',
      channelId: 'balance',
      channelName: 'Balance alerts',
    );
    await _mark(flag);
  }

  Future<String?> _lowBalanceEventKey({
    required String uid,
    required bool low,
  }) async {
    final key = 'low_inbox_key_$uid';
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!low) {
        await prefs.remove(key);
        return null;
      }
      final existing = prefs.getString(key);
      if (existing != null && existing.isNotEmpty) return existing;
      final created = 'low_${uid}_${DateTime.now().millisecondsSinceEpoch}';
      await prefs.setString(key, created);
      return created;
    } catch (_) {
      return low ? 'low_${uid}_fallback' : null;
    }
  }

  Future<void> _notifyBillsOnce({
    required String uid,
    required List<BillItem> bills,
    required DateTime now,
  }) async {
    for (final bill in bills) {
      if (bill.isPaid) continue;
      final amount = Money.format(bill.amountBaisa);
      if (isBillOverdue(dueDate: bill.dueDate, now: now)) {
        final key = 'bill_overdue_os_${uid}_${bill.id}';
        if (await _already(key)) continue;
        await BillReminderService.instance.showNow(
          id: 730000 + (bill.id.hashCode & 0xffff),
          title: 'Overdue bill',
          body: '${bill.name} ($amount) is overdue.',
          channelId: 'bills',
          channelName: 'Bill reminders',
        );
        await _mark(key);
      } else if (isBillDueReminder(dueDate: bill.dueDate, now: now)) {
        final key =
            'bill_due_os_${uid}_${bill.id}_${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
        if (await _already(key)) continue;
        await BillReminderService.instance.showNow(
          id: 731000 + (bill.id.hashCode & 0xffff),
          title: 'Bill due soon',
          body: '${bill.name} ($amount) is approaching its due date.',
          channelId: 'bills',
          channelName: 'Bill reminders',
        );
        await _mark(key);
      }
    }
  }

  Future<bool> _already(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(key) == true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _mark(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, true);
    } catch (_) {}
  }

  Future<void> _notifyUnusualExpenses({
    required String uid,
    required List<AnomalyHit> hits,
  }) async {
    final arabic = AppSettingsController.instance.isArabic;
    for (final hit in hits) {
      final key = 'spike_os_${uid}_${hit.id}';
      if (await _already(key)) continue;
      final name = arabic
          ? categoryLabelAr(hit.category)
          : categoryLabelEn(hit.category);
      final amount = AnomalyResult.formatOmr(hit.amount);
      final usual = AnomalyResult.formatOmr(hit.average);
      await BillReminderService.instance.showNow(
        id: 740000 + (hit.id.hashCode & 0xffff),
        title: arabic ? 'تحذير: صرف غير طبيعي' : 'Warning: unusual expense',
        body: arabic
            ? 'صرفتي $amount على $name. عادتك حوالي $usual.'
            : 'You spent $amount on $name. Your usual amount is about $usual.',
        channelId: 'spending',
        channelName: 'Spending warnings',
      );
      await _mark(key);
    }
  }

  Future<void> _clear(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(key);
    } catch (_) {}
  }
}
