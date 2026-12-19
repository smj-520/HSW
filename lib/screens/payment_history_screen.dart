import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../constants/biller_categories.dart';
import '../constants/categories.dart';
import '../models/bill_model.dart';
import '../navigation/app_transitions.dart';
import '../services/app_i18n.dart';
import '../services/bill_service.dart';
import '../services/category_catalog.dart';
import '../utils/formatters.dart';
import '../widgets/category_status.dart';
import '../widgets/responsive_layout.dart';

class PaymentHistoryScreen extends StatefulWidget {
  const PaymentHistoryScreen({super.key});

  @override
  State<PaymentHistoryScreen> createState() => _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends State<PaymentHistoryScreen> {
  final _billService = BillService();
  List<BillModel> _bills = [];
  bool _loading = true;
  String _error = '';
  String? _categoryId;
  DateTime? _fromDate;
  DateTime? _toDate;
  bool _newestFirst = true;

  @override
  void initState() {
    super.initState();
    CategoryCatalog.instance.addListener(_onCatalog);
    CategoryCatalog.instance.start();
    _load();
  }

  @override
  void dispose() {
    CategoryCatalog.instance.removeListener(_onCatalog);
    super.dispose();
  }

  void _onCatalog() {
    if (!mounted) return;
    if (_categoryId != null && expenseCategoryById(_categoryId) == null) {
      _categoryId = null;
    }
    setState(() {});
  }

  String? _uid() {
    if (Firebase.apps.isEmpty) return null;
    return FirebaseAuth.instance.currentUser?.uid;
  }

  bool get _hasFilters =>
      (_categoryId ?? '').isNotEmpty || _fromDate != null || _toDate != null;

  Future<void> _load() async {
    final uid = _uid();
    if (uid == null) {
      setState(() {
        _loading = false;
        _error = 'You must be signed in.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final list = await _billService.loadBillList(uid);
      if (!mounted) return;
      setState(() {
        _bills = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load bills. Check Firebase rules.';
      });
    }
  }

  void _clearFilters() {
    setState(() {
      _categoryId = null;
      _fromDate = null;
      _toDate = null;
      _newestFirst = true;
    });
  }

  Future<void> _pickPaymentDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: _fromDate != null && _toDate != null
          ? DateTimeRange(start: _fromDate!, end: _toDate!)
          : null,
      helpText: AppI18n.t(
        context,
        en: 'Filter by payment date',
        ar: 'تصفية حسب تاريخ الدفع',
      ),
    );
    if (picked == null) return;
    setState(() {
      _fromDate = DateTime(
        picked.start.year,
        picked.start.month,
        picked.start.day,
      );
      _toDate = DateTime(picked.end.year, picked.end.month, picked.end.day);
    });
  }

  void _openDetails(BillModel bill) {
    Navigator.of(context).push(
      AppTransitions.fadeSlide(PaymentHistoryDetailsScreen(bill: bill)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = applyPaymentHistoryFilters(
      billList: _bills,
      categoryId: _categoryId,
      fromDate: _fromDate,
      toDate: _toDate,
      newestFirst: _newestFirst,
    );

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        centerTitle: true,
        title: Text(
          AppI18n.t(context, en: 'Payment History', ar: 'سجل المدفوعات'),
        ),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFF27AE60)),
              )
            : _error.isNotEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(_error, textAlign: TextAlign.center),
                    ),
                  )
                : ResponsiveContent(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                          child: Text(
                            AppI18n.t(
                              context,
                              en: 'View all your previous bill payments.',
                              ar: 'اعرض جميع مدفوعات فواتيرك السابقة.',
                            ),
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                          child: Row(
                            children: [
                              Expanded(child: _categoryDropdown()),
                              const SizedBox(width: 8),
                              _dateButton(),
                              if (_fromDate != null || _toDate != null)
                                IconButton(
                                  tooltip: AppI18n.t(
                                    context,
                                    en: 'Clear date',
                                    ar: 'مسح التاريخ',
                                  ),
                                  onPressed: () => setState(() {
                                    _fromDate = null;
                                    _toDate = null;
                                  }),
                                  icon: const Icon(Icons.close, size: 20),
                                ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                          child: Row(
                            children: [
                              ChoiceChip(
                                label: Text(
                                  AppI18n.t(
                                    context,
                                    en: 'Newest',
                                    ar: 'الأحدث',
                                  ),
                                ),
                                selected: _newestFirst,
                                onSelected: (_) =>
                                    setState(() => _newestFirst = true),
                              ),
                              const SizedBox(width: 8),
                              ChoiceChip(
                                label: Text(
                                  AppI18n.t(
                                    context,
                                    en: 'Oldest',
                                    ar: 'الأقدم',
                                  ),
                                ),
                                selected: !_newestFirst,
                                onSelected: (_) =>
                                    setState(() => _newestFirst = false),
                              ),
                              const Spacer(),
                              if (_hasFilters || !_newestFirst)
                                TextButton(
                                  onPressed: _clearFilters,
                                  child: Text(
                                    AppI18n.t(
                                      context,
                                      en: 'Clear Filters',
                                      ar: 'مسح التصفية',
                                    ),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF27AE60),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Expanded(child: _list(visible)),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _categoryDropdown() {
    return DropdownButtonFormField<String?>(
      key: ValueKey(_categoryId),
      initialValue: _categoryId,
      isExpanded: true,
      decoration: InputDecoration(
        filled: true,
        fillColor: Theme.of(context).cardColor,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide.none,
        ),
      ),
      hint: Text(
        AppI18n.t(context, en: 'All Categories', ar: 'كل الفئات'),
        overflow: TextOverflow.ellipsis,
      ),
      items: [
        DropdownMenuItem<String?>(
          value: null,
          child: Text(
            AppI18n.t(context, en: 'All Categories', ar: 'كل الفئات'),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        for (final cat in expenseCategories)
          DropdownMenuItem<String?>(
            value: cat.id,
            child: CategoryNameLine(
              name: cat.label(context),
              categoryId: cat.id,
              maxLines: 1,
            ),
          ),
      ],
      onChanged: (id) => setState(() => _categoryId = id),
    );
  }

  Widget _dateButton() {
    final hasRange = _fromDate != null && _toDate != null;
    final fmt = DateFormat('d MMM');
    final label = !hasRange
        ? AppI18n.t(context, en: 'Payment date', ar: 'تاريخ الدفع')
        : (_fromDate == _toDate
            ? fmt.format(_fromDate!)
            : '${fmt.format(_fromDate!)} – ${fmt.format(_toDate!)}');
    return OutlinedButton.icon(
      onPressed: _pickPaymentDateRange,
      icon: const Icon(Icons.calendar_today_outlined, size: 18),
      label: Text(label, overflow: TextOverflow.ellipsis),
      style: OutlinedButton.styleFrom(
        foregroundColor: hasRange ? const Color(0xFF27AE60) : Colors.grey[700],
        side: BorderSide(
          color: hasRange ? const Color(0xFF27AE60) : Colors.transparent,
        ),
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
    );
  }

  Widget _list(List<BillModel> visible) {
    final paidCount = [for (final b in _bills) if (b.isPaid) b].length;
    if (paidCount == 0) {
      return const _EmptyHistory();
    }
    if (visible.isEmpty) {
      return Center(
        child: Text(
          AppI18n.t(
            context,
            en: 'No bills found matching your filters.',
            ar: 'لا توجد فواتير تطابق التصفية.',
          ),
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.grey, fontSize: 15),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: visible.length,
        itemBuilder: (context, index) {
          final bill = visible[index];
          return _HistoryCard(
            bill: bill,
            onTap: () => _openDetails(bill),
          );
        },
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 56,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              AppI18n.t(
                context,
                en: 'No Payment History Yet',
                ar: 'لا يوجد سجل مدفوعات بعد',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              AppI18n.t(
                context,
                en:
                    'You haven’t made any payments yet. Your paid bills will appear here.',
                ar: 'لم تدفع أي فاتورة بعد. ستظهر فواتيرك المدفوعة هنا.',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey, fontSize: 14, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.bill, required this.onTap});

  final BillModel bill;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final locale = AppI18n.isArabic(context) ? 'ar' : 'en';
    final category = localizedBillerCategory(context, bill.category);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bill.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${AppI18n.t(context, en: 'Paid on', ar: 'دُفعت في')} : ${DateFormat('d MMM yyyy', locale).format(bill.paymentDate)}',
                      style: const TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                    if (category.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        category,
                        style: const TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      formatOmr(bill.amountBaisa),
                      style: const TextStyle(
                        color: Color(0xFF27AE60),
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  const Icon(Icons.check_circle, color: Color(0xFF27AE60), size: 22),
                  const SizedBox(height: 2),
                  Text(
                    AppI18n.t(context, en: 'Paid', ar: 'مدفوعة'),
                    style: const TextStyle(
                      color: Color(0xFF27AE60),
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PaymentHistoryDetailsScreen extends StatelessWidget {
  const PaymentHistoryDetailsScreen({super.key, required this.bill});

  final BillModel bill;

  @override
  Widget build(BuildContext context) {
    final locale = AppI18n.isArabic(context) ? 'ar' : 'en';
    final category = localizedBillerCategory(context, bill.category);
    final scheme = Theme.of(context).colorScheme;

    Widget row(String label, String value) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 14,
                ),
              ),
            ),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        centerTitle: true,
        title: Text(
          AppI18n.t(context, en: 'Payment details', ar: 'تفاصيل الدفع'),
        ),
      ),
      body: SafeArea(
        child: ResponsiveContent(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    row(
                      AppI18n.t(context, en: 'Bill name', ar: 'اسم الفاتورة'),
                      bill.name,
                    ),
                    row(
                      AppI18n.t(context, en: 'Amount paid', ar: 'المبلغ المدفوع'),
                      formatOmr(bill.amountBaisa),
                    ),
                    if (category.trim().isNotEmpty)
                      row(
                        AppI18n.t(context, en: 'Category', ar: 'الفئة'),
                        category,
                      ),
                    row(
                      AppI18n.t(context, en: 'Payment date', ar: 'تاريخ الدفع'),
                      DateFormat('d MMM yyyy', locale).format(bill.paymentDate),
                    ),
                    row(
                      AppI18n.t(context, en: 'Due date', ar: 'تاريخ الاستحقاق'),
                      DateFormat('d MMM yyyy', locale).format(bill.dueDate),
                    ),
                    row(
                      AppI18n.t(context, en: 'Status', ar: 'الحالة'),
                      AppI18n.t(context, en: 'Paid', ar: 'مدفوعة'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
