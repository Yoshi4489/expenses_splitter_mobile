import 'dart:async';

import 'package:expenses_splitter/features/auth/data/auth_repository.dart';
import 'package:expenses_splitter/features/auth/data/profile_model.dart';
import 'package:expenses_splitter/features/groups/data/group_model.dart';
import 'package:expenses_splitter/features/invitations/data/invitation_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract interface class InvitationRepository {
  Future<List<GroupInvitationModel>> listMyPendingInvitations();

  Future<List<GroupInvitationModel>> listGroupInvitations(String groupId);

  Future<GroupInvitationModel> createInvitation(
    String groupId, {
    String? inviteeId,
  });

  Future<GroupModel> acceptInvitation(String code);

  Future<void> declineInvitation(String invitationId);

  Future<void> cancelInvitation(String invitationId);

  Future<List<ProfileModel>> searchUsers(String query);
}

class SupabaseInvitationRepository implements InvitationRepository {
  const SupabaseInvitationRepository(this._client);

  final SupabaseClient _client;

  static const _select =
      '*,group:groups!group_invitations_group_id_fkey(*),'
      'inviter:profiles!group_invitations_invited_by_fkey(*),'
      'invitee:profiles!group_invitations_invitee_id_fkey(*)';
  static const _requestTimeout = Duration(seconds: 15);

  @override
  Future<List<GroupInvitationModel>> listMyPendingInvitations() async {
    final user = _client.auth.currentUser;
    if (user == null) return const [];
    try {
      final response = await _client
          .rpc('list_my_pending_invitations')
          .timeout(_requestTimeout);
      final rows = List<Map<String, dynamic>>.from(
        (response as List).map((row) => Map<String, dynamic>.from(row as Map)),
      );
      return rows.map(GroupInvitationModel.fromJson).toList(growable: false);
    } on PostgrestException catch (error) {
      if (error.code != 'PGRST202' && error.code != '42883') rethrow;
      return _listMyPendingInvitationsDirectly(user.id);
    }
  }

  Future<List<GroupInvitationModel>> _listMyPendingInvitationsDirectly(
    String userId,
  ) async {
    final rows = await _client
        .from('group_invitations')
        .select(_select)
        .eq('invitee_id', userId)
        .eq('status', 'pending')
        .gt('expires_at', DateTime.now().toUtc().toIso8601String())
        .order('created_at', ascending: false)
        .timeout(_requestTimeout);
    return rows.map(GroupInvitationModel.fromJson).toList(growable: false);
  }

  @override
  Future<List<GroupInvitationModel>> listGroupInvitations(
    String groupId,
  ) async {
    final rows = await _client
        .from('group_invitations')
        .select(_select)
        .eq('group_id', groupId)
        .eq('status', 'pending')
        .gt('expires_at', DateTime.now().toUtc().toIso8601String())
        .order('created_at', ascending: false)
        .timeout(_requestTimeout);
    return rows.map(GroupInvitationModel.fromJson).toList(growable: false);
  }

  @override
  Future<GroupInvitationModel> createInvitation(
    String groupId, {
    String? inviteeId,
  }) async {
    final response = await _client.rpc(
      'create_group_invitation',
      params: {'p_group_id': groupId, 'p_invitee_id': inviteeId},
    );
    return _fetchInvitation((response as Map)['id'] as String);
  }

  @override
  Future<GroupModel> acceptInvitation(String code) async {
    final response = await _client.rpc(
      'accept_group_invitation',
      params: {'p_code': code.trim().toUpperCase()},
    );
    return GroupModel.fromJson(Map<String, dynamic>.from(response as Map));
  }

  @override
  Future<void> declineInvitation(String invitationId) async {
    await _client.rpc(
      'decline_group_invitation',
      params: {'p_invitation_id': invitationId},
    );
  }

  @override
  Future<void> cancelInvitation(String invitationId) async {
    await _client.rpc(
      'cancel_group_invitation',
      params: {'p_invitation_id': invitationId},
    );
  }

  @override
  Future<List<ProfileModel>> searchUsers(String query) async {
    final user = _client.auth.currentUser;
    final normalized = query.trim();
    if (user == null || normalized.length < 2) return const [];
    final results = await Future.wait([
      _client
          .from('profiles')
          .select()
          .ilike('username', '%$normalized%')
          .neq('id', user.id)
          .limit(20),
      _client
          .from('profiles')
          .select()
          .ilike('full_name', '%$normalized%')
          .neq('id', user.id)
          .limit(20),
    ]);
    final profilesById = <String, ProfileModel>{};
    for (final rows in results) {
      for (final row in rows) {
        final profile = ProfileModel.fromJson(row);
        profilesById[profile.id] = profile;
      }
    }
    return profilesById.values.take(20).toList(growable: false);
  }

  Future<GroupInvitationModel> _fetchInvitation(String id) async {
    final row = await _client
        .from('group_invitations')
        .select(_select)
        .eq('id', id)
        .single();
    return GroupInvitationModel.fromJson(row);
  }
}

final invitationRepositoryProvider = Provider<InvitationRepository>((ref) {
  return SupabaseInvitationRepository(ref.watch(supabaseClientProvider));
});

final pendingInvitationsProvider =
    FutureProvider.autoDispose<List<GroupInvitationModel>>((ref) {
      return ref.watch(invitationRepositoryProvider).listMyPendingInvitations();
    });

final groupInvitationsProvider = FutureProvider.autoDispose
    .family<List<GroupInvitationModel>, String>((ref, groupId) {
      return ref
          .watch(invitationRepositoryProvider)
          .listGroupInvitations(groupId);
    });

final userSearchProvider = FutureProvider.autoDispose
    .family<List<ProfileModel>, String>((ref, query) {
      return ref.watch(invitationRepositoryProvider).searchUsers(query);
});
