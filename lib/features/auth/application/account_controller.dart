import 'dart:typed_data';

import 'package:expenses_splitter/features/auth/data/profile_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AccountController extends Notifier<AsyncValue<void>> {
  ProfileRepository get _repository => ref.read(profileRepositoryProvider);

  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> saveProfile({
    required String username,
    required String fullName,
    String? currentAvatarUrl,
    Uint8List? avatarBytes,
    String? avatarExtension,
  }) async {
    return _run(() async {
      var avatarUrl = currentAvatarUrl;
      if (avatarBytes != null && avatarExtension != null) {
        avatarUrl = await _repository.uploadAvatar(
          bytes: avatarBytes,
          extension: avatarExtension,
        );
      }
      await _repository.updateProfile(
        username: username,
        fullName: fullName,
        avatarUrl: avatarUrl,
      );
      ref.invalidate(currentProfileProvider);
    });
  }

  Future<bool> changePassword(String password) {
    return _run(() => _repository.updatePassword(password));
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

final accountControllerProvider =
    NotifierProvider<AccountController, AsyncValue<void>>(
      AccountController.new,
    );
