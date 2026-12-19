import '../core/money.dart';
import '../models/home_finance_data.dart';

int savedForGoal(String goalId, Iterable<FinanceTransaction> transactions) {
  var saved = 0;
  for (final tx in transactions) {
    if (tx.goalId != goalId) continue;
    if (tx.kind == TransactionKind.saving) saved += tx.amountBaisa;
    if (tx.kind == TransactionKind.savingWithdrawal) saved -= tx.amountBaisa;
  }
  return saved < 0 ? 0 : saved;
}

int goalRemainingBaisa({required int targetBaisa, required int savedBaisa}) {
  final left = targetBaisa - savedBaisa;
  return left < 0 ? 0 : left;
}

int goalProgressPercent({required int savedBaisa, required int targetBaisa}) {
  if (targetBaisa <= 0 || savedBaisa <= 0) return 0;
  if (savedBaisa >= targetBaisa) return 100;
  return (savedBaisa * 100) ~/ targetBaisa;
}

bool goalIsComplete({required int savedBaisa, required int targetBaisa}) {
  return targetBaisa > 0 && savedBaisa >= targetBaisa;
}

String? savingsDepositError({
  required int amountBaisa,
  required int availableBaisa,
  required int remainingBaisa,
  required bool hasGoal,
}) {
  if (!hasGoal) return 'Select a savings goal.';
  if (amountBaisa <= 0) return 'Amount must be greater than 0.';
  if (amountBaisa > remainingBaisa) {
    return 'The deposit amount exceeds the remaining amount for this goal.';
  }
  if (amountBaisa > availableBaisa) {
    return 'Saving exceeds available balance (${Money.format(availableBaisa)})';
  }
  return null;
}

String? savingsGoalTargetError(int targetBaisa) {
  if (targetBaisa <= 0) return 'Enter an amount greater than 0';
  return null;
}

String? savingsWithdrawError({
  required int amountBaisa,
  required int savedBaisa,
  required bool hasGoal,
}) {
  if (!hasGoal) return 'Select a savings goal.';
  if (amountBaisa <= 0) return 'Amount must be greater than 0.';
  if (amountBaisa > savedBaisa) {
    return 'You can withdraw only ${Money.format(savedBaisa)}.';
  }
  return null;
}
