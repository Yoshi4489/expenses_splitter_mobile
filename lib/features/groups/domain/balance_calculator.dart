class BalanceSplit {
  const BalanceSplit({
    required this.groupId,
    required this.userId,
    required this.paidAmount,
    required this.owedAmount,
  });

  final String groupId;
  final String userId;
  final double paidAmount;
  final double owedAmount;
}

class BalanceSettlement {
  const BalanceSettlement({
    required this.groupId,
    required this.payerId,
    required this.receiverId,
    required this.amount,
  });

  final String groupId;
  final String payerId;
  final String receiverId;
  final double amount;
}

Map<String, Map<String, double>> calculateGroupBalances({
  required Iterable<BalanceSplit> splits,
  required Iterable<BalanceSettlement> settlements,
}) {
  final balances = <String, Map<String, double>>{};

  void add(String groupId, String userId, double amount) {
    final groupBalances = balances.putIfAbsent(groupId, () => {});
    groupBalances[userId] = (groupBalances[userId] ?? 0) + amount;
  }

  for (final split in splits) {
    add(split.groupId, split.userId, split.paidAmount - split.owedAmount);
  }

  for (final settlement in settlements) {
    add(settlement.groupId, settlement.payerId, settlement.amount);
    add(settlement.groupId, settlement.receiverId, -settlement.amount);
  }

  return balances;
}
