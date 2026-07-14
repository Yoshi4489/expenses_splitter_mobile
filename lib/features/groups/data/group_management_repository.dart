import 'package:expenses_splitter/features/auth/data/auth_repository.dart';
import 'package:expenses_splitter/features/groups/data/group_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract interface class GroupManagementRepository {
  Future<GroupModel> updateGroup({
    required String groupId,
    required String name,
    required GroupCategory category,
    required String currencyCode,
    required bool simplifyDebts,
  });

  Future<void> addMember(String groupId, String userId);

  Future<void> removeMember(String groupId, String userId);

  Future<void> transferOwnership(String groupId, String newOwnerId);

  Future<void> leaveGroup(String groupId);

  Future<void> deleteGroup(String groupId);
}

class SupabaseGroupManagementRepository implements GroupManagementRepository {
  const SupabaseGroupManagementRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<GroupModel> updateGroup({
    required String groupId,
    required String name,
    required GroupCategory category,
    required String currencyCode,
    required bool simplifyDebts,
  }) async {
    final response = await _client.rpc(
      'update_group_settings',
      params: {
        'p_group_id': groupId,
        'p_name': name.trim(),
        'p_category': category.databaseValue,
        'p_currency_code': currencyCode,
        'p_simplify_debts': simplifyDebts,
      },
    );
    return GroupModel.fromJson(Map<String, dynamic>.from(response as Map));
  }

  @override
  Future<void> addMember(String groupId, String userId) async {
    await _client.rpc(
      'add_group_member',
      params: {'p_group_id': groupId, 'p_user_id': userId},
    );
  }

  @override
  Future<void> removeMember(String groupId, String userId) async {
    await _client.rpc(
      'remove_group_member',
      params: {'p_group_id': groupId, 'p_user_id': userId},
    );
  }

  @override
  Future<void> transferOwnership(String groupId, String newOwnerId) async {
    await _client.rpc(
      'transfer_group_ownership',
      params: {'p_group_id': groupId, 'p_new_owner_id': newOwnerId},
    );
  }

  @override
  Future<void> leaveGroup(String groupId) async {
    await _client.rpc('leave_group', params: {'p_group_id': groupId});
  }

  @override
  Future<void> deleteGroup(String groupId) async {
    await _client.rpc('delete_group', params: {'p_group_id': groupId});
  }
}

final groupManagementRepositoryProvider = Provider<GroupManagementRepository>((
  ref,
) {
  return SupabaseGroupManagementRepository(ref.watch(supabaseClientProvider));
});
