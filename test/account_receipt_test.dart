import 'dart:typed_data';

import 'package:expenses_splitter/features/auth/application/account_controller.dart';
import 'package:expenses_splitter/features/auth/data/profile_model.dart';
import 'package:expenses_splitter/features/auth/data/profile_repository.dart';
import 'package:expenses_splitter/features/expenses/application/receipt_controller.dart';
import 'package:expenses_splitter/features/expenses/data/receipt_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeProfileRepository implements ProfileRepository {
  String? username;
  String? fullName;
  String? avatarUrl;
  String? password;

  @override
  Future<ProfileModel> getProfile(String userId) async => _profile();

  @override
  Future<ProfileModel> updateProfile({
    required String username,
    required String fullName,
    String? avatarUrl,
  }) async {
    this.username = username;
    this.fullName = fullName;
    this.avatarUrl = avatarUrl;
    return _profile();
  }

  @override
  Future<String> uploadAvatar({
    required Uint8List bytes,
    required String extension,
  }) async => 'https://example.test/avatar.$extension';

  @override
  Future<void> updatePassword(String password) async {
    this.password = password;
  }

  ProfileModel _profile() => ProfileModel(
    id: 'user-1',
    username: username ?? 'yoshi',
    fullName: fullName ?? 'Yoshi',
    avatarUrl: avatarUrl,
    role: 'user',
    createdAt: DateTime.utc(2026, 7, 15),
    updatedAt: DateTime.utc(2026, 7, 15),
  );
}

class FakeReceiptRepository implements ReceiptRepository {
  String? storedPath;
  String? removedPath;

  @override
  Future<String> uploadReceipt({
    required String groupId,
    required String expenseId,
    required Uint8List bytes,
    required String extension,
    String? previousPath,
  }) async {
    storedPath = '$groupId/$expenseId/receipt.$extension';
    return storedPath!;
  }

  @override
  Future<void> removeReceipt({
    required String expenseId,
    required String path,
  }) async {
    removedPath = path;
  }

  @override
  Future<String> createViewUrl(String path) async =>
      'https://signed.test/$path';
}

void main() {
  test('account controller saves profile photo and changes password', () async {
    final repository = FakeProfileRepository();
    final container = ProviderContainer(
      overrides: [profileRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final controller = container.read(accountControllerProvider.notifier);

    final saved = await controller.saveProfile(
      username: 'new_yoshi',
      fullName: 'New Yoshi',
      avatarBytes: Uint8List.fromList([1, 2, 3]),
      avatarExtension: 'png',
    );
    final changed = await controller.changePassword('friendly-password');

    expect(saved, isTrue);
    expect(changed, isTrue);
    expect(repository.username, 'new_yoshi');
    expect(repository.avatarUrl, 'https://example.test/avatar.png');
    expect(repository.password, 'friendly-password');
  });

  test(
    'receipt controller uploads and removes private receipt paths',
    () async {
      final repository = FakeReceiptRepository();
      final container = ProviderContainer(
        overrides: [receiptRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      final controller = container.read(receiptControllerProvider.notifier);

      final uploaded = await controller.upload(
        groupId: 'group-1',
        expenseId: 'expense-1',
        bytes: Uint8List.fromList([1, 2, 3]),
        extension: 'jpg',
      );
      final removed = await controller.remove(
        expenseId: 'expense-1',
        path: repository.storedPath!,
      );

      expect(uploaded, isTrue);
      expect(removed, isTrue);
      expect(repository.removedPath, 'group-1/expense-1/receipt.jpg');
    },
  );
}
