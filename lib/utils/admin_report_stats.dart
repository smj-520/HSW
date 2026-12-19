import 'package:flutter/material.dart';

import '../constants/categories.dart';
import '../models/admin_models.dart';
import '../models/bill_model.dart';
import 'admin_logic.dart';

enum AdminReportPeriod { daily, weekly, monthly, custom }

class AnalyticsEvent {
  const AnalyticsEvent({
    required this.type,
    required this.uid,
    required this.at,
  });

  final String type;
  final String uid;
  final DateTime at;
}

class BudgetStatRow {
  const BudgetStatRow({
    required this.uid,
    required this.amountBaisa,
    this.category,
    this.date,
  });

  final String uid;
  final int amountBaisa;
  final String? category;
  final DateTime? date;
}

class ExpenseStatRow {
  const ExpenseStatRow({
    required this.uid,
    required this.amountBaisa,
    required this.at,
    this.category,
  });

  final String uid;
  final int amountBaisa;
  final DateTime at;
  final String? category;
}

class AdminReportSnapshot {
  const AdminReportSnapshot({
    required this.range,
    required this.previousRange,
    required this.totalUsers,
    required this.newUsers,
    required this.activeUsers,
    required this.inactiveUsers,
    required this.growthPercent,
    required this.previousNewUsers,
    required this.loginSessions,
    required this.homeVisits,
    required this.budgetVisits,
    required this.billsVisits,
    required this.transactionVisits,
    required this.usageTracked,
    required this.featureUsage,
    required this.userGrowthByDay,
    required this.totalBills,
    required this.paidBills,
    required this.pendingBills,
    required this.billsByCategory,
    required this.topBiller,
    required this.budgetUsers,
    required this.averageAllocatedBaisa,
    required this.budgetCategories,
    required this.exceededBudgets,
    required this.feedbackTotal,
    required this.positiveFeedback,
    required this.negativeFeedback,
    required this.averageRating,
    required this.feedbackTopics,
  });

  final DateTimeRange range;
  final DateTimeRange previousRange;
  final int totalUsers;
  final int newUsers;
  final int activeUsers;
  final int inactiveUsers;
  final double? growthPercent;
  final int previousNewUsers;
  final int loginSessions;
  final int homeVisits;
  final int budgetVisits;
  final int billsVisits;
  final int transactionVisits;
  final bool usageTracked;
  final Map<String, int> featureUsage;
  final List<MapEntry<DateTime, int>> userGrowthByDay;
  final int totalBills;
  final int paidBills;
  final int pendingBills;
  final Map<String, int> billsByCategory;
  final String? topBiller;
  final int budgetUsers;
  final int averageAllocatedBaisa;
  final Map<String, int> budgetCategories;
  final int exceededBudgets;
  final int feedbackTotal;
  final int positiveFeedback;
  final int negativeFeedback;
  final double? averageRating;
  final Map<String, int> feedbackTopics;
}

bool isInAdminRange(DateTime value, DateTime start, DateTime end) {
  final day = DateTime(value.year, value.month, value.day);
  final from = DateTime(start.year, start.month, start.day);
  final to = DateTime(end.year, end.month, end.day);
  return !day.isBefore(from) && !day.isAfter(to);
}

DateTimeRange adminPeriodRange(AdminReportPeriod period, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  switch (period) {
    case AdminReportPeriod.daily:
      return DateTimeRange(start: today, end: today);
    case AdminReportPeriod.weekly:
      return DateTimeRange(
        start: today.subtract(const Duration(days: 6)),
        end: today,
      );
    case AdminReportPeriod.monthly:
      return DateTimeRange(start: DateTime(n.year, n.month, 1), end: today);
    case AdminReportPeriod.custom:
      return DateTimeRange(start: today, end: today);
  }
}

DateTimeRange previousEquivalentRange(DateTimeRange range) {
  final start = DateTime(range.start.year, range.start.month, range.start.day);
  final end = DateTime(range.end.year, range.end.month, range.end.day);
  final days = end.difference(start).inDays + 1;
  final prevEnd = start.subtract(const Duration(days: 1));
  final prevStart = prevEnd.subtract(Duration(days: days - 1));
  return DateTimeRange(start: prevStart, end: prevEnd);
}

double? userGrowthPercent({required int current, required int previous}) {
  if (previous <= 0) {
    if (current <= 0) return 0;
    return 100;
  }
  return ((current - previous) / previous) * 100;
}

enum ReportUserKind { total, newly, active, inactive }

List<UserModel> reportStudentUsers(Iterable<UserModel> users) {
  return [for (final user in users) if (!user.isAdmin) user];
}

List<UserModel> reportNewUsers(
  Iterable<UserModel> users,
  DateTime start,
  DateTime end,
) {
  return [
    for (final user in reportStudentUsers(users))
      if (user.createdAt != null && isInAdminRange(user.createdAt!, start, end))
        user,
  ];
}

List<UserModel> reportActiveUsers(
  Iterable<UserModel> users,
  DateTime start,
  DateTime end,
) {
  return [
    for (final user in reportStudentUsers(users))
      if (loggedInWithin30Days(user.lastLoginAt)) user,
  ];
}

List<UserModel> reportInactiveUsers(
  Iterable<UserModel> users,
  DateTime start,
  DateTime end,
) {
  return [
    for (final user in reportStudentUsers(users))
      if (!loggedInWithin30Days(user.lastLoginAt)) user,
  ];
}

List<UserModel> reportUsersByKind({
  required ReportUserKind kind,
  required Iterable<UserModel> users,
  required DateTime start,
  required DateTime end,
}) {
  switch (kind) {
    case ReportUserKind.total:
      return reportStudentUsers(users);
    case ReportUserKind.newly:
      return reportNewUsers(users, start, end);
    case ReportUserKind.active:
      return reportActiveUsers(users, start, end);
    case ReportUserKind.inactive:
      return reportInactiveUsers(users, start, end);
  }
}

class CategoryUsageStat {
  const CategoryUsageStat({
    required this.categoryId,
    required this.count,
    required this.percent,
  });

  final String categoryId;
  final int count;
  final double percent;
}

List<CategoryUsageStat> mostUsedExpenseCategories({
  required Iterable<ExpenseStatRow> expenses,
  required DateTime start,
  required DateTime end,
}) {
  final counts = <String, int>{};
  var total = 0;
  for (final expense in expenses) {
    if (!isInAdminRange(expense.at, start, end)) continue;
    total++;
    final id = normalizeExpenseCategoryId(expense.category);
    counts[id] = (counts[id] ?? 0) + 1;
  }
  if (total <= 0) return [];
  final ranked = [
    for (final entry in counts.entries)
      CategoryUsageStat(
        categoryId: entry.key,
        count: entry.value,
        percent: (entry.value / total) * 100,
      ),
  ];
  ranked.sort((a, b) {
    final byCount = b.count.compareTo(a.count);
    if (byCount != 0) return byCount;
    return a.categoryId.compareTo(b.categoryId);
  });
  return ranked;
}

int countNewUsers(Iterable<UserModel> users, DateTime start, DateTime end) {
  return reportNewUsers(users, start, end).length;
}

int countActiveUsers(Iterable<UserModel> users, DateTime start, DateTime end) {
  return reportActiveUsers(users, start, end).length;
}

Map<String, int> countEventsByType(
  Iterable<AnalyticsEvent> events,
  DateTime start,
  DateTime end,
) {
  final map = <String, int>{};
  for (final event in events) {
    if (!isInAdminRange(event.at, start, end)) continue;
    map[event.type] = (map[event.type] ?? 0) + 1;
  }
  return map;
}

String feedbackTopicKey(String message) {
  final t = message.toLowerCase();
  if (t.contains('bill') || t.contains('فاتور')) return 'bills';
  if (t.contains('budget') || t.contains('ميزاني')) return 'budget';
  if (t.contains('login') ||
      t.contains('password') ||
      t.contains('دخول') ||
      t.contains('كلمة')) {
    return 'account';
  }
  if (t.contains('food') || t.contains('أكل') || t.contains('سكن') || t.contains('hostel')) {
    return 'hostel';
  }
  return 'other';
}

AdminReportSnapshot buildAdminReportSnapshot({
  required DateTimeRange range,
  required List<UserModel> users,
  required List<BillModel> bills,
  required List<BillerModel> billers,
  required List<BudgetStatRow> budgets,
  required List<ExpenseStatRow> expenses,
  required List<FeedbackModel> feedback,
  required List<AnalyticsEvent> events,
}) {
  final start = range.start;
  final end = range.end;
  final previous = previousEquivalentRange(range);
  final students = [for (final user in users) if (!user.isAdmin) user];
  final studentIds = {for (final user in students) user.uid};
  final studentEvents = [
    for (final event in events)
      if (studentIds.contains(event.uid)) event,
  ];
  final totalUsers = students.length;
  final newUsers = countNewUsers(students, start, end);
  final previousNew = countNewUsers(students, previous.start, previous.end);
  final active = countActiveUsers(students, start, end);
  final inactive = reportInactiveUsers(students, start, end).length;
  final eventCounts = countEventsByType(studentEvents, start, end);
  final loginSessions = eventCounts['login'] ?? 0;
  final homeVisits = eventCounts['page_home'] ?? 0;
  final budgetVisits = eventCounts['page_budget'] ?? 0;
  final billsVisits = eventCounts['page_bills'] ?? 0;
  final transactionVisits = eventCounts['page_transactions'] ?? 0;
  final usageTracked = studentEvents.isNotEmpty;
  final featureUsage = <String, int>{
    'Home': homeVisits,
    'Budget': budgetVisits,
    'Bills': billsVisits,
    'Transactions': transactionVisits,
  };

  final growthDays = <DateTime, int>{};
  var growthDay = DateTime(start.year, start.month, start.day);
  final last = DateTime(end.year, end.month, end.day);
  while (!growthDay.isAfter(last)) {
    growthDays[growthDay] = 0;
    growthDay = growthDay.add(const Duration(days: 1));
  }
  for (final user in students) {
    final created = user.createdAt;
    if (created == null) continue;
    final day = DateTime(created.year, created.month, created.day);
    if (growthDays.containsKey(day)) {
      growthDays[day] = (growthDays[day] ?? 0) + 1;
    }
  }

  var paid = 0;
  var pending = 0;
  final billsByCategory = <String, int>{};
  final billerCounts = <String, int>{};
  final billerNames = <String, String>{
    for (final biller in billers) biller.id: biller.name,
  };
  for (final bill in bills) {
    final when = bill.createdAt ?? bill.dueDate;
    if (!isInAdminRange(when, start, end) &&
        (bill.paidDate == null || !isInAdminRange(bill.paidDate!, start, end))) {
      continue;
    }
    if (bill.isPaid) {
      paid++;
    } else {
      pending++;
    }
    final cat = normalizeExpenseCategoryId(bill.category ?? bill.name);
    billsByCategory[cat] = (billsByCategory[cat] ?? 0) + 1;
    final billerId = (bill.billerId ?? '').trim();
    if (billerId.isNotEmpty && billerNames.containsKey(billerId)) {
      final label = billerNames[billerId]!;
      billerCounts[label] = (billerCounts[label] ?? 0) + 1;
    }
  }

  String? topBiller;
  var topCount = 0;
  for (final entry in billerCounts.entries) {
    if (entry.value > topCount) {
      topCount = entry.value;
      topBiller = entry.key;
    }
  }

  final budgetUserIds = <String>{};
  final budgetCats = <String, int>{};
  var allocatedSum = 0;
  var allocatedCount = 0;
  var exceeded = 0;
  for (final budget in budgets) {
    final when = budget.date;
    if (when != null && !isInAdminRange(when, start, end)) continue;
    budgetUserIds.add(budget.uid);
    allocatedSum += budget.amountBaisa;
    allocatedCount++;
    final cat = (budget.category ?? '').trim();
    if (cat.isNotEmpty) {
      final id = normalizeExpenseCategoryId(cat);
      budgetCats[id] = (budgetCats[id] ?? 0) + 1;
    }
    var used = 0;
    final month = when ?? DateTime(start.year, start.month);
    for (final expense in expenses) {
      if (expense.uid != budget.uid) continue;
      if (expense.at.year != month.year || expense.at.month != month.month) {
        continue;
      }
      if (cat.isEmpty) {
        used += expense.amountBaisa;
      } else if (normalizeExpenseCategoryId(expense.category) ==
          normalizeExpenseCategoryId(cat)) {
        used += expense.amountBaisa;
      }
    }
    if (used > budget.amountBaisa) exceeded++;
  }

  var feedbackTotal = 0;
  var positive = 0;
  var negative = 0;
  var ratingSum = 0;
  final topics = <String, int>{};
  for (final item in feedback) {
    if (!isInAdminRange(item.createdAt, start, end)) continue;
    feedbackTotal++;
    ratingSum += item.rating;
    if (item.rating >= 4) positive++;
    if (item.rating <= 2) negative++;
    final topic = feedbackTopicKey(item.message);
    topics[topic] = (topics[topic] ?? 0) + 1;
  }

  return AdminReportSnapshot(
    range: range,
    previousRange: previous,
    totalUsers: totalUsers,
    newUsers: newUsers,
    activeUsers: active,
    inactiveUsers: inactive < 0 ? 0 : inactive,
    growthPercent: userGrowthPercent(current: newUsers, previous: previousNew),
    previousNewUsers: previousNew,
    loginSessions: loginSessions,
    homeVisits: homeVisits,
    budgetVisits: budgetVisits,
    billsVisits: billsVisits,
    transactionVisits: transactionVisits,
    usageTracked: usageTracked,
    featureUsage: featureUsage,
    userGrowthByDay: [
      for (final entry in growthDays.entries) MapEntry(entry.key, entry.value),
    ],
    totalBills: paid + pending,
    paidBills: paid,
    pendingBills: pending,
    billsByCategory: billsByCategory,
    topBiller: topBiller,
    budgetUsers: budgetUserIds.length,
    averageAllocatedBaisa:
        allocatedCount == 0 ? 0 : (allocatedSum / allocatedCount).round(),
    budgetCategories: budgetCats,
    exceededBudgets: exceeded,
    feedbackTotal: feedbackTotal,
    positiveFeedback: positive,
    negativeFeedback: negative,
    averageRating: feedbackTotal == 0 ? null : ratingSum / feedbackTotal,
    feedbackTopics: topics,
  );
}
