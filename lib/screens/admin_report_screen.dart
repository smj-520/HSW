import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../constants/categories.dart';
import '../models/admin_models.dart';
import '../navigation/app_transitions.dart';
import '../services/admin_services.dart';
import '../services/app_i18n.dart';
import '../services/pdf_service.dart';
import '../theme/app_colors.dart';
import '../utils/admin_report_stats.dart';
import '../widgets/admin_widgets.dart';
import '../widgets/category_status.dart';
import '../widgets/report_widgets.dart';
import '../widgets/responsive_layout.dart';
import './admin_report_users_screen.dart';

class AdminReportScreen extends StatefulWidget {
  const AdminReportScreen({super.key});

  @override
  State<AdminReportScreen> createState() => _AdminReportScreenState();
}

class _AdminReportScreenState extends State<AdminReportScreen> {
  final _userService = AdminUserService();
  final _reportService = ReportService();
  final _pdfService = PdfService();
  bool isLoading = true;
  String errorMessage = '';
  AdminReportPeriod period = AdminReportPeriod.weekly;
  DateTimeRange? customRange;
  List<UserModel> users = [];
  List<ExpenseStatRow> expenses = [];

  @override
  void initState() {
    super.initState();
    loadReport();
  }

  DateTimeRange get selectedRange {
    if (period == AdminReportPeriod.custom && customRange != null) {
      return customRange!;
    }
    return adminPeriodRange(period);
  }

  Future<void> loadReport() async {
    setState(() {
      isLoading = true;
      errorMessage = '';
    });
    try {
      final loadedUsers = await _userService.loadUserList();
      var loadedExpenses = <ExpenseStatRow>[];
      try {
        loadedExpenses = await _reportService.loadExpenseStatRows();
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        users = loadedUsers;
        expenses = loadedExpenses;
        isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        errorMessage = 'Could not load the report. Check Firebase rules.';
      });
    }
  }

  Future<void> pickCustomRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: customRange ?? selectedRange,
    );
    if (picked == null) return;
    setState(() {
      period = AdminReportPeriod.custom;
      customRange = DateTimeRange(
        start: DateTime(picked.start.year, picked.start.month, picked.start.day),
        end: DateTime(picked.end.year, picked.end.month, picked.end.day),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (errorMessage.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(errorMessage, textAlign: TextAlign.center),
        ),
      );
    }

    final range = selectedRange;
    final totalUsers = reportUsersByKind(
      kind: ReportUserKind.total,
      users: users,
      start: range.start,
      end: range.end,
    ).length;
    final newUsers = reportUsersByKind(
      kind: ReportUserKind.newly,
      users: users,
      start: range.start,
      end: range.end,
    ).length;
    final activeUsers = reportUsersByKind(
      kind: ReportUserKind.active,
      users: users,
      start: range.start,
      end: range.end,
    ).length;
    final inactiveUsers = reportUsersByKind(
      kind: ReportUserKind.inactive,
      users: users,
      start: range.start,
      end: range.end,
    ).length;
    final scheme = Theme.of(context).colorScheme;
    final pad = responsivePagePaddingX(MediaQuery.sizeOf(context).width);
    final categoryRows = mostUsedExpenseCategories(
      expenses: expenses,
      start: range.start,
      end: range.end,
    );

    return ResponsiveContent(
      child: RefreshIndicator(
        onRefresh: loadReport,
        child: ListView(
          primary: false,
          padding: EdgeInsets.fromLTRB(pad, 8, pad, 28),
          children: [
            Text(
              AppI18n.t(context, en: 'Overview Reports', ar: 'تقارير عامة'),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              AppI18n.t(
                context,
                en: 'Aggregated app usage. No personal student records.',
                ar: 'استخدام مجمّع للتطبيق. بدون سجلات شخصية للطلاب.',
              ),
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _periodChip(
                  AdminReportPeriod.daily,
                  AppI18n.t(context, en: 'Daily', ar: 'يومي'),
                ),
                _periodChip(
                  AdminReportPeriod.weekly,
                  AppI18n.t(context, en: 'Weekly', ar: 'أسبوعي'),
                ),
                _periodChip(
                  AdminReportPeriod.monthly,
                  AppI18n.t(context, en: 'Monthly', ar: 'شهري'),
                ),
                _periodChip(
                  AdminReportPeriod.custom,
                  AppI18n.t(context, en: 'Custom', ar: 'مخصص'),
                  onTap: pickCustomRange,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${DateFormat('yyyy-MM-dd').format(range.start)} → ${DateFormat('yyyy-MM-dd').format(range.end)}',
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            Text(
              AppI18n.t(context, en: 'User Statistics', ar: 'إحصاءات المستخدمين'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 10),
            StaticCardGrid(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.42,
              children: [
                OverviewStatCard(
                  icon: Icons.groups_outlined,
                  title: AppI18n.t(context, en: 'Total Users', ar: 'إجمالي المستخدمين'),
                  value: '$totalUsers',
                  accent: const Color(0xFF4A90E2),
                  onTap: () => _openList(ReportUserKind.total),
                ),
                OverviewStatCard(
                  icon: Icons.person_add_alt_1_outlined,
                  title: AppI18n.t(context, en: 'New Users', ar: 'مستخدمون جدد'),
                  value: '$newUsers',
                  accent: const Color(0xFF9B59B6),
                  onTap: () => _openList(ReportUserKind.newly),
                ),
                OverviewStatCard(
                  icon: Icons.verified_outlined,
                  title: AppI18n.t(context, en: 'Active Users', ar: 'مستخدمون نشطون'),
                  value: '$activeUsers',
                  accent: const Color(0xFF2E9E5B),
                  onTap: () => _openList(ReportUserKind.active),
                ),
                OverviewStatCard(
                  icon: Icons.hourglass_empty,
                  title: AppI18n.t(context, en: 'Inactive Users', ar: 'غير نشطين'),
                  value: '$inactiveUsers',
                  accent: const Color(0xFFE67E22),
                  onTap: () => _openList(ReportUserKind.inactive),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              AppI18n.t(
                context,
                en: 'Most Used Categories',
                ar: 'أكثر الفئات استخداماً',
              ),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 10),
            _categoryUsageCard(categoryRows, scheme),
            const SizedBox(height: 24),
            Center(
              child: FinancePrimaryButton(
                label: AppI18n.t(context, en: 'Print Report', ar: 'طباعة التقرير'),
                onPressed: isLoading
                    ? null
                    : () => printReport(
                          range: range,
                          totalUsers: totalUsers,
                          newUsers: newUsers,
                          activeUsers: activeUsers,
                          inactiveUsers: inactiveUsers,
                          categories: categoryRows,
                        ),
                expand: true,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _categoryUsageCard(
    List<CategoryUsageStat> rows,
    ColorScheme scheme,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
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
      child: rows.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  AppI18n.t(
                    context,
                    en: 'No expense transactions in this period',
                    ar: 'لا توجد معاملات مصروف في هذه الفترة',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ),
            )
          : Column(
              children: [
                for (var i = 0; i < rows.length; i++)
                  _categoryBar(rows[i], highlight: i == 0, scheme: scheme),
              ],
            ),
    );
  }

  Widget _categoryBar(
    CategoryUsageStat row, {
    required bool highlight,
    required ColorScheme scheme,
  }) {
    final cat = expenseCategoryById(row.categoryId);
    final name = cat?.label(context) ?? row.categoryId;
    final percent = row.percent.clamp(0, 100);
    final barColor = highlight ? AppColors.homeAccent : scheme.primary.withValues(alpha: 0.45);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: CategoryNameLine(
                  name: name,
                  categoryId: row.categoryId,
                  style: TextStyle(
                    fontWeight: highlight ? FontWeight.w800 : FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              Text(
                '${percent.toStringAsFixed(1)}%',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: highlight ? AppColors.homeAccent : scheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 12,
              child: Stack(
                children: [
                  Container(color: scheme.surfaceContainerHighest.withValues(alpha: 0.7)),
                  FractionallySizedBox(
                    widthFactor: (percent / 100).clamp(0.02, 1),
                    child: Container(color: barColor),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> printReport({
    required DateTimeRange range,
    required int totalUsers,
    required int newUsers,
    required int activeUsers,
    required int inactiveUsers,
    required List<CategoryUsageStat> categories,
  }) async {
    final error = await _pdfService.downloadAdminOverview(
      period:
          '${DateFormat('yyyy-MM-dd').format(range.start)} → ${DateFormat('yyyy-MM-dd').format(range.end)}',
      totalUsers: totalUsers,
      newUsers: newUsers,
      activeUsers: activeUsers,
      inactiveUsers: inactiveUsers,
      categories: [
        for (final row in categories)
          (
            name: expenseCategoryById(row.categoryId)?.label(context) ??
                row.categoryId,
            percent: row.percent,
          ),
      ],
    );
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppI18n.t(context, en: 'Report downloaded', ar: 'تم تنزيل التقرير'),
        ),
      ),
    );
  }

  void _openList(ReportUserKind kind) {
    Navigator.of(context).push(
      AppTransitions.fadeSlide(
        AdminReportUsersScreen(kind: kind, range: selectedRange),
      ),
    );
  }

  Widget _periodChip(AdminReportPeriod value, String label, {VoidCallback? onTap}) {
    return ChoiceChip(
      label: Text(label),
      selected: period == value,
      onSelected: (_) {
        if (onTap != null) {
          onTap();
          return;
        }
        setState(() => period = value);
      },
    );
  }
}
