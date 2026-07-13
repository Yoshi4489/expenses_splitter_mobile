enum ExpenseCategory {
  food('food', 'Food'),
  transport('transport', 'Transport'),
  groceries('groceries', 'Groceries'),
  accommodation('accommodation', 'Stay'),
  entertainment('entertainment', 'Fun'),
  utilities('utilities', 'Utilities'),
  other('other', 'Other');

  const ExpenseCategory(this.databaseValue, this.label);

  final String databaseValue;
  final String label;
}

class ExpenseShare {
  const ExpenseShare({required this.userId, required this.owedAmount});

  final String userId;
  final double owedAmount;
}

class ExpenseDraft {
  const ExpenseDraft({
    required this.groupId,
    required this.description,
    required this.totalAmount,
    required this.currencyCode,
    required this.category,
    required this.expenseDate,
    required this.payerId,
    required this.shares,
  });

  final String groupId;
  final String description;
  final double totalAmount;
  final String currencyCode;
  final ExpenseCategory category;
  final DateTime expenseDate;
  final String payerId;
  final List<ExpenseShare> shares;
}

class ExpenseModel {
  const ExpenseModel({
    required this.id,
    required this.groupId,
    required this.description,
    required this.totalAmount,
    required this.currencyCode,
    required this.category,
    required this.expenseDate,
    required this.createdBy,
    required this.createdAt,
  });

  final String id;
  final String groupId;
  final String description;
  final double totalAmount;
  final String currencyCode;
  final ExpenseCategory category;
  final DateTime expenseDate;
  final String createdBy;
  final DateTime createdAt;

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    return ExpenseModel(
      id: json['id'] as String,
      groupId: json['group_id'] as String,
      description: json['description'] as String,
      totalAmount: (json['total_amount'] as num).toDouble(),
      currencyCode: json['currency_code'] as String,
      category: ExpenseCategory.values.firstWhere(
        (category) => category.databaseValue == json['category'],
        orElse: () => ExpenseCategory.other,
      ),
      expenseDate: DateTime.parse(json['expense_date'] as String),
      createdBy: json['created_by'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

List<ExpenseShare> splitAmountEqually(
  double totalAmount,
  Iterable<String> userIds,
) {
  final ids = userIds.toSet().toList(growable: false)..sort();
  if (ids.isEmpty) return const [];

  final totalCents = (totalAmount * 100).round();
  final baseCents = totalCents ~/ ids.length;
  final remainder = totalCents % ids.length;

  return List.generate(ids.length, (index) {
    final cents = baseCents + (index < remainder ? 1 : 0);
    return ExpenseShare(userId: ids[index], owedAmount: cents / 100);
  }, growable: false);
}
