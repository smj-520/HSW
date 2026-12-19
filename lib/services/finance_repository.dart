import 'package:firebase_database/firebase_database.dart';

import '../constants/categories.dart';
import '../core/finance_calculator.dart';
import '../core/transaction_validator.dart';
import '../models/home_finance_data.dart';
import '../models/savings_goal.dart';
import '../utils/savings_logic.dart';

class FinanceRepository {
  FinanceRepository({FirebaseDatabase? database})
      : _root = (database ?? FirebaseDatabase.instance).ref('finance');

  final DatabaseReference _root;

  Stream<HomeFinanceData> watch(String uid) {
    return _root.child(uid).onValue.map((event) {
      return _parse(event.snapshot.value);
    });
  }

  Future<HomeFinanceData> load(String uid) async {
    final snapshot = await _root.child(uid).get();
    return _parse(snapshot.value);
  }

  Future<String> addTransaction({
    required String uid,
    required TransactionKind kind,
    required int amountBaisa,
    String note = '',
    String? category,
    DateTime? date,
    String? billerId,
    String? goalId,
  }) async {
    if (amountBaisa <= 0) {
      throw ArgumentError('Enter an amount greater than 0');
    }
    final current = await load(uid);
    final check = TransactionValidator(
      FinanceCalculator.fromFinance(current.transactions),
    ).validateAdd(
      kind: kind.storageName,
      amountBaisa: amountBaisa,
      category: category,
    );
    if (!check.ok) {
      throw ArgumentError(check.message);
    }
    final linkedGoal = goalId?.trim() ?? '';
    if (linkedGoal.isNotEmpty &&
        (kind == TransactionKind.saving ||
            kind == TransactionKind.savingWithdrawal)) {
      final message = kind == TransactionKind.saving
          ? savingsDepositError(
              amountBaisa: amountBaisa,
              availableBaisa: current.totalBalance,
              remainingBaisa: _goalRemaining(current, linkedGoal),
              hasGoal: _goalById(current, linkedGoal) != null,
            )
          : savingsWithdrawError(
              amountBaisa: amountBaisa,
              savedBaisa: savedForGoal(linkedGoal, current.transactions),
              hasGoal: true,
            );
      if (message != null) throw ArgumentError(message);
    }
    final when = date ?? DateTime.now();
    final storedKind = kind == TransactionKind.savingWithdrawal
        ? TransactionKind.saving.storageName
        : kind.storageName;
    final row = <String, Object>{
      'kind': storedKind,
      'amountBaisa': amountBaisa,
      'note': note.trim(),
      'createdAt': when.toUtc().toIso8601String(),
    };
    if (kind == TransactionKind.saving ||
        kind == TransactionKind.savingWithdrawal) {
      row['direction'] =
          kind == TransactionKind.savingWithdrawal ? 'withdrawal' : 'deposit';
    }
    final cat = category?.trim();
    if (kind == TransactionKind.expense && cat != null && cat.isNotEmpty) {
      if (isCategoryUnavailable(normalizeExpenseCategoryId(cat))) {
        throw ArgumentError('This category is no longer available.');
      }
      row['category'] = cat;
    }
    final goal = goalId?.trim() ?? '';
    if ((kind == TransactionKind.saving ||
            kind == TransactionKind.savingWithdrawal) &&
        goal.isNotEmpty) {
      row['goalId'] = goal;
    }
    final biller = billerId?.trim() ?? '';
    if (biller.isNotEmpty) {
      row['billerId'] = biller;
      row['userId'] = uid;
    }
    final ref = _root.child(uid).child('transactions').push();
    await ref.set(row);
    return ref.key ?? '';
  }

  Future<void> deleteTransaction({
    required String uid,
    required String id,
  }) async {
    final current = await load(uid);
    CalcTx? old;
    for (final tx in current.transactions) {
      if (tx.id == id) {
        old = CalcTx.fromFinance(tx);
        break;
      }
    }
    if (old != null) {
      final check = TransactionValidator(
        FinanceCalculator.fromFinance(current.transactions),
      ).validateDelete(old);
      if (!check.ok) {
        throw ArgumentError(check.message);
      }
    }
    await _root.child(uid).child('transactions').child(id).remove();
  }

  Future<void> updateTransaction({
    required String uid,
    required String id,
    required TransactionKind kind,
    required int amountBaisa,
    String note = '',
    String? category,
  }) {
    if (amountBaisa <= 0) {
      return Future.error(ArgumentError('Enter an amount greater than 0'));
    }
    return load(uid).then((current) {
      CalcTx? old;
      for (final tx in current.transactions) {
        if (tx.id == id) {
          old = CalcTx.fromFinance(tx);
          break;
        }
      }
      final validator = TransactionValidator(
        FinanceCalculator.fromFinance(current.transactions),
      );
      final check = old == null
          ? validator.validateAdd(
              kind: kind.storageName,
              amountBaisa: amountBaisa,
              category: category,
            )
          : validator.validateEdit(
              old: old,
              kind: kind.storageName,
              amountBaisa: amountBaisa,
              category: category,
            );
      if (!check.ok) {
        return Future<void>.error(ArgumentError(check.message));
      }
      return _writeUpdate(
        uid: uid,
        id: id,
        kind: kind,
        amountBaisa: amountBaisa,
        note: note,
        category: category,
      );
    });
  }

  Future<void> _writeUpdate({
    required String uid,
    required String id,
    required TransactionKind kind,
    required int amountBaisa,
    String note = '',
    String? category,
  }) {
    final row = <String, Object?>{
      'kind': kind.storageName,
      'amountBaisa': amountBaisa,
      'note': note.trim(),
    };
    final cat = category?.trim();
    if (kind == TransactionKind.expense && cat != null && cat.isNotEmpty) {
      row['category'] = cat;
    } else {
      row['category'] = null;
    }
    return _root.child(uid).child('transactions').child(id).update(row);
  }

  Future<String> createSavingsGoal({
    required String uid,
    required String name,
    required int targetBaisa,
    String description = '',
    DateTime? targetDate,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Enter a goal name');
    }
    final targetError = savingsGoalTargetError(targetBaisa);
    if (targetError != null) {
      throw ArgumentError(targetError);
    }
    final row = <String, Object>{
      'name': trimmed,
      'targetBaisa': targetBaisa,
      'description': description.trim(),
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    };
    if (targetDate != null) {
      row['targetDate'] = DateTime(
        targetDate.year,
        targetDate.month,
        targetDate.day,
      ).toIso8601String();
    }
    final ref = _root.child(uid).child('savingsGoals').push();
    await ref.set(row);
    return ref.key ?? '';
  }

  Future<void> addBill({
    required String uid,
    required String name,
    required DateTime dueDate,
    BillKind? kind,
  }) {
    final trimmed = name.trim();
    return _root.child(uid).child('bills').push().set({
      'name': trimmed,
      'dueDate': DateTime(dueDate.year, dueDate.month, dueDate.day)
          .toIso8601String(),
      'kind': (kind ?? billKindFromName(trimmed)).name,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    });
  }

  SavingsGoal? _goalById(HomeFinanceData data, String goalId) {
    for (final goal in data.savingsGoals) {
      if (goal.id == goalId) return goal;
    }
    return null;
  }

  int _goalRemaining(HomeFinanceData data, String goalId) {
    final goal = _goalById(data, goalId);
    if (goal == null) return 0;
    return goalRemainingBaisa(
      targetBaisa: goal.targetBaisa,
      savedBaisa: savedForGoal(goalId, data.transactions),
    );
  }

  HomeFinanceData _parse(Object? value) {
    if (value is! Map) return HomeFinanceData.empty();
    final root = _asMap(value);

    final transactions = <FinanceTransaction>[];
    final txMap = _asMap(root['transactions']);
    for (final entry in txMap.entries) {
      final row = _asMap(entry.value);
      var kind = transactionKindFromStorage(row['kind']?.toString());
      final direction = row['direction']?.toString().trim().toLowerCase();
      if (kind == TransactionKind.saving && direction == 'withdrawal') {
        kind = TransactionKind.savingWithdrawal;
      }
      final amount = _asInt(row['amountBaisa'] ?? row['amount']);
      if (kind == null || amount <= 0) continue;
      final category = row['category']?.toString().trim();
      final goalId = row['goalId']?.toString().trim();
      transactions.add(
        FinanceTransaction(
          id: entry.key,
          kind: kind,
          amountBaisa: amount,
          note: row['note']?.toString() ?? '',
          createdAt: DateTime.tryParse(row['createdAt']?.toString() ?? '') ??
              DateTime.tryParse(row['date']?.toString() ?? '') ??
              DateTime.fromMillisecondsSinceEpoch(0),
          category: kind == TransactionKind.expense
              ? normalizeExpenseCategoryId(category)
              : ((category == null || category.isEmpty) ? null : category),
          goalId: (goalId == null || goalId.isEmpty) ? null : goalId,
        ),
      );
    }

    final goals = <SavingsGoal>[];
    final goalMap = _asMap(root['savingsGoals']);
    for (final entry in goalMap.entries) {
      final row = _asMap(entry.value);
      final name = row['name']?.toString().trim() ?? '';
      final target = _asInt(row['targetBaisa']);
      if (name.isEmpty || target <= 0) continue;
      goals.add(
        SavingsGoal(
          id: entry.key,
          name: name,
          targetBaisa: target,
          description: row['description']?.toString() ?? '',
          targetDate: DateTime.tryParse(row['targetDate']?.toString() ?? ''),
          createdAt: DateTime.tryParse(row['createdAt']?.toString() ?? '') ??
              DateTime.fromMillisecondsSinceEpoch(0),
        ),
      );
    }

    final bills = <BillItem>[];
    final billMap = _asMap(root['bills']);
    for (final entry in billMap.entries) {
      final row = _asMap(entry.value);
      final name = row['name']?.toString().trim() ?? '';
      if (name.isEmpty) continue;
      final due = DateTime.tryParse(row['dueDate']?.toString() ?? '');
      if (due == null) continue;
      final status = row['status']?.toString().trim().toLowerCase() ?? 'unpaid';
      bills.add(
        BillItem(
          id: entry.key,
          name: name,
          dueDate: due,
          kind: billKindFromStorage(row['kind']?.toString()),
          amountBaisa: _asInt(row['amountBaisa']),
          status: status == 'paid' ? 'paid' : 'unpaid',
          category: normalizeExpenseCategoryId(
            row['category']?.toString() ?? row['kind']?.toString(),
          ),
          userId: row['userId']?.toString() ?? '',
          billerId: (row['billerId'] as String?)?.trim(),
          note: row['note']?.toString() ?? '',
        ),
      );
    }

    return HomeFinanceData.fromRecords(
      transactions: transactions,
      bills: bills,
      savingsGoals: goals,
    );
  }

  static Map<String, dynamic> _asMap(Object? value) {
    if (value is Map) {
      return value.map((key, dynamic v) => MapEntry(key.toString(), v));
    }
    return {};
  }

  static int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.round();
    final raw = value?.toString().trim() ?? '';
    if (raw.isEmpty) return 0;
    return int.tryParse(raw) ?? double.tryParse(raw)?.round() ?? 0;
  }
}
