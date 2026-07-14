import 'package:expenses_splitter/features/groups/data/group_detail_model.dart';

class CurrencyBalanceSummary {
  const CurrencyBalanceSummary({
    required this.currencyCode,
    required this.owedToUser,
    required this.owedByUser,
  });

  final String currencyCode;
  final double owedToUser;
  final double owedByUser;
}

class DashboardActivityItem {
  const DashboardActivityItem({
    required this.groupId,
    required this.groupName,
    required this.expense,
  });

  final String groupId;
  final String groupName;
  final ExpenseSummaryModel expense;
}

class DashboardSummaryModel {
  const DashboardSummaryModel({
    required this.groups,
    required this.currencyBalances,
    required this.recentActivity,
  });

  final List<GroupSummaryModel> groups;
  final List<CurrencyBalanceSummary> currencyBalances;
  final List<DashboardActivityItem> recentActivity;

  List<GroupSummaryModel> get groupsOwingUser => groups
      .where((group) => group.currentUserBalance > 0.005)
      .toList(growable: false);

  List<GroupSummaryModel> get groupsUserOwes => groups
      .where((group) => group.currentUserBalance < -0.005)
      .toList(growable: false);
}
