import 'package:expenses_splitter/features/auth/data/auth_repository.dart';
import 'package:expenses_splitter/features/auth/data/profile_model.dart';
import 'package:expenses_splitter/features/groups/data/group_detail_model.dart';
import 'package:expenses_splitter/features/groups/data/group_model.dart';
import 'package:expenses_splitter/features/groups/domain/balance_calculator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

abstract interface class GroupRepository {
  Future<List<ProfileModel>> listAvailableMembers();

  Future<List<GroupSummaryModel>> listGroups();

  Future<GroupDetailModel> getGroupDetail(String groupId);

  Future<GroupModel> createGroup({
    required String name,
    required GroupCategory category,
    required String currencyCode,
    required bool simplifyDebts,
    required List<String> memberIds,
  });
}

class SupabaseGroupRepository implements GroupRepository {
  SupabaseGroupRepository(this._client, {Uuid? uuid})
    : _uuid = uuid ?? const Uuid();

  final SupabaseClient _client;
  final Uuid _uuid;

  @override
  Future<List<GroupSummaryModel>> listGroups() async {
    final currentUser = _client.auth.currentUser;
    if (currentUser == null) return const [];

    final groupRows = await _client
        .from('groups')
        .select()
        .order('updated_at', ascending: false);
    final groups = groupRows.map(GroupModel.fromJson).toList(growable: false);
    if (groups.isEmpty) return const [];

    final groupIds = groups.map((group) => group.id).toList(growable: false);
    final memberRows = await _client
        .from('group_members')
        .select('group_id')
        .inFilter('group_id', groupIds);
    final memberCounts = <String, int>{};
    for (final row in memberRows) {
      final groupId = row['group_id'] as String;
      memberCounts[groupId] = (memberCounts[groupId] ?? 0) + 1;
    }

    final expenseRows = await _client
        .from('expenses')
        .select('id,group_id')
        .inFilter('group_id', groupIds);
    final expenseToGroup = <String, String>{
      for (final row in expenseRows)
        row['id'] as String: row['group_id'] as String,
    };

    final splits = <BalanceSplit>[];
    if (expenseToGroup.isNotEmpty) {
      final splitRows = await _client
          .from('expense_splits')
          .select('expense_id,user_id,paid_amount,owed_amount')
          .eq('user_id', currentUser.id)
          .inFilter('expense_id', expenseToGroup.keys.toList());
      for (final row in splitRows) {
        splits.add(
          BalanceSplit(
            groupId: expenseToGroup[row['expense_id'] as String]!,
            userId: row['user_id'] as String,
            paidAmount: (row['paid_amount'] as num).toDouble(),
            owedAmount: (row['owed_amount'] as num).toDouble(),
          ),
        );
      }
    }

    final settlementRows = await _client
        .from('settlements')
        .select('group_id,payer_id,receiver_id,amount')
        .eq('status', 'completed')
        .inFilter('group_id', groupIds);
    final settlements = settlementRows
        .map(
          (row) => BalanceSettlement(
            groupId: row['group_id'] as String,
            payerId: row['payer_id'] as String,
            receiverId: row['receiver_id'] as String,
            amount: (row['amount'] as num).toDouble(),
          ),
        )
        .toList(growable: false);
    final balances = calculateGroupBalances(
      splits: splits,
      settlements: settlements,
    );

    return groups
        .map(
          (group) => GroupSummaryModel(
            group: group,
            memberCount: memberCounts[group.id] ?? 0,
            currentUserBalance: balances[group.id]?[currentUser.id] ?? 0,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<GroupDetailModel> getGroupDetail(String groupId) async {
    final currentUser = _client.auth.currentUser;
    if (currentUser == null) {
      throw const AuthException('Authentication is required.');
    }

    final groupRow = await _client
        .from('groups')
        .select()
        .eq('id', groupId)
        .single();
    final group = GroupModel.fromJson(groupRow);

    final memberRows = await _client
        .from('group_members')
        .select(
          'user_id,role,joined_at,'
          'profiles!group_members_user_id_fkey(*)',
        )
        .eq('group_id', groupId)
        .order('joined_at');
    final members = memberRows
        .map((row) {
          final profileJson = Map<String, dynamic>.from(row['profiles'] as Map);
          return GroupMemberModel(
            profile: ProfileModel.fromJson(profileJson),
            role: row['role'] as String,
            joinedAt: DateTime.parse(row['joined_at'] as String),
          );
        })
        .toList(growable: false);
    final profilesById = {
      for (final member in members) member.profile.id: member.profile,
    };

    final expenseRows = await _client
        .from('expenses')
        .select()
        .eq('group_id', groupId)
        .order('expense_date', ascending: false)
        .order('created_at', ascending: false);
    final expenseIds = expenseRows
        .map((row) => row['id'] as String)
        .toList(growable: false);

    final splitRows = expenseIds.isEmpty
        ? <Map<String, dynamic>>[]
        : await _client
              .from('expense_splits')
              .select('expense_id,user_id,paid_amount,owed_amount')
              .inFilter('expense_id', expenseIds);
    final splitsByExpense = <String, List<Map<String, dynamic>>>{};
    final balanceSplits = <BalanceSplit>[];
    for (final row in splitRows) {
      final expenseId = row['expense_id'] as String;
      splitsByExpense.putIfAbsent(expenseId, () => []).add(row);
      balanceSplits.add(
        BalanceSplit(
          groupId: groupId,
          userId: row['user_id'] as String,
          paidAmount: (row['paid_amount'] as num).toDouble(),
          owedAmount: (row['owed_amount'] as num).toDouble(),
        ),
      );
    }

    final settlementRows = await _client
        .from('settlements')
        .select('group_id,payer_id,receiver_id,amount')
        .eq('group_id', groupId)
        .eq('status', 'completed');
    final balanceSettlements = settlementRows
        .map(
          (row) => BalanceSettlement(
            groupId: groupId,
            payerId: row['payer_id'] as String,
            receiverId: row['receiver_id'] as String,
            amount: (row['amount'] as num).toDouble(),
          ),
        )
        .toList(growable: false);
    final calculatedBalances =
        calculateGroupBalances(
          splits: balanceSplits,
          settlements: balanceSettlements,
        )[groupId] ??
        <String, double>{};

    final expenses = expenseRows
        .map((row) {
          final expenseId = row['id'] as String;
          final expenseSplits = splitsByExpense[expenseId] ?? const [];
          Map<String, dynamic>? payerSplit;
          Map<String, dynamic>? currentUserSplit;
          for (final split in expenseSplits) {
            if (split['user_id'] == currentUser.id) currentUserSplit = split;
            if (payerSplit == null ||
                (split['paid_amount'] as num).toDouble() >
                    (payerSplit['paid_amount'] as num).toDouble()) {
              payerSplit = split;
            }
          }

          final payerId = payerSplit?['user_id'] as String?;
          final payerProfile = payerId == null ? null : profilesById[payerId];
          return ExpenseSummaryModel(
            id: expenseId,
            description: row['description'] as String,
            totalAmount: (row['total_amount'] as num).toDouble(),
            currencyCode: row['currency_code'] as String,
            category: row['category'] as String? ?? 'other',
            expenseDate: DateTime.parse(row['expense_date'] as String),
            paidByName:
                payerProfile?.fullName ?? payerProfile?.username ?? 'A member',
            currentUserPaid:
                (currentUserSplit?['paid_amount'] as num?)?.toDouble() ?? 0,
            currentUserOwed:
                (currentUserSplit?['owed_amount'] as num?)?.toDouble() ?? 0,
          );
        })
        .toList(growable: false);

    final memberBalances = members
        .map(
          (member) => MemberBalanceModel(
            member: member,
            amount: calculatedBalances[member.profile.id] ?? 0,
          ),
        )
        .toList(growable: false);

    return GroupDetailModel(
      group: group,
      currentUserId: currentUser.id,
      members: members,
      memberBalances: memberBalances,
      expenses: expenses,
    );
  }

  @override
  Future<List<ProfileModel>> listAvailableMembers() async {
    final currentUser = _client.auth.currentUser;
    if (currentUser == null) return const [];

    final rows = await _client
        .from('profiles')
        .select()
        .neq('id', currentUser.id)
        .order('full_name')
        .limit(30);

    return rows.map(ProfileModel.fromJson).toList(growable: false);
  }

  @override
  Future<GroupModel> createGroup({
    required String name,
    required GroupCategory category,
    required String currencyCode,
    required bool simplifyDebts,
    required List<String> memberIds,
  }) async {
    try {
      final response = await _client.rpc(
        'create_group_with_members',
        params: {
          'p_name': name.trim(),
          'p_category': category.databaseValue,
          'p_currency_code': currencyCode,
          'p_simplify_debts': simplifyDebts,
          'p_member_ids': memberIds,
        },
      );

      return GroupModel.fromJson(Map<String, dynamic>.from(response as Map));
    } on PostgrestException catch (error) {
      if (error.code != 'PGRST202') rethrow;
      return _createGroupDirectly(
        name: name,
        category: category,
        currencyCode: currencyCode,
        simplifyDebts: simplifyDebts,
        memberIds: memberIds,
      );
    }
  }

  Future<GroupModel> _createGroupDirectly({
    required String name,
    required GroupCategory category,
    required String currencyCode,
    required bool simplifyDebts,
    required List<String> memberIds,
  }) async {
    final currentUser = _client.auth.currentUser;
    if (currentUser == null) {
      throw const AuthException('Authentication is required.');
    }

    final groupId = _uuid.v4();
    await _client.from('groups').insert({
      'id': groupId,
      'name': name.trim(),
      'category': category.databaseValue,
      'currency_code': currencyCode,
      'simplify_debts': simplifyDebts,
      'created_by': currentUser.id,
    });

    try {
      final distinctMembers = memberIds
          .where((memberId) => memberId != currentUser.id)
          .toSet();

      await _client.from('group_members').insert([
        {'group_id': groupId, 'user_id': currentUser.id, 'role': 'owner'},
        ...distinctMembers.map(
          (memberId) => {
            'group_id': groupId,
            'user_id': memberId,
            'role': 'member',
          },
        ),
      ]);

      final row = await _client
          .from('groups')
          .select()
          .eq('id', groupId)
          .single();
      return GroupModel.fromJson(row);
    } catch (error, stackTrace) {
      try {
        await _client.from('groups').delete().eq('id', groupId);
      } catch (cleanupError) {
        // Preserve the original creation failure for the user.
      }
      Error.throwWithStackTrace(error, stackTrace);
    }
  }
}

final groupRepositoryProvider = Provider<GroupRepository>((ref) {
  return SupabaseGroupRepository(ref.watch(supabaseClientProvider));
});

final availableGroupMembersProvider =
    FutureProvider.autoDispose<List<ProfileModel>>((ref) {
      return ref.watch(groupRepositoryProvider).listAvailableMembers();
    });

final groupSummariesProvider =
    FutureProvider.autoDispose<List<GroupSummaryModel>>((ref) {
      return ref.watch(groupRepositoryProvider).listGroups();
    });

final groupDetailProvider = FutureProvider.autoDispose
    .family<GroupDetailModel, String>((ref, groupId) {
      return ref.watch(groupRepositoryProvider).getGroupDetail(groupId);
    });
