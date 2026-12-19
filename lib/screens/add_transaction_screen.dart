import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../constants/biller_categories.dart';
import '../models/admin_models.dart';
import '../services/admin_services.dart';
import '../widgets/budget_widgets.dart';
import '../core/budget_calculator.dart';
import '../core/money.dart';
import '../models/home_finance_data.dart';
import '../services/app_i18n.dart';
import '../services/budget_service.dart';
import '../services/category_catalog.dart';
import '../services/finance_repository.dart';
import '../theme/app_colors.dart';
import '../utils/amount_validator.dart';
import '../utils/formatters.dart';
import '../utils/wallet_tc_logic.dart';
import '../widgets/home_widgets.dart';
import '../widgets/primary_action_button.dart';
import '../widgets/responsive_layout.dart';

String? _sessionUid() {
  if (Firebase.apps.isEmpty) return null;
  return FirebaseAuth.instance.currentUser?.uid;
}

class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({
    super.key,
    required this.kind,
    this.existingId,
    this.existingAmountBaisa,
    this.existingNote,
  });

  final TransactionKind kind;
  final String? existingId;
  final int? existingAmountBaisa;
  final String? existingNote;

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  bool _saving = false;
  String? _error;
  List<BillerModel> billerList = [];
  String? selectedBillerId;
  String? selectedBudgetCategory;
  StreamSubscription<List<BillerModel>>? _billerSub;

  @override
  void initState() {
    super.initState();
    if (widget.existingAmountBaisa != null && widget.existingAmountBaisa! > 0) {
      _amount.text = Money.baisaToOmr(widget.existingAmountBaisa!);
    }
    if (widget.existingNote != null) {
      _note.text = widget.existingNote!;
      
    }
    CategoryCatalog.instance.addListener(_onCatalog);
    CategoryCatalog.instance.start();
    if (widget.kind == TransactionKind.expense) {
      _billerSub = BillerService().watchBillerList().listen(
        (list) {
          if (!mounted) return;
          setState(() {
            billerList = list;
            if (selectedBillerId != null &&
                !list.any((b) => b.id == selectedBillerId)) {
              selectedBillerId = null;
            }
          });
        },
        onError: (_) {},
      );
    }
  }

  void _onCatalog() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    CategoryCatalog.instance.removeListener(_onCatalog);
    _billerSub?.cancel();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  BillerModel? get _selectedBiller {
    for (final biller in billerList) {
      if (biller.id == selectedBillerId) return biller;
    }
    return null;
  }

  Color get _accent {
    switch (widget.kind) {
      case TransactionKind.expense:
        return AppColors.homeExpense;
      case TransactionKind.income:
        return AppColors.homeIncome;
      case TransactionKind.saving:
      case TransactionKind.savingWithdrawal:
        return AppColors.homeSaving;
    }
  }

  Future<void> _save() async {
    final parsed = parseAmountField(_amount.text);
    if (parsed.error != null) {
      setState(() => _error = parsed.error);
      return;
    }
    final baisa = parsed.baisa!;
    final uid = _sessionUid();
    if (uid == null) {
      setState(() => _error = 'You must be signed in to save');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final wallet = await FinanceRepository().load(uid);
      final moveError = moneyMoveError(
        kind: widget.kind,
        amountBaisa: baisa,
        balanceBaisa: wallet.totalBalance,
        category: selectedBudgetCategory,
        requireCategory: widget.kind == TransactionKind.expense,
      );
      if (moveError != null) {
        if (!mounted) return;
        setState(() {
          _saving = false;
          _error = moveError;
        });
        return;
      }
      final budgets = await BudgetService().loadBudgetList(uid);
      final calc = BudgetCalculator.fromMonth(
        transactions: wallet.transactions,
        budgets: budgets,
        month: DateTime.now(),
      );
      var newIncome = calc.income;
      var newBalance = calc.totalBalance;
      if (widget.kind == TransactionKind.income) {
        final delta = widget.existingId == null
            ? baisa
            : baisa - (widget.existingAmountBaisa ?? 0);
        newIncome += delta;
        newBalance += delta;
      } else {
        newBalance -= baisa;
      }
      if (calc.needsConstraintWarning(
        newMonthlyIncomeBaisa: newIncome,
        newTotalBalanceBaisa: newBalance,
      )) {
        if (!mounted) return;
        final overByIncome = calc.totalAllocated - newIncome;
        final overByBalance = calc.totalRemainingBudget - newBalance;
        var overBy = 0;
        if (overByIncome > overBy) overBy = overByIncome;
        if (overByBalance > overBy) overBy = overByBalance;
        final ok = await showDialog<bool>(
          context: context,
          builder: (context) {
            return AlertDialog(
              title: Text(
                AppI18n.t(
                  context,
                  en: 'This change would exceed your budgets',
                  ar: 'هذا التغيير يتجاوز الميزانيات',
                ),
              ),
              content: Text(BudgetCalculator.overAllocatedBanner(overBy)),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(AppI18n.t(context, en: 'Cancel', ar: 'إلغاء')),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: Text(AppI18n.t(context, en: 'Save anyway', ar: 'حفظ على أي حال')),
                ),
              ],
            );
          },
        );
        if (ok != true) {
          if (!mounted) return;
          setState(() => _saving = false);
          return;
        }
      }
      if (widget.kind == TransactionKind.expense && selectedBillerId != null) {
        final latest = await BillerService().fetchBiller(selectedBillerId!);
        final cap = latest?.amountBaisa ?? 0;
        if (exceedsBillerCap(amountBaisa: baisa, capBaisa: cap)) {
          if (!mounted) return;
          setState(() {
            _saving = false;
            _error = billerCapExceededMessage(
              displayBillerCapBaisa(amountBaisa: baisa, capBaisa: cap),
            );
          });
          return;
        }
      }
      if (widget.existingId != null) {
        await FinanceRepository().updateTransaction(
          uid: uid,
          id: widget.existingId!,
          kind: widget.kind,
          amountBaisa: baisa,
          note: _note.text,
          category: widget.kind == TransactionKind.expense
              ? selectedBudgetCategory
              : null,
        );
      } else {
        await FinanceRepository().addTransaction(
          uid: uid,
          kind: widget.kind,
          amountBaisa: baisa,
          note: _note.text,
          category: widget.kind == TransactionKind.expense
              ? selectedBudgetCategory
              : null,
        );
      }
      if (widget.kind == TransactionKind.expense && selectedBillerId != null) {
        final latest = await BillerService().fetchBiller(selectedBillerId!);
        await ReportService().addPayment(
          uid: uid,
          billerId: selectedBillerId!,
          billerName: latest?.name ?? '',
          amountBaisa: baisa,
        );
      }
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop(true);
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: _accent,
          content: Text('${widget.kind.addTitle} saved'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(widget.kind.addTitle),
      ),
      body: ResponsiveContent(
      child: ListView(
        padding: EdgeInsets.all(responsivePagePaddingX(MediaQuery.sizeOf(context).width).clamp(16, 28)),
        children: [
          Text(
            AppI18n.t(context, en: 'Amount (OMR)', ar: 'المبلغ (ر.ع)'),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _amount,
            enabled: !_saving,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(hintText: '0.000'),
          ),
          const SizedBox(height: 16),
          if (widget.kind == TransactionKind.expense) ...[
            Text(AppI18n.t(context, en: 'Budget category (optional)', ar: 'فئة الميزانية (اختياري)')),
            const SizedBox(height: 8),
            CategoryDropdown(
              selectedId: selectedBudgetCategory,
              includeNone: true,
              onChanged: _saving
                  ? (_) {}
                  : (id) => setState(() => selectedBudgetCategory = id),
            ),
            const SizedBox(height: 16),
          ],
          if (widget.kind == TransactionKind.expense && billerList.isNotEmpty) ...[
            Text(
              AppI18n.t(
                context,
                en: 'Biller (optional, for the admin report)',
                ar: 'الجهة (اختياري، لتقرير المسؤول)',
              ),
            ),
            DropdownButton<String>(
              isExpanded: true,
              value: selectedBillerId,
              hint: Text(AppI18n.t(context, en: 'None', ar: 'بدون')),
              items: [
                for (final biller in billerList)
                  DropdownMenuItem(
                    value: biller.id,
                    child: Text(
                      '${biller.name} (${formatOmr(biller.amountBaisa)})',
                    ),
                  ),
              ],
              onChanged: _saving
                  ? null
                  : (id) => setState(() => selectedBillerId = id),
            ),
            if (_selectedBiller != null) ...[
              const SizedBox(height: 8),
              Text(
                AppI18n.t(
                  context,
                  en:
                      'Max ${_selectedBiller!.amountBaisa > 0 ? formatOmr(_selectedBiller!.amountBaisa) : '0.000 OMR'} for this biller',
                  ar:
                      'الحد ${_selectedBiller!.amountBaisa > 0 ? formatOmr(_selectedBiller!.amountBaisa) : '0.000 OMR'} لهذه الجهة',
                ),
              ),
            ],
            const SizedBox(height: 16),
          ],
          TextField(
            controller: _note,
            enabled: !_saving,
            decoration: InputDecoration(
              hintText: AppI18n.t(context, en: 'Note (optional)', ar: 'ملاحظة (اختياري)'),
              labelText: AppI18n.t(context, en: 'Note', ar: 'ملاحظة'),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: AppColors.homeExpense)),
          ],
          const SizedBox(height: 24),
          PrimaryActionButton(
            label: widget.kind.localizedAddTitle(context),
            isLoading: _saving,
            onPressed: _saving ? null : _save,
          ),
        ],
      ),
      ),
    );
  }
}

class AddTransactionPickerSheet extends StatelessWidget {
  const AddTransactionPickerSheet({super.key, required this.onSelected});

  final ValueChanged<TransactionKind> onSelected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.outline,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.homeExpense,
                child: Icon(Icons.remove, color: Colors.white),
              ),
              title: Text(AppI18n.t(context, en: 'Add Expense', ar: 'إضافة مصروف')),
              onTap: () => onSelected(TransactionKind.expense),
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.homeIncome,
                child: Icon(Icons.add, color: Colors.white),
              ),
              title: Text(AppI18n.t(context, en: 'Add Income', ar: 'إضافة دخل')),
              onTap: () => onSelected(TransactionKind.income),
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFF3A3A3A),
                child: Icon(Icons.savings_rounded, color: Colors.white),
              ),
              title: Text(AppI18n.t(context, en: 'Add Saving', ar: 'إضافة ادخار')),
              onTap: () => onSelected(TransactionKind.saving),
            ),
          ],
        ),
      ),
    );
  }
}
