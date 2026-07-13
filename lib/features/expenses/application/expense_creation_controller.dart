import 'package:expenses_splitter/features/expenses/data/expense_model.dart';
import 'package:expenses_splitter/features/expenses/data/expense_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ExpenseCreationController extends Notifier<AsyncValue<ExpenseModel?>> {
  @override
  AsyncValue<ExpenseModel?> build() => const AsyncData(null);

  Future<ExpenseModel?> createExpense(ExpenseDraft draft) async {
    state = const AsyncLoading();
    try {
      final expense = await ref
          .read(expenseRepositoryProvider)
          .createExpense(draft);
      state = AsyncData(expense);
      return expense;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      return null;
    }
  }
}

final expenseCreationControllerProvider =
    NotifierProvider.autoDispose<
      ExpenseCreationController,
      AsyncValue<ExpenseModel?>
    >(ExpenseCreationController.new);
