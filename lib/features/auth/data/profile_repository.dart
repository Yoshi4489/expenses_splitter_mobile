import 'dart:typed_data';

import 'package:expenses_splitter/features/auth/data/auth_repository.dart';
import 'package:expenses_splitter/features/auth/data/profile_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract interface class ProfileRepository {
  Future<ProfileModel> getProfile(String userId);

  Future<ProfileModel> updateProfile({
    required String username,
    required String fullName,
    String? avatarUrl,
  });

  Future<String> uploadAvatar({
    required Uint8List bytes,
    required String extension,
  });

  Future<void> updatePassword(String password);
}

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<ProfileModel> getProfile(String userId) async {
    final json = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .single();

    return ProfileModel.fromJson(json);
  }

  @override
  Future<ProfileModel> updateProfile({
    required String username,
    required String fullName,
    String? avatarUrl,
  }) async {
    final response = await _client.rpc(
      'update_my_profile',
      params: {
        'p_username': username.trim(),
        'p_full_name': fullName.trim(),
        'p_avatar_url': avatarUrl,
      },
    );
    return ProfileModel.fromJson(Map<String, dynamic>.from(response as Map));
  }

  @override
  Future<String> uploadAvatar({
    required Uint8List bytes,
    required String extension,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthException('Authentication is required.');
    final normalizedExtension = extension.toLowerCase().replaceAll('.', '');
    final path = '${user.id}/avatar.$normalizedExtension';
    await _client.storage
        .from('avatars')
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            upsert: true,
            contentType: _imageContentType(normalizedExtension),
          ),
        );
    return '${_client.storage.from('avatars').getPublicUrl(path)}?v=${DateTime.now().millisecondsSinceEpoch}';
  }

  @override
  Future<void> updatePassword(String password) async {
    await _client.auth.updateUser(UserAttributes(password: password));
  }

  String _imageContentType(String extension) => switch (extension) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    _ => 'image/jpeg',
  };
}

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return SupabaseProfileRepository(ref.watch(supabaseClientProvider));
});

final currentProfileProvider = FutureProvider.autoDispose<ProfileModel?>((
  ref,
) async {
  final user = ref.watch(authRepositoryProvider).currentUser;
  if (user == null) return null;

  return ref.watch(profileRepositoryProvider).getProfile(user.id);
});
