import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/money.dart';
import '../models/home_finance_data.dart';
import '../models/savings_goal.dart';
import '../services/app_i18n.dart';
import '../services/finance_repository.dart';
import '../theme/app_colors.dart';
import '../utils/savings_logic.dart';
import '../widgets/responsive_layout.dart';

class SavingsScreen extends StatefulWidget {
  const SavingsScreen({super.key});

  @override
  State<SavingsScreen> createState() => _SavingsScreenState();
}

class _SavingsScreenState extends State<SavingsScreen> {
  final _repo = FinanceRepository();
  HomeFinanceData _data = HomeFinanceData.empty();
  bool _loading = true;
  bool _busy = false;
  bool _achievedOnly = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  String? get _uid {
    if (Firebase.apps.isEmpty) return null;
    return FirebaseAuth.instance.currentUser?.uid;
  }

  Future<void> _load() async {
    final uid = _uid;
    if (uid == null) {
      setState(() {
        _loading = false;
        _error = AppI18n.ts(en: 'You must be signed in.', ar: 'يجب تسجيل الدخول.');
      });
      return;
    }
    try {
      final data = await _repo.load(uid);
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
        _error = '';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AppI18n.ts(
          en: 'Could not load savings.',
          ar: 'تعذر تحميل الادخار.',
        );
      });
    }
  }

  String _goalName(String? goalId) {
    if (goalId == null || goalId.isEmpty) {
      return AppI18n.ts(en: 'Savings', ar: 'ادخار');
    }
    for (final goal in _data.savingsGoals) {
      if (goal.id == goalId) return goal.name;
    }
    return AppI18n.ts(en: 'Savings', ar: 'ادخار');
  }

  Future<void> _createGoal() async {
    final name = TextEditingController();
    final amount = TextEditingController();
    final description = TextEditingController();
    DateTime? targetDate;
    var localError = '';
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setLocal) {
            return AlertDialog(
              title: Text(AppI18n.t(context, en: 'New savings goal', ar: 'هدف ادخار جديد')),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: name,
                      decoration: InputDecoration(
                        labelText: AppI18n.t(context, en: 'Goal name', ar: 'اسم الهدف'),
                      ),
                    ),
                    TextField(
                      controller: amount,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: AppI18n.t(context, en: 'Target amount (OMR)', ar: 'المبلغ المستهدف (ر.ع)'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: targetDate ?? DateTime.now(),
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(const Duration(days: 3650)),
                          );
                          if (picked != null) setLocal(() => targetDate = picked);
                        },
                        child: Text(
                          targetDate == null
                              ? AppI18n.t(context, en: 'Optional target date', ar: 'تاريخ مستهدف اختياري')
                              : DateFormat('d MMM yyyy').format(targetDate!),
                        ),
                      ),
                    ),
                    TextField(
                      controller: description,
                      decoration: InputDecoration(
                        labelText: AppI18n.t(context, en: 'Optional description', ar: 'وصف اختياري'),
                      ),
                    ),
                    if (localError.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(localError, style: const TextStyle(color: AppColors.error)),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(AppI18n.t(context, en: 'Cancel', ar: 'إلغاء')),
                ),
                TextButton(
                  onPressed: () {
                    final parsed = Money.omrToBaisa(amount.text);
                    if (name.text.trim().isEmpty) {
                      setLocal(() => localError = AppI18n.t(
                        context,
                        en: 'Enter a goal name.',
                        ar: 'أدخل اسم الهدف.',
                      ));
                      return;
                    }
                    if (!parsed.ok || parsed.baisa == null) {
                      setLocal(() => localError = parsed.error ?? AppI18n.t(
                        context,
                        en: 'Amount must be greater than 0.',
                        ar: 'يجب أن يكون المبلغ أكبر من صفر.',
                      ));
                      return;
                    }
                    Navigator.pop(context, true);
                  },
                  child: Text(AppI18n.t(context, en: 'Save', ar: 'حفظ')),
                ),
              ],
            );
          },
        );
      },
    );
    final goalName = name.text.trim();
    final parsed = Money.omrToBaisa(amount.text);
    final note = description.text;
    final date = targetDate;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      name.dispose();
      amount.dispose();
      description.dispose();
    });
    if (saved != true || !parsed.ok || parsed.baisa == null) return;
    await _run(() async {
      final uid = _uid;
      if (uid == null) return;
      await _repo.createSavingsGoal(
        uid: uid,
        name: goalName,
        targetBaisa: parsed.baisa!,
        description: note,
        targetDate: date,
      );
    }, successEn: 'Savings goal created', successAr: 'تم إنشاء هدف الادخار');
  }

  Future<void> _move({required bool deposit, SavingsGoal? preset}) async {
    if (_data.savingsGoals.isEmpty) {
      _toast(
        AppI18n.ts(en: 'Create a savings goal first.', ar: 'أنشئ هدف ادخار أولاً.'),
        error: true,
      );
      return;
    }
    var goalId = preset?.id ?? _data.savingsGoals.first.id;
    final amount = TextEditingController();
    var localError = '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setLocal) {
            return AlertDialog(
              title: Text(
                deposit
                    ? AppI18n.t(context, en: 'Add Saving', ar: 'إضافة ادخار')
                    : AppI18n.t(context, en: 'Withdraw Saving', ar: 'سحب ادخار'),
              ),
              content: SingleChildScrollView(
                child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (deposit)
                    Text(
                      AppI18n.t(
                        context,
                        en: 'Available balance: ${Money.format(_data.totalBalance)}',
                        ar: 'الرصيد المتاح: ${Money.format(_data.totalBalance)}',
                      ),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      AppI18n.t(context, en: 'Savings goal', ar: 'هدف الادخار'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  for (final goal in _data.savingsGoals)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        goal.id == goalId
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        color: AppColors.homeIncome,
                      ),
                      title: Text(goal.name),
                      onTap: () => setLocal(() => goalId = goal.id),
                    ),
                  TextField(
                    controller: amount,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: AppI18n.t(context, en: 'Amount (OMR)', ar: 'المبلغ (ر.ع)'),
                    ),
                  ),
                  if (localError.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(localError, style: const TextStyle(color: AppColors.error)),
                  ],
                ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(AppI18n.t(context, en: 'Cancel', ar: 'إلغاء')),
                ),
                TextButton(
                  onPressed: () {
                    final parsed = Money.omrToBaisa(amount.text);
                    if (!parsed.ok || parsed.baisa == null) {
                      setLocal(() => localError = parsed.error ?? 'Amount must be greater than 0.');
                      return;
                    }
                    SavingsGoal? selected;
                    for (final goal in _data.savingsGoals) {
                      if (goal.id == goalId) selected = goal;
                    }
                    final saved = selected == null
                        ? 0
                        : savedForGoal(selected.id, _data.transactions);
                    final message = deposit
                        ? savingsDepositError(
                            amountBaisa: parsed.baisa!,
                            availableBaisa: _data.totalBalance,
                            remainingBaisa: selected == null
                                ? 0
                                : goalRemainingBaisa(
                                    targetBaisa: selected.targetBaisa,
                                    savedBaisa: saved,
                                  ),
                            hasGoal: selected != null,
                          )
                        : savingsWithdrawError(
                            amountBaisa: parsed.baisa!,
                            savedBaisa: savedForGoal(goalId, _data.transactions),
                            hasGoal: true,
                          );
                    if (message != null) {
                      setLocal(() => localError = message);
                      return;
                    }
                    Navigator.pop(context, true);
                  },
                  child: Text(AppI18n.t(context, en: 'Confirm', ar: 'تأكيد')),
                ),
              ],
            );
          },
        );
      },
    );
    final raw = amount.text;
    final selectedGoal = goalId;
    WidgetsBinding.instance.addPostFrameCallback((_) => amount.dispose());
    if (confirmed != true) return;
    final parsed = Money.omrToBaisa(raw);
    if (!parsed.ok || parsed.baisa == null) return;
    await _run(() async {
      final uid = _uid;
      if (uid == null) return;
      await _repo.addTransaction(
        uid: uid,
        kind: deposit ? TransactionKind.saving : TransactionKind.savingWithdrawal,
        amountBaisa: parsed.baisa!,
        note: _goalName(selectedGoal),
        goalId: selectedGoal,
      );
    }, successEn: deposit ? 'Saving added' : 'Saving withdrawn', successAr: deposit ? 'تمت إضافة الادخار' : 'تم سحب الادخار');
  }

  Future<void> _run(
    Future<void> Function() action, {
    required String successEn,
    required String successAr,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      _toast(AppI18n.ts(en: successEn, ar: successAr));
      await _load();
    } catch (e) {
      if (!mounted) return;
      final raw = e.toString();
      final denied = raw.contains('permission-denied');
      _toast(
        denied
            ? AppI18n.ts(
                en: 'The database rejected this savings change. Nothing was saved.',
                ar: 'رفضت قاعدة البيانات هذا التغيير. لم يُحفظ شيء.',
              )
            : raw.replaceFirst('Invalid argument(s): ', ''),
        error: true,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toast(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: error ? AppColors.error : AppColors.homeSaving,
        content: Text(message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final history = [
      for (final tx in _data.transactions)
        if (tx.kind == TransactionKind.saving ||
            tx.kind == TransactionKind.savingWithdrawal)
          tx,
    ];
    final activeGoals = <SavingsGoal>[];
    final achievedGoals = <SavingsGoal>[];
    for (final goal in _data.savingsGoals) {
      final saved = savedForGoal(goal.id, _data.transactions);
      if (goalIsComplete(savedBaisa: saved, targetBaisa: goal.targetBaisa)) {
        achievedGoals.add(goal);
      } else {
        activeGoals.add(goal);
      }
    }
    final visibleGoals = _achievedOnly ? achievedGoals : activeGoals;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: Material(
              color: Theme.of(context).cardColor,
              shape: const CircleBorder(),
              elevation: 1,
              child: IconButton(
                onPressed: _busy ? null : _createGoal,
                icon: const Icon(Icons.add, color: AppColors.homePrimary),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: AppColors.homeIncome))
            : _error.isNotEmpty
                ? Center(child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(_error, textAlign: TextAlign.center),
                  ))
                : ResponsiveContent(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      children: [
                        Text(
                          AppI18n.t(context, en: 'Savings goals', ar: 'أهداف الادخار'),
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: AppColors.homePrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          AppI18n.t(
                            context,
                            en: 'Total savings ${Money.format(_data.totalSaving)}',
                            ar: 'إجمالي الادخار ${Money.format(_data.totalSaving)}',
                          ),
                          style: const TextStyle(color: AppColors.homeMuted, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            _FilterChip(
                              label: AppI18n.t(
                                context,
                                en: 'Active ${activeGoals.length}',
                                ar: 'نشطة ${activeGoals.length}',
                              ),
                              selected: !_achievedOnly,
                              onTap: () => setState(() => _achievedOnly = false),
                            ),
                            const SizedBox(width: 8),
                            _FilterChip(
                              label: AppI18n.t(
                                context,
                                en: 'Achieved ${achievedGoals.length}',
                                ar: 'محققة ${achievedGoals.length}',
                              ),
                              selected: _achievedOnly,
                              onTap: () => setState(() => _achievedOnly = true),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (visibleGoals.isEmpty)
                          Text(
                            _achievedOnly
                                ? AppI18n.t(
                                    context,
                                    en: 'No achieved goals yet.',
                                    ar: 'لا توجد أهداف محققة بعد.',
                                  )
                                : AppI18n.t(
                                    context,
                                    en: 'No active goals yet. Tap + to create one.',
                                    ar: 'لا توجد أهداف نشطة. اضغط + لإنشاء هدف.',
                                  ),
                            style: const TextStyle(color: AppColors.homeMuted),
                          )
                        else
                          for (final goal in visibleGoals)
                            _GoalCard(
                              goal: goal,
                              savedBaisa: savedForGoal(goal.id, _data.transactions),
                              onDeposit: _busy ? null : () => _move(deposit: true, preset: goal),
                              onWithdraw: _busy ? null : () => _move(deposit: false, preset: goal),
                            ),
                        const SizedBox(height: 8),
                        Text(
                          AppI18n.t(context, en: 'Savings History', ar: 'سجل الادخار'),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.homePrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (history.isEmpty)
                          Text(
                            AppI18n.t(
                              context,
                              en: 'No savings activity yet.',
                              ar: 'لا توجد حركات ادخار بعد.',
                            ),
                            style: const TextStyle(color: AppColors.homeMuted),
                          )
                        else
                          for (final tx in history) _HistoryTile(tx: tx, goalName: _goalName(tx.goalId)),
                      ],
                    ),
                  ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? Colors.white : const Color(0xFFE7E8F2),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: selected ? AppColors.homePrimary : AppColors.homeMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.goal,
    required this.savedBaisa,
    required this.onDeposit,
    required this.onWithdraw,
  });

  final SavingsGoal goal;
  final int savedBaisa;
  final VoidCallback? onDeposit;
  final VoidCallback? onWithdraw;

  @override
  Widget build(BuildContext context) {
    final remaining = goalRemainingBaisa(
      targetBaisa: goal.targetBaisa,
      savedBaisa: savedBaisa,
    );
    final percent = goalProgressPercent(
      savedBaisa: savedBaisa,
      targetBaisa: goal.targetBaisa,
    );
    final complete = goalIsComplete(
      savedBaisa: savedBaisa,
      targetBaisa: goal.targetBaisa,
    );
    final bar = goal.targetBaisa <= 0 ? 0.0 : (savedBaisa / goal.targetBaisa).clamp(0.0, 1.0);
    final overdue = _overdueMonths(goal.targetDate, complete: complete);
    final dateColor = overdue == null ? AppColors.homeMuted : const Color(0xFFE24B4A);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.homePrimary.withValues(alpha: 0.07),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: const Color(0xFFE8F5E9),
                child: Icon(_goalIcon(goal.name), color: AppColors.homePrimary, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.name,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    if (goal.targetDate != null)
                      Text(
                        AppI18n.t(
                          context,
                          en: 'Target: ${DateFormat('MMM d, yyyy').format(goal.targetDate!)}',
                          ar: 'الموعد: ${DateFormat('MMM d, yyyy').format(goal.targetDate!)}',
                        ),
                        style: TextStyle(color: dateColor, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'deposit') onDeposit?.call();
                  if (value == 'withdraw') onWithdraw?.call();
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'deposit',
                    child: Text(AppI18n.t(context, en: 'Deposit', ar: 'إيداع')),
                  ),
                  PopupMenuItem(
                    value: 'withdraw',
                    child: Text(AppI18n.t(context, en: 'Withdraw', ar: 'سحب')),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  Money.format(savedBaisa),
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: AppColors.homePrimary,
                  ),
                ),
              ),
              Text(
                AppI18n.t(
                  context,
                  en: 'goal: ${Money.format(goal.targetBaisa)}',
                  ar: 'الهدف: ${Money.format(goal.targetBaisa)}',
                ),
                style: const TextStyle(color: AppColors.homeMuted, fontSize: 13),
              ),
              const SizedBox(width: 8),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: bar,
              minHeight: 8,
              color: const Color(0xFF3D6BF5),
              backgroundColor: const Color(0xFFE4E7F5),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            AppI18n.t(context, en: '$percent% saved', ar: 'تم ادخار $percent%'),
            style: const TextStyle(color: AppColors.homeMuted, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  AppI18n.t(
                    context,
                    en: 'Left to save: ${Money.format(remaining)}',
                    ar: 'المتبقي: ${Money.format(remaining)}',
                  ),
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
              if (overdue != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEBEE),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _overdueLabel(context, overdue),
                    style: const TextStyle(
                      color: Color(0xFFE24B4A),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          if (goal.description.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(goal.description, style: const TextStyle(color: AppColors.homeMuted, fontSize: 12)),
          ],
        ],
      ),
    );
  }
}

int? _overdueMonths(DateTime? target, {required bool complete}) {
  if (target == null || complete) return null;
  final today = DateTime.now();
  final due = DateTime(target.year, target.month, target.day);
  final start = DateTime(today.year, today.month, today.day);
  if (!due.isBefore(start)) return null;
  var months = (start.year - due.year) * 12 + start.month - due.month;
  if (start.day < due.day) months -= 1;
  return months < 1 ? 0 : months;
}

String _overdueLabel(BuildContext context, int months) {
  if (months <= 0) {
    return AppI18n.t(context, en: 'Overdue', ar: 'متأخر');
  }
  if (months == 1) {
    return AppI18n.t(context, en: '1 month overdue', ar: 'متأخر شهراً');
  }
  return AppI18n.t(context, en: '$months months overdue', ar: 'متأخر $months أشهر');
}

IconData _goalIcon(String name) {
  final n = name.toLowerCase();
  if (n.contains('car') || n.contains('travel') || n.contains('سفر')) return Icons.directions_car_outlined;
  if (n.contains('wedding') || n.contains('زفاف')) return Icons.diamond_outlined;
  if (n.contains('laptop') || n.contains('حاسوب')) return Icons.laptop_mac_outlined;
  if (n.contains('phone') || n.contains('جوال')) return Icons.smartphone_outlined;
  if (n.contains('emergency') || n.contains('طوارئ')) return Icons.health_and_safety_outlined;
  return Icons.savings_outlined;
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.tx, required this.goalName});

  final FinanceTransaction tx;
  final String goalName;

  @override
  Widget build(BuildContext context) {
    final deposit = tx.kind == TransactionKind.saving;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  deposit
                      ? AppI18n.t(context, en: 'Deposit', ar: 'إيداع')
                      : AppI18n.t(context, en: 'Withdrawal', ar: 'سحب'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(goalName, style: const TextStyle(color: AppColors.homeMuted, fontSize: 13)),
                Text(
                  DateFormat('d MMM yyyy, h:mm a').format(tx.createdAt.toLocal()),
                  style: const TextStyle(color: AppColors.homeMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          Text(
            Money.format(tx.amountBaisa),
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: deposit ? AppColors.homeIncome : AppColors.homeExpense,
            ),
          ),
        ],
      ),
    );
  }
}
