import 'dart:typed_data';

import 'package:expenses_splitter/features/expenses/data/expense_repository.dart';
import 'package:expenses_splitter/features/expenses/data/receipt_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ReceiptController extends Notifier<AsyncValue<void>> {
  ReceiptRepository get _repository => ref.read(receiptRepositoryProvider);

  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> upload({
    required String groupId,
    required String expenseId,
    required Uint8List bytes,
    required String extension,
    String? previousPath,
  }) {
    return _run(() async {
      await _repository.uploadReceipt(
        groupId: groupId,
        expenseId: expenseId,
        bytes: bytes,
        extension: extension,
        previousPath: previousPath,
      );
      ref.invalidate(expenseDetailProvider(expenseId));
    });
  }

  Future<bool> remove({required String expenseId, required String path}) {
    return _run(() async {
      await _repository.removeReceipt(expenseId: expenseId, path: path);
      ref.invalidate(expenseDetailProvider(expenseId));
    });
  }

  Future<bool> _run(Future<void> Function() operation) async {
    state = const AsyncLoading();
    try {
      await operation();
      state = const AsyncData(null);
      return true;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      return false;
    }
  }
}

final receiptControllerProvider =
    NotifierProvider<ReceiptController, AsyncValue<void>>(
      ReceiptController.new,
    );
