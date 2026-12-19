class SavingsGoal {
  const SavingsGoal({
    required this.id,
    required this.name,
    required this.targetBaisa,
    required this.createdAt,
    this.targetDate,
    this.description = '',
  });

  final String id;
  final String name;
  final int targetBaisa;
  final DateTime createdAt;
  final DateTime? targetDate;
  final String description;
}
