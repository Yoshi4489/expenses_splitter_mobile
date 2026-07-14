import 'dart:typed_data';

import 'package:expenses_splitter/core/widgets/default_app_bar.dart';
import 'package:expenses_splitter/core/widgets/main_navigation_bar.dart';
import 'package:expenses_splitter/features/auth/application/account_controller.dart';
import 'package:expenses_splitter/features/auth/application/auth_controller.dart';
import 'package:expenses_splitter/features/auth/data/profile_model.dart';
import 'package:expenses_splitter/features/auth/data/profile_repository.dart';
import 'package:expenses_splitter/features/auth/presentation/auth_error_message.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  final _profileKey = GlobalKey<FormState>();
  final _passwordKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  Uint8List? _avatarBytes;
  String? _avatarExtension;
  String? _avatarUrl;
  String? _loadedProfileId;

  @override
  void dispose() {
    _usernameController.dispose();
    _fullNameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(accountControllerProvider, (previous, next) {
      if (next case AsyncError(:final error)) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(authErrorMessage(error))));
      }
    });
    ref.listen(authControllerProvider, (previous, next) {
      if (next case AsyncError(:final error)) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(authErrorMessage(error))));
      }
    });
    final profile = ref.watch(currentProfileProvider);
    final accountState = ref.watch(accountControllerProvider);
    final authState = ref.watch(authControllerProvider);

    return Scaffold(
      appBar: const DefaultAppBar(title: 'Your account', showBackButton: false),
      bottomNavigationBar: const MainNavigationBar(
        selected: MainDestination.account,
      ),
      body: SafeArea(
        top: false,
        child: profile.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) =>
              _LoadError(onRetry: () => ref.invalidate(currentProfileProvider)),
          data: (value) {
            if (value == null) return const SizedBox.shrink();
            _loadProfileOnce(value);
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
              children: [
                _profileForm(value, accountState.isLoading),
                const SizedBox(height: 24),
                _passwordForm(accountState.isLoading),
                const SizedBox(height: 24),
                _sessionCard(authState.isLoading),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _profileForm(ProfileModel profile, bool loading) {
    return Form(
      key: _profileKey,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Profile', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 18),
              Center(
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 44,
                      foregroundImage: _avatarBytes != null
                          ? MemoryImage(_avatarBytes!)
                          : (_avatarUrl == null
                                    ? null
                                    : NetworkImage(_avatarUrl!))
                                as ImageProvider?,
                      child: const Icon(Icons.person_outline, size: 38),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: IconButton.filled(
                        tooltip: 'Choose profile photo',
                        onPressed: loading ? null : _pickAvatar,
                        icon: const Icon(Icons.photo_camera_outlined, size: 18),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _fullNameController,
                decoration: const InputDecoration(labelText: 'Full name'),
                textInputAction: TextInputAction.next,
                validator: _required,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _usernameController,
                decoration: const InputDecoration(
                  labelText: 'Username',
                  helperText: '3–30 letters, numbers, dots, or underscores',
                ),
                validator: (value) {
                  final username = value?.trim() ?? '';
                  if (!RegExp(r'^[A-Za-z0-9._]{3,30}$').hasMatch(username)) {
                    return 'Enter a valid username.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: loading ? null : _saveProfile,
                icon: const Icon(Icons.save_outlined),
                label: const Text('Save profile'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _passwordForm(bool loading) {
    return Form(
      key: _passwordKey,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Password', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 6),
              const Text(
                'Change it here while you are signed in. No email is required.',
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'New password'),
                validator: (value) => (value?.length ?? 0) < 8
                    ? 'Use at least 8 characters.'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _confirmPasswordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirm password',
                ),
                validator: (value) => value != _passwordController.text
                    ? 'Passwords do not match.'
                    : null,
              ),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: loading ? null : _changePassword,
                icon: const Icon(Icons.lock_reset_outlined),
                label: const Text('Change password'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sessionCard(bool loading) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.logout),
        title: const Text('Log out'),
        subtitle: const Text('Sign out of SplitShare on this device.'),
        enabled: !loading,
        onTap: loading
            ? null
            : () => ref.read(authControllerProvider.notifier).signOut(),
      ),
    );
  }

  void _loadProfileOnce(ProfileModel profile) {
    if (_loadedProfileId == profile.id) return;
    _loadedProfileId = profile.id;
    _usernameController.text = profile.username;
    _fullNameController.text = profile.fullName ?? '';
    _avatarUrl = profile.avatarUrl;
  }

  Future<void> _pickAvatar() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      imageQuality: 85,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _avatarBytes = bytes;
      _avatarExtension = file.name.split('.').last;
    });
  }

  Future<void> _saveProfile() async {
    if (!_profileKey.currentState!.validate()) return;
    final saved = await ref
        .read(accountControllerProvider.notifier)
        .saveProfile(
          username: _usernameController.text,
          fullName: _fullNameController.text,
          currentAvatarUrl: _avatarUrl,
          avatarBytes: _avatarBytes,
          avatarExtension: _avatarExtension,
        );
    if (!saved || !mounted) return;
    setState(() {
      _avatarBytes = null;
      _loadedProfileId = null;
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Profile updated.')));
  }

  Future<void> _changePassword() async {
    if (!_passwordKey.currentState!.validate()) return;
    final changed = await ref
        .read(accountControllerProvider.notifier)
        .changePassword(_passwordController.text);
    if (!changed || !mounted) return;
    _passwordController.clear();
    _confirmPasswordController.clear();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Password changed.')));
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'This field is required.' : null;
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: OutlinedButton.icon(
      onPressed: onRetry,
      icon: const Icon(Icons.refresh),
      label: const Text('Try loading your profile again'),
    ),
  );
}
