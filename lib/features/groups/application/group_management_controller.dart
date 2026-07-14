import 'package:expenses_splitter/features/groups/data/group_management_repository.dart';
import 'package:expenses_splitter/features/groups/data/group_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class GroupManagementController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> updateGroup({
    required String groupId,
    required String name,
    required GroupCategory category,
    required String currencyCode,
    required bool simplifyDebts,
  }) {
    return _run(
      () => ref
          .read(groupManagementRepositoryProvider)
          .updateGroup(
            groupId: groupId,
            name: name,
            category: category,
            currencyCode: currencyCode,
            simplifyDebts: simplifyDebts,
          ),
    );
  }

  Future<bool> addMember(String groupId, String userId) => _run(
    () =>
        ref.read(groupManagementRepositoryProvider).addMember(groupId, userId),
  );

  Future<bool> removeMember(String groupId, String userId) => _run(
    () => ref
        .read(groupManagementRepositoryProvider)
        .removeMember(groupId, userId),
  );

  Future<bool> transferOwnership(String groupId, String newOwnerId) => _run(
    () => ref
        .read(groupManagementRepositoryProvider)
        .transferOwnership(groupId, newOwnerId),
  );

  Future<bool> leaveGroup(String groupId) => _run(
    () => ref.read(groupManagementRepositoryProvider).leaveGroup(groupId),
  );

  Future<bool> deleteGroup(String groupId) => _run(
    () => ref.read(groupManagementRepositoryProvider).deleteGroup(groupId),
  );

  Future<bool> _run(Future<Object?> Function() action) async {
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

final groupManagementControllerProvider =
    NotifierProvider.autoDispose<GroupManagementController, AsyncValue<void>>(
      GroupManagementController.new,
    );
