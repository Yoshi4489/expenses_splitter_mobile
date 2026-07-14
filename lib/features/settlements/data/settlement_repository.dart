import 'package:expenses_splitter/features/auth/data/auth_repository.dart';
import 'package:expenses_splitter/features/settlements/data/settlement_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract interface class SettlementRepository {
  Future<List<SettlementModel>> listSettlements(String groupId);

  Future<SettlementModel> createSettlement(SettlementDraft draft);

  Future<SettlementModel> updateStatus(
    String settlementId,
    SettlementStatus status,
  );
}

class SupabaseSettlementRepository implements SettlementRepository {
  const SupabaseSettlementRepository(this._client);

  final SupabaseClient _client;

  static const _settlementSelect =
      '*,payer:profiles!settlements_payer_id_fkey(*),'
      'receiver:profiles!settlements_receiver_id_fkey(*)';

  @override
  Future<List<SettlementModel>> listSettlements(String groupId) async {
    final rows = await _client
        .from('settlements')
        .select(_settlementSelect)
        .eq('group_id', groupId)
        .order('created_at', ascending: false);
    return rows.map(SettlementModel.fromJson).toList(growable: false);
  }

  @override
  Future<SettlementModel> createSettlement(SettlementDraft draft) async {
    final currentUser = _client.auth.currentUser;
    if (currentUser == null) {
      throw const AuthException('Authentication is required.');
    }
    final response = await _client.rpc(
      'record_settlement',
      params: {
        'p_group_id': draft.groupId,
        'p_payer_id': draft.payerId,
        'p_receiver_id': draft.receiverId,
        'p_amount': draft.amount,
        'p_payment_method': draft.paymentMethod.databaseValue,
        'p_short_note': draft.note?.trim(),
        'p_status': draft.status.databaseValue,
      },
    );
    final id = (response as Map)['id'] as String;
    return _fetchSettlement(id);
  }

  @override
  Future<SettlementModel> updateStatus(
    String settlementId,
    SettlementStatus status,
  ) async {
    await _client.rpc(
      'update_settlement_status',
      params: {
        'p_settlement_id': settlementId,
        'p_status': status.databaseValue,
      },
    );
    return _fetchSettlement(settlementId);
  }

  Future<SettlementModel> _fetchSettlement(String id) async {
    final row = await _client
        .from('settlements')
        .select(_settlementSelect)
        .eq('id', id)
        .single();
    return SettlementModel.fromJson(row);
  }
}

final settlementRepositoryProvider = Provider<SettlementRepository>((ref) {
  return SupabaseSettlementRepository(ref.watch(supabaseClientProvider));
});

final groupSettlementsProvider = FutureProvider.autoDispose
    .family<List<SettlementModel>, String>((ref, groupId) {
      return ref.watch(settlementRepositoryProvider).listSettlements(groupId);
    });
