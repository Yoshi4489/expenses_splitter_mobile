import 'package:expenses_splitter/features/groups/data/group_model.dart';
import 'package:expenses_splitter/features/invitations/data/invitation_model.dart';
import 'package:expenses_splitter/features/invitations/data/invitation_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class InvitationController extends Notifier<AsyncValue<Object?>> {
  @override
  AsyncValue<Object?> build() => const AsyncData(null);

  Future<GroupInvitationModel?> createInvitation(
    String groupId, {
    String? inviteeId,
  }) => _run(
    () => ref
        .read(invitationRepositoryProvider)
        .createInvitation(groupId, inviteeId: inviteeId),
  );

  Future<GroupModel?> acceptInvitation(String code) =>
      _run(() => ref.read(invitationRepositoryProvider).acceptInvitation(code));

  Future<bool> declineInvitation(String invitationId) => _runBool(
    () =>
        ref.read(invitationRepositoryProvider).declineInvitation(invitationId),
  );

  Future<bool> cancelInvitation(String invitationId) => _runBool(
    () => ref.read(invitationRepositoryProvider).cancelInvitation(invitationId),
  );

  Future<T?> _run<T>(Future<T> Function() action) async {
    state = const AsyncLoading();
    try {
      final result = await action();
      state = AsyncData(result);
      return result;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      return null;
    }
  }

  Future<bool> _runBool(Future<void> Function() action) async {
    state = const AsyncLoading();
    try {
      await action();
      state = const AsyncData(null);
      return true;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      return false;
    }
  }
}

final invitationControllerProvider =
    NotifierProvider.autoDispose<InvitationController, AsyncValue<Object?>>(
      InvitationController.new,
    );
