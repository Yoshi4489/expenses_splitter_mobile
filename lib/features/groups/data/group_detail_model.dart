import 'package:expenses_splitter/features/auth/data/profile_model.dart';
import 'package:expenses_splitter/features/groups/data/group_model.dart';

class GroupSummaryModel {
  const GroupSummaryModel({
    required this.group,
    required this.memberCount,
    required this.currentUserBalance,
  });

  final GroupModel group;
  final int memberCount;
  final double currentUserBalance;
}

class GroupMemberModel {
  const GroupMemberModel({
    required this.profile,
    required this.role,
    required this.joinedAt,
  });

  final ProfileModel profile;
  final String role;
  final DateTime joinedAt;
}

class MemberBalanceModel {
  const MemberBalanceModel({required this.member, required this.amount});

  final GroupMemberModel member;
  final double amount;
}

class ExpenseSummaryModel {
  const ExpenseSummaryModel({
    required this.id,
    required this.description,
    required this.totalAmount,
    required this.currencyCode,
    required this.category,
    required this.expenseDate,
    required this.paidByName,
    required this.currentUserPaid,
    required this.currentUserOwed,
  });

  final String id;
  final String description;
  final double totalAmount;
  final String currencyCode;
  final String category;
  final DateTime expenseDate;
  final String paidByName;
  final double currentUserPaid;
  final double currentUserOwed;

  double get currentUserNet => currentUserPaid - currentUserOwed;
}

class GroupDetailModel {
  const GroupDetailModel({
    required this.group,
    required this.currentUserId,
    required this.members,
    required this.memberBalances,
    required this.expenses,
  });

  final GroupModel group;
  final String currentUserId;
  final List<GroupMemberModel> members;
  final List<MemberBalanceModel> memberBalances;
  final List<ExpenseSummaryModel> expenses;

  double get currentUserBalance {
    for (final balance in memberBalances) {
      if (balance.member.profile.id == currentUserId) return balance.amount;
    }
    return 0;
  }
}
