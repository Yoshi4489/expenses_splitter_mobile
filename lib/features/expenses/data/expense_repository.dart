import 'package:expenses_splitter/features/auth/data/auth_repository.dart';
import 'package:expenses_splitter/features/auth/data/profile_model.dart';
import 'package:expenses_splitter/features/expenses/data/expense_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

abstract interface class ExpenseRepository {
  Future<ExpenseModel> createExpense(ExpenseDraft draft);

  Future<ExpenseDetailModel> getExpenseDetail(String expenseId);

  Future<ExpenseModel> updateExpense(String expenseId, ExpenseDraft draft);

  Future<void> deleteExpense(String expenseId);
}

class SupabaseExpenseRepository implements ExpenseRepository {
  SupabaseExpenseRepository(this._client, {Uuid? uuid})
    : _uuid = uuid ?? const Uuid();

  final SupabaseClient _client;
  final Uuid _uuid;

  @override
  Future<ExpenseDetailModel> getExpenseDetail(String expenseId) async {
    final currentUser = _client.auth.currentUser;
    if (currentUser == null) {
      throw const AuthException('Authentication is required.');
    }

    final expenseRow = await _client
        .from('expenses')
        .select()
        .eq('id', expenseId)
        .single();
    final expense = ExpenseModel.fromJson(expenseRow);
    final splitRows = await _client
        .from('expense_splits')
        .select(
          'paid_amount,owed_amount,'
          'profiles!expense_splits_user_id_fkey(*)',
        )
        .eq('expense_id', expenseId);
    final splits = splitRows
        .map(
          (row) => ExpenseSplitDetail(
            profile: ProfileModel.fromJson(
              Map<String, dynamic>.from(row['profiles'] as Map),
            ),
            paidAmount: (row['paid_amount'] as num).toDouble(),
            owedAmount: (row['owed_amount'] as num).toDouble(),
          ),
        )
        .toList(growable: false);
    final payer = splits.reduce(
      (current, split) =>
          split.paidAmount > current.paidAmount ? split : current,
    );
    final membership = await _client
        .from('group_members')
        .select('role')
        .eq('group_id', expense.groupId)
        .eq('user_id', currentUser.id)
        .maybeSingle();
    final role = membership?['role'] as String?;

    return ExpenseDetailModel(
      expense: expense,
      payerId: payer.profile.id,
      splits: splits,
      canManage:
          expense.createdBy == currentUser.id ||
          role == 'owner' ||
          role == 'admin',
    );
  }

  @override
  Future<ExpenseModel> createExpense(ExpenseDraft draft) async {
    try {
      final response = await _client.rpc(
        'create_expense_with_splits',
        params: {
          'p_group_id': draft.groupId,
          'p_description': draft.description.trim(),
          'p_total_amount': draft.totalAmount,
          'p_currency_code': draft.currencyCode,
          'p_category': draft.category.databaseValue,
          'p_expense_date': _dateOnly(draft.expenseDate),
          'p_payer_id': draft.payerId,
          'p_participant_ids': draft.shares
              .map((share) => share.userId)
              .toList(growable: false),
          'p_owed_amounts': draft.shares
              .map((share) => share.owedAmount)
              .toList(growable: false),
        },
      );
      return ExpenseModel.fromJson(Map<String, dynamic>.from(response as Map));
    } on PostgrestException catch (error) {
      if (error.code != 'PGRST202') rethrow;
      return _createExpenseDirectly(draft);
    }
  }

  @override
  Future<ExpenseModel> updateExpense(
    String expenseId,
    ExpenseDraft draft,
  ) async {
    final response = await _client.rpc(
      'update_expense_with_splits',
      params: {
        'p_expense_id': expenseId,
        'p_description': draft.description.trim(),
        'p_total_amount': draft.totalAmount,
        'p_currency_code': draft.currencyCode,
        'p_category': draft.category.databaseValue,
        'p_expense_date': _dateOnly(draft.expenseDate),
        'p_payer_id': draft.payerId,
        'p_participant_ids': draft.shares
            .map((share) => share.userId)
            .toList(growable: false),
        'p_owed_amounts': draft.shares
            .map((share) => share.owedAmount)
            .toList(growable: false),
      },
    );
    return ExpenseModel.fromJson(Map<String, dynamic>.from(response as Map));
  }

  @override
  Future<void> deleteExpense(String expenseId) async {
    await _client.rpc('delete_expense', params: {'p_expense_id': expenseId});
  }

  Future<ExpenseModel> _createExpenseDirectly(ExpenseDraft draft) async {
    final currentUser = _client.auth.currentUser;
    if (currentUser == null) {
      throw const AuthException('Authentication is required.');
    }

    final expenseId = _uuid.v4();
    await _client.from('expenses').insert({
      'id': expenseId,
      'group_id': draft.groupId,
      'description': draft.description.trim(),
      'total_amount': draft.totalAmount,
      'currency_code': draft.currencyCode,
      'category': draft.category.databaseValue,
      'expense_date': _dateOnly(draft.expenseDate),
      'created_by': currentUser.id,
    });

    try {
      await _client
          .from('expense_splits')
          .insert(
            draft.shares
                .map(
                  (share) => {
                    'expense_id': expenseId,
                    'user_id': share.userId,
                    'paid_amount': share.userId == draft.payerId
                        ? draft.totalAmount
                        : 0,
                    'owed_amount': share.owedAmount,
                  },
                )
                .toList(growable: false),
          );
      final row = await _client
          .from('expenses')
          .select()
          .eq('id', expenseId)
          .single();
      return ExpenseModel.fromJson(row);
    } catch (error, stackTrace) {
      try {
        await _client.from('expenses').delete().eq('id', expenseId);
      } catch (cleanupError) {
        // Preserve the original save error for the user.
      }
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  String _dateOnly(DateTime date) => date.toIso8601String().split('T').first;
}

final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  return SupabaseExpenseRepository(ref.watch(supabaseClientProvider));
});

final expenseDetailProvider = FutureProvider.autoDispose
    .family<ExpenseDetailModel, String>((ref, expenseId) {
      return ref.watch(expenseRepositoryProvider).getExpenseDetail(expenseId);
    });
