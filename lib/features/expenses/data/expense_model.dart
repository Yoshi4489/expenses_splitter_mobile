import 'package:expenses_splitter/features/auth/data/profile_model.dart';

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

enum ExpenseSplitMethod {
  equal('Equal'),
  exact('Exact'),
  percentage('Percent'),
  shares('Shares');

  const ExpenseSplitMethod(this.label);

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
    this.receiptPath,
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
  final String? receiptPath;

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
      receiptPath: json['receipt_path'] as String?,
    );
  }
}

class ExpenseSplitDetail {
  const ExpenseSplitDetail({
    required this.profile,
    required this.paidAmount,
    required this.owedAmount,
  });

  final ProfileModel profile;
  final double paidAmount;
  final double owedAmount;
}

class ExpenseDetailModel {
  const ExpenseDetailModel({
    required this.expense,
    required this.payerId,
    required this.splits,
    required this.canManage,
  });

  final ExpenseModel expense;
  final String payerId;
  final List<ExpenseSplitDetail> splits;
  final bool canManage;

  ExpenseSplitDetail? get payer {
    for (final split in splits) {
      if (split.profile.id == payerId) return split;
    }
    return null;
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

List<ExpenseShare> splitAmountExactly(
  double totalAmount,
  Map<String, double> amounts,
) {
  final totalCents = (totalAmount * 100).round();
  final amountCents = {
    for (final entry in amounts.entries) entry.key: (entry.value * 100).round(),
  };
  if (amountCents.values.any((amount) => amount < 0) ||
      amountCents.values.fold<int>(0, (total, amount) => total + amount) !=
          totalCents) {
    throw ArgumentError('Exact amounts must add up to the expense total.');
  }

  final ids = amountCents.keys.toList(growable: false)..sort();
  return ids
      .map(
        (userId) => ExpenseShare(
          userId: userId,
          owedAmount: amountCents[userId]! / 100,
        ),
      )
      .toList(growable: false);
}

List<ExpenseShare> splitAmountByPercentages(
  double totalAmount,
  Map<String, double> percentages,
) {
  final percentageTotal = percentages.values.fold<double>(
    0,
    (total, percentage) => total + percentage,
  );
  if ((percentageTotal - 100).abs() > 0.001) {
    throw ArgumentError('Percentages must add up to 100.');
  }
  return _splitAmountByWeights(totalAmount, percentages);
}

List<ExpenseShare> splitAmountByShares(
  double totalAmount,
  Map<String, double> shares,
) {
  return _splitAmountByWeights(totalAmount, shares);
}

List<ExpenseShare> _splitAmountByWeights(
  double totalAmount,
  Map<String, double> weights,
) {
  if (weights.isEmpty || weights.values.any((weight) => weight < 0)) {
    throw ArgumentError('Split values cannot be empty or negative.');
  }
  final weightTotal = weights.values.fold<double>(
    0,
    (total, weight) => total + weight,
  );
  if (weightTotal <= 0) {
    throw ArgumentError('At least one split value must be greater than zero.');
  }

  final totalCents = (totalAmount * 100).round();
  final allocations = weights.entries
      .map((entry) {
        final rawCents = totalCents * entry.value / weightTotal;
        final floorCents = rawCents.floor();
        return _WeightedAllocation(
          userId: entry.key,
          cents: floorCents,
          fraction: rawCents - floorCents,
        );
      })
      .toList(growable: false);
  var remaining =
      totalCents -
      allocations.fold<int>(0, (total, allocation) => total + allocation.cents);
  final remainderOrder = [...allocations]
    ..sort((a, b) {
      final fractionComparison = b.fraction.compareTo(a.fraction);
      return fractionComparison != 0
          ? fractionComparison
          : a.userId.compareTo(b.userId);
    });
  for (var index = 0; remaining > 0; index++, remaining--) {
    remainderOrder[index % remainderOrder.length].cents++;
  }

  allocations.sort((a, b) => a.userId.compareTo(b.userId));
  return allocations
      .map(
        (allocation) => ExpenseShare(
          userId: allocation.userId,
          owedAmount: allocation.cents / 100,
        ),
      )
      .toList(growable: false);
}

class _WeightedAllocation {
  _WeightedAllocation({
    required this.userId,
    required this.cents,
    required this.fraction,
  });

  final String userId;
  int cents;
  final double fraction;
}
