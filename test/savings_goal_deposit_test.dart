import 'package:cpp/core/money.dart';
import 'package:cpp/models/home_finance_data.dart';
import 'package:cpp/models/savings_goal.dart';
import 'package:cpp/utils/savings_logic.dart';
import 'package:flutter_test/flutter_test.dart';

const _goal = 'laptop';
const _over = 'The deposit amount exceeds the remaining amount for this goal.';

FinanceTransaction _tx({
  required String id,
  required TransactionKind kind,
  required int amountBaisa,
  String? goalId,
}) {
  return FinanceTransaction(
    id: id,
    kind: kind,
    amountBaisa: amountBaisa,
    createdAt: DateTime(2026, 12, 1),
    goalId: goalId,
  );
}

HomeFinanceData _wallet(List<FinanceTransaction> transactions) {
  return HomeFinanceData.fromRecords(
    transactions: transactions,
    bills: const [],
    savingsGoals: [
      SavingsGoal(
        id: _goal,
        name: 'Laptop',
        targetBaisa: 200000,
        createdAt: DateTime(2026, 12, 1),
      ),
    ],
  );
}

void main() {
  test('deposit cannot pass the remaining amount or a finished goal', () {
    final open = _wallet([
      _tx(id: 'in', kind: TransactionKind.income, amountBaisa: 500000),
      _tx(
        id: 'saved',
        kind: TransactionKind.saving,
        amountBaisa: 150000,
        goalId: _goal,
      ),
    ]);
    final saved = savedForGoal(_goal, open.transactions);
    final left = goalRemainingBaisa(targetBaisa: 200000, savedBaisa: saved);
    expect(saved, 150000);
    expect(left, 50000);
    expect(goalProgressPercent(savedBaisa: saved, targetBaisa: 200000), 75);
    expect(goalIsComplete(savedBaisa: saved, targetBaisa: 200000), isFalse);

    expect(
      savingsDepositError(
        amountBaisa: 40000,
        availableBaisa: open.totalBalance,
        remainingBaisa: left,
        hasGoal: true,
      ),
      isNull,
    );
    expect(
      savingsDepositError(
        amountBaisa: 50000,
        availableBaisa: open.totalBalance,
        remainingBaisa: left,
        hasGoal: true,
      ),
      isNull,
    );
    expect(
      savingsDepositError(
        amountBaisa: 60000,
        availableBaisa: open.totalBalance,
        remainingBaisa: left,
        hasGoal: true,
      ),
      _over,
    );

    final done = _wallet([
      _tx(id: 'in', kind: TransactionKind.income, amountBaisa: 500000),
      _tx(
        id: 'full',
        kind: TransactionKind.saving,
        amountBaisa: 200000,
        goalId: _goal,
      ),
    ]);
    final doneSaved = savedForGoal(_goal, done.transactions);
    expect(goalIsComplete(savedBaisa: doneSaved, targetBaisa: 200000), isTrue);
    expect(
      goalProgressPercent(savedBaisa: doneSaved, targetBaisa: 200000),
      100,
    );
    expect(
      goalRemainingBaisa(targetBaisa: 200000, savedBaisa: doneSaved),
      0,
    );
    expect(
      savingsDepositError(
        amountBaisa: 50000,
        availableBaisa: done.totalBalance,
        remainingBaisa: 0,
        hasGoal: true,
      ),
      _over,
    );
    expect(
      goalProgressPercent(savedBaisa: 250000, targetBaisa: 200000),
      100,
    );
  });

  test('deposit still cannot exceed the wallet, or be zero or negative', () {
    expect(
      savingsDepositError(
        amountBaisa: 50000,
        availableBaisa: 30000,
        remainingBaisa: 100000,
        hasGoal: true,
      ),
      'Saving exceeds available balance (${Money.format(30000)})',
    );
    expect(
      savingsDepositError(
        amountBaisa: 0,
        availableBaisa: 100000,
        remainingBaisa: 100000,
        hasGoal: true,
      ),
      'Amount must be greater than 0.',
    );
    expect(
      savingsDepositError(
        amountBaisa: -1,
        availableBaisa: 100000,
        remainingBaisa: 100000,
        hasGoal: true,
      ),
      'Amount must be greater than 0.',
    );
    expect(Money.omrToBaisa('0').ok, isFalse);
    expect(Money.omrToBaisa('-5').ok, isFalse);
    expect(savingsGoalTargetError(0), isNotNull);
    expect(savingsGoalTargetError(-1000), isNotNull);
    expect(savingsGoalTargetError(200000), isNull);
  });

  test('withdrawal and several movements keep one count in the wallet', () {
    expect(
      savingsWithdrawError(
        amountBaisa: 60000,
        savedBaisa: 50000,
        hasGoal: true,
      ),
      'You can withdraw only ${Money.format(50000)}.',
    );

    final data = _wallet([
      _tx(id: 'in', kind: TransactionKind.income, amountBaisa: 500000),
      _tx(
        id: 'd1',
        kind: TransactionKind.saving,
        amountBaisa: 100000,
        goalId: _goal,
      ),
      _tx(
        id: 'd2',
        kind: TransactionKind.saving,
        amountBaisa: 50000,
        goalId: _goal,
      ),
      _tx(
        id: 'w1',
        kind: TransactionKind.savingWithdrawal,
        amountBaisa: 20000,
        goalId: _goal,
      ),
    ]);
    expect(savedForGoal(_goal, data.transactions), 130000);
    expect(data.totalSaving, 130000);
    expect(data.totalBalance, 370000);
    expect(data.totalExpense, 0);
    expect(goalProgressPercent(savedBaisa: 130000, targetBaisa: 200000), 65);
    expect(goalIsComplete(savedBaisa: 130000, targetBaisa: 200000), isFalse);

    final active = <String>[];
    final achieved = <String>[];
    for (final goal in data.savingsGoals) {
      final saved = savedForGoal(goal.id, data.transactions);
      if (goalIsComplete(savedBaisa: saved, targetBaisa: goal.targetBaisa)) {
        achieved.add(goal.id);
      } else {
        active.add(goal.id);
      }
    }
    expect(active, [_goal]);
    expect(achieved, isEmpty);
  });
}
