class SuggestedSettlement {
  const SuggestedSettlement({
    required this.payerId,
    required this.receiverId,
    required this.amount,
  });

  final String payerId;
  final String receiverId;
  final double amount;
}

List<SuggestedSettlement> simplifySettlements(Map<String, double> balances) {
  final creditors = <_BalanceEntry>[];
  final debtors = <_BalanceEntry>[];
  for (final entry in balances.entries) {
    final cents = (entry.value * 100).round();
    if (cents > 0) {
      creditors.add(_BalanceEntry(entry.key, cents));
    } else if (cents < 0) {
      debtors.add(_BalanceEntry(entry.key, -cents));
    }
  }
  creditors.sort(_largestFirst);
  debtors.sort(_largestFirst);

  final suggestions = <SuggestedSettlement>[];
  var creditorIndex = 0;
  var debtorIndex = 0;
  while (creditorIndex < creditors.length && debtorIndex < debtors.length) {
    final creditor = creditors[creditorIndex];
    final debtor = debtors[debtorIndex];
    final cents = creditor.cents < debtor.cents ? creditor.cents : debtor.cents;
    if (cents > 0) {
      suggestions.add(
        SuggestedSettlement(
          payerId: debtor.userId,
          receiverId: creditor.userId,
          amount: cents / 100,
        ),
      );
      creditor.cents -= cents;
      debtor.cents -= cents;
    }
    if (creditor.cents == 0) creditorIndex++;
    if (debtor.cents == 0) debtorIndex++;
  }
  return suggestions;
}

int _largestFirst(_BalanceEntry a, _BalanceEntry b) {
  final amountComparison = b.cents.compareTo(a.cents);
  return amountComparison != 0
      ? amountComparison
      : a.userId.compareTo(b.userId);
}

class _BalanceEntry {
  _BalanceEntry(this.userId, this.cents);

  final String userId;
  int cents;
}
