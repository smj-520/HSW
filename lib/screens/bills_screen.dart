import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../constants/categories.dart';
import '../services/app_i18n.dart';
import '../services/category_catalog.dart';
import '../services/finance_repository.dart';
import '../theme/app_surfaces.dart';
import '../utils/wallet_tc_logic.dart';
import '../widgets/responsive_layout.dart';
import '../models/bill_model.dart';
import '../widgets/bills_widgets.dart';
import '../widgets/category_status.dart';
import '../services/analytics_service.dart';
import '../services/bill_service.dart';
import '../navigation/app_transitions.dart';
import './add_bill_screen.dart';
import './payment_history_screen.dart';

class BillsScreen extends StatefulWidget {
  const BillsScreen({super.key});

  @override
  State<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends State<BillsScreen> {
  final _billService = BillService();
  final _search = TextEditingController();
  List<BillModel> billList = [];
  bool isLoading = true;
  String errorMessage = '';
  bool showUnpaid = true;
  String searchText = '';
  String? _categoryId;
  DateTime? _fromDate;
  DateTime? _toDate;

  @override
  void initState() {
    super.initState();
    AnalyticsService().log(AnalyticsService.pageBills);
    CategoryCatalog.instance.addListener(_onCatalog);
    CategoryCatalog.instance.start();
    loadBills();
  }

  @override
  void dispose() {
    CategoryCatalog.instance.removeListener(_onCatalog);
    _search.dispose();
    super.dispose();
  }

  void _onCatalog() {
    if (!mounted) return;
    if (_categoryId != null && expenseCategoryById(_categoryId) == null) {
      _categoryId = null;
    }
    setState(() {});
  }

  bool get _hasExtraFilters =>
      (_categoryId ?? '').isNotEmpty || _fromDate != null || _toDate != null;

  void _onSearchChanged(String text) {
    setState(() => searchText = text);
  }

  Future<void> _openFilterSheet() async {
    var draftCategory = _categoryId;
    var draftFrom = _fromDate;
    var draftTo = _toDate;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            bottom: MediaQuery.viewInsetsOf(ctx).bottom + 20,
          ),
          child: StatefulBuilder(
            builder: (ctx, setSheet) {
              final fmt = DateFormat('d MMM yyyy');
              final dateLabel = draftFrom == null && draftTo == null
                  ? AppI18n.t(ctx, en: 'Any due date', ar: 'أي تاريخ استحقاق')
                  : draftFrom == draftTo
                      ? fmt.format(draftFrom!)
                      : '${fmt.format(draftFrom!)} – ${fmt.format(draftTo!)}';
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    AppI18n.t(ctx, en: 'Filter bills', ar: 'تصفية الفواتير'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppI18n.t(ctx, en: 'Category', ar: 'الفئة'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String?>(
                    key: ValueKey(draftCategory),
                    initialValue: draftCategory,
                    isExpanded: true,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Theme.of(ctx).cardColor,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: [
                      DropdownMenuItem<String?>(
                        value: null,
                        child: Text(
                          AppI18n.t(ctx, en: 'All Categories', ar: 'كل الفئات'),
                        ),
                      ),
                      for (final cat in expenseCategories)
                        DropdownMenuItem<String?>(
                          value: cat.id,
                          child: CategoryNameLine(
                            name: cat.label(ctx),
                            categoryId: cat.id,
                            maxLines: 1,
                          ),
                        ),
                    ],
                    onChanged: (id) => setSheet(() => draftCategory = id),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppI18n.t(ctx, en: 'Due date', ar: 'تاريخ الاستحقاق'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDateRangePicker(
                        context: ctx,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
                        initialDateRange: draftFrom != null && draftTo != null
                            ? DateTimeRange(start: draftFrom!, end: draftTo!)
                            : null,
                        helpText: AppI18n.t(
                          ctx,
                          en: 'Filter by due date',
                          ar: 'تصفية حسب تاريخ الاستحقاق',
                        ),
                      );
                      if (picked == null) return;
                      setSheet(() {
                        draftFrom = DateTime(
                          picked.start.year,
                          picked.start.month,
                          picked.start.day,
                        );
                        draftTo = DateTime(
                          picked.end.year,
                          picked.end.month,
                          picked.end.day,
                        );
                      });
                    },
                    icon: const Icon(Icons.calendar_today_outlined, size: 18),
                    label: Text(dateLabel, overflow: TextOverflow.ellipsis),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF1F7A4C),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      TextButton(
                        onPressed: () {
                          setSheet(() {
                            draftCategory = null;
                            draftFrom = null;
                            draftTo = null;
                          });
                          setState(() {
                            _categoryId = null;
                            _fromDate = null;
                            _toDate = null;
                          });
                          Navigator.of(ctx).pop();
                        },
                        child: Text(
                          AppI18n.t(ctx, en: 'Reset', ar: 'إعادة تعيين'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const Spacer(),
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _categoryId = draftCategory;
                            _fromDate = draftFrom;
                            _toDate = draftTo;
                          });
                          Navigator.of(ctx).pop();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF27AE60),
                          foregroundColor: Colors.white,
                        ),
                        child: Text(
                          AppI18n.t(ctx, en: 'Apply', ar: 'تطبيق'),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  String? sessionUid() {
    if (Firebase.apps.isEmpty) return null;
    return FirebaseAuth.instance.currentUser?.uid;
  }

  Future<void> loadBills() async {
    final uid = sessionUid();
    if (uid == null) {
      setState(() {
        isLoading = false;
        errorMessage = 'You must be signed in.';
      });
      return;
    }
    setState(() {
      isLoading = true;
      errorMessage = '';
    });
    try {
      final list = await _billService.loadBillList(uid);
      if (!mounted) return;
      setState(() {
        billList = list;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        errorMessage = 'Could not load bills. Check Firebase rules.';
      });
    }
  }

  Future<void> openAddBill() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const AddBillScreen()),
    );
    await loadBills();
  }

  Future<void> markBillAsPaid(BillModel bill) async {
    if (bill.isPaid) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(
            AppI18n.t(
              context,
              en: 'Are you sure you want to mark this bill as paid?',
              ar: 'هل أنت متأكد أنك تريد تعليم هذه الفاتورة كمدفوعة؟',
            ),
          ),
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
    if (ok != true) return;
    final uid = sessionUid();
    if (uid == null) return;
    final wallet = await FinanceRepository().load(uid);
    final payError = payBillError(
      balanceBaisa: wallet.totalBalance,
      bill: bill,
    );
    if (payError != null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(payError)));
      return;
    }
    final error = await _billService.markBillAsPaid(uid: uid, bill: bill);
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppI18n.t(context, en: 'Bill marked as paid', ar: 'تم تعليم الفاتورة كمدفوعة')),
      ),
    );
    setState(() => showUnpaid = false);
    await loadBills();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _billService.filterBills(
      billList: billList,
      searchText: searchText,
      categoryId: _categoryId,
      fromDate: _fromDate,
      toDate: _toDate,
    );
    final unpaidBills = _billService.unpaidBills(filtered);
    final paidBills = _billService.paidBills(filtered);
    final queryActive = searchText.trim().isNotEmpty || _hasExtraFilters;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        centerTitle: true,
        title: Text(AppI18n.t(context, en: 'Bills', ar: 'الفواتير')),
      ),
      body: SafeArea(
        child: isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFF27AE60)),
              )
            : errorMessage.isNotEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(errorMessage, textAlign: TextAlign.center),
                    ),
                  )
                : ResponsiveContent(
                child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
                        child: _UnpaidPaidToggle(
                          showUnpaid: showUnpaid,
                          onChanged: (value) => setState(() => showUnpaid = value),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: SearchBox(
                          controller: _search,
                          onChanged: _onSearchChanged,
                          onFilterTap: _openFilterSheet,
                          filtersActive: _hasExtraFilters,
                        ),
                      ),
                      Expanded(
                        child: showUnpaid
                            ? _unpaidList(unpaidBills, queryActive)
                            : _paidList(paidBills, queryActive),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.of(context).push(
                                AppTransitions.fadeSlide(
                                  const PaymentHistoryScreen(),
                                ),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF1F7A4C),
                              side: const BorderSide(color: Color(0xFF27AE60)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(28),
                              ),
                            ),
                            child: Text(
                              AppI18n.t(
                                context,
                                en: 'View Payment History',
                                ar: 'عرض سجل المدفوعات',
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: openAddBill,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF27AE60),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(28),
                              ),
                            ),
                            child: Text(
                              AppI18n.t(context, en: 'Add Bill', ar: 'إضافة فاتورة'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
      ),
    );
  }

  Widget _unpaidList(List<BillModel> unpaidBills, bool queryActive) {
    if (unpaidBills.isEmpty) {
      return Center(
        child: Text(
          queryActive
              ? AppI18n.t(
                  context,
                  en: 'No matching bills found.',
                  ar: 'لا توجد فواتير مطابقة.',
                )
              : billsEmptyMessage(
                  search: searchText,
                  showUnpaid: true,
                  allBills: billList,
                  visibleBills: unpaidBills,
                ),
          style: const TextStyle(color: Colors.grey, fontSize: 15),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(
          AppI18n.t(context, en: 'Unpaid Bills', ar: 'فواتير غير مدفوعة'),
          style: TextStyle(fontWeight: FontWeight.w700, color: Colors.grey),
        ),
        const SizedBox(height: 12),
        for (final bill in unpaidBills)
          UnpaidBillCard(
            bill: bill,
            onMarkPaid: () => markBillAsPaid(bill),
          ),
      ],
    );
  }

  Widget _paidList(List<BillModel> paidBills, bool queryActive) {
    if (paidBills.isEmpty) {
      return Center(
        child: Text(
          queryActive
              ? AppI18n.t(
                  context,
                  en: 'No matching bills found.',
                  ar: 'لا توجد فواتير مطابقة.',
                )
              : billsEmptyMessage(
                  search: searchText,
                  showUnpaid: false,
                  allBills: billList,
                  visibleBills: paidBills,
                ),
          style: const TextStyle(color: Colors.grey, fontSize: 15),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(
          AppI18n.t(context, en: 'Paid Bills', ar: 'فواتير مدفوعة'),
          style: TextStyle(fontWeight: FontWeight.w700, color: Colors.grey),
        ),
        const SizedBox(height: 12),
        for (final bill in paidBills) PaidBillCard(bill: bill),
      ],
    );
  }
}

class _UnpaidPaidToggle extends StatelessWidget {
  const _UnpaidPaidToggle({
    required this.showUnpaid,
    required this.onChanged,
  });

  final bool showUnpaid;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppSurfaces.isDark(context)
            ? Theme.of(context).colorScheme.surfaceContainerHighest
            : const Color(0xFFEFEDE8),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          Expanded(
            child: _pill(
              label: AppI18n.t(context, en: 'Unpaid', ar: 'غير مدفوعة'),
              selected: showUnpaid,
              onTap: () => onChanged(true),
            ),
          ),
          Expanded(
            child: _pill(
              label: AppI18n.t(context, en: 'Paid', ar: 'مدفوعة'),
              selected: !showUnpaid,
              onTap: () => onChanged(false),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF27AE60) : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : Colors.grey,
          ),
        ),
      ),
    );
  }
}
