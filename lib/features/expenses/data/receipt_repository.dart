import 'dart:typed_data';

import 'package:expenses_splitter/features/auth/data/auth_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

abstract interface class ReceiptRepository {
  Future<String> uploadReceipt({
    required String groupId,
    required String expenseId,
    required Uint8List bytes,
    required String extension,
    String? previousPath,
  });

  Future<void> removeReceipt({required String expenseId, required String path});

  Future<String> createViewUrl(String path);
}

class SupabaseReceiptRepository implements ReceiptRepository {
  SupabaseReceiptRepository(this._client, {Uuid? uuid})
    : _uuid = uuid ?? const Uuid();

  final SupabaseClient _client;
  final Uuid _uuid;

  @override
  Future<String> uploadReceipt({
    required String groupId,
    required String expenseId,
    required Uint8List bytes,
    required String extension,
    String? previousPath,
  }) async {
    final normalizedExtension = extension.toLowerCase().replaceAll('.', '');
    final path = '$groupId/$expenseId/${_uuid.v4()}.$normalizedExtension';
    await _client.storage
        .from('receipts')
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: _imageContentType(normalizedExtension),
          ),
        );
    try {
      await _client.rpc(
        'set_expense_receipt',
        params: {'p_expense_id': expenseId, 'p_receipt_path': path},
      );
    } catch (error, stackTrace) {
      await _bestEffortRemove(path);
      Error.throwWithStackTrace(error, stackTrace);
    }
    if (previousPath != null) await _bestEffortRemove(previousPath);
    return path;
  }

  @override
  Future<void> removeReceipt({
    required String expenseId,
    required String path,
  }) async {
    await _client.rpc(
      'set_expense_receipt',
      params: {'p_expense_id': expenseId, 'p_receipt_path': null},
    );
    await _bestEffortRemove(path);
  }

  @override
  Future<String> createViewUrl(String path) {
    return _client.storage.from('receipts').createSignedUrl(path, 3600);
  }

  Future<void> _bestEffortRemove(String path) async {
    try {
      await _client.storage.from('receipts').remove([path]);
    } catch (_) {
      // The database remains correct even if stale storage cleanup is retried later.
    }
  }

  String _imageContentType(String extension) => switch (extension) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    _ => 'image/jpeg',
  };
}

final receiptRepositoryProvider = Provider<ReceiptRepository>((ref) {
  return SupabaseReceiptRepository(ref.watch(supabaseClientProvider));
});

final receiptViewUrlProvider = FutureProvider.autoDispose
    .family<String, String>(
      (ref, path) => ref.watch(receiptRepositoryProvider).createViewUrl(path),
    );
