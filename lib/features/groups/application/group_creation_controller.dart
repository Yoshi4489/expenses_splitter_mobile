import 'package:expenses_splitter/features/auth/data/profile_model.dart';
import 'package:expenses_splitter/features/groups/data/group_model.dart';
import 'package:expenses_splitter/features/groups/data/group_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class GroupCreationState {
  const GroupCreationState({
    this.name = '',
    this.category = GroupCategory.trip,
    this.currencyCode = 'USD',
    this.simplifyDebts = true,
    this.selectedMembers = const [],
    this.submission = const AsyncData(null),
  });

  final String name;
  final GroupCategory category;
  final String currencyCode;
  final bool simplifyDebts;
  final List<ProfileModel> selectedMembers;
  final AsyncValue<GroupModel?> submission;

  GroupCreationState copyWith({
    String? name,
    GroupCategory? category,
    String? currencyCode,
    bool? simplifyDebts,
    List<ProfileModel>? selectedMembers,
    AsyncValue<GroupModel?>? submission,
  }) {
    return GroupCreationState(
      name: name ?? this.name,
      category: category ?? this.category,
      currencyCode: currencyCode ?? this.currencyCode,
      simplifyDebts: simplifyDebts ?? this.simplifyDebts,
      selectedMembers: selectedMembers ?? this.selectedMembers,
      submission: submission ?? this.submission,
    );
  }
}

class GroupCreationController extends Notifier<GroupCreationState> {
  @override
  GroupCreationState build() => const GroupCreationState();

  void reset() => state = const GroupCreationState();

  void setDetails({required String name, required GroupCategory category}) {
    state = state.copyWith(name: name.trim(), category: category);
  }

  void toggleMember(ProfileModel profile) {
    final isSelected = state.selectedMembers.any(
      (member) => member.id == profile.id,
    );

    state = state.copyWith(
      selectedMembers: isSelected
          ? state.selectedMembers
                .where((member) => member.id != profile.id)
                .toList(growable: false)
          : [...state.selectedMembers, profile],
    );
  }

  void setCurrency(String currencyCode) {
    state = state.copyWith(currencyCode: currencyCode);
  }

  void setSimplifyDebts(bool simplifyDebts) {
    state = state.copyWith(simplifyDebts: simplifyDebts);
  }

  Future<GroupModel?> createGroup() async {
    state = state.copyWith(submission: const AsyncLoading());
    try {
      final group = await ref
          .read(groupRepositoryProvider)
          .createGroup(
            name: state.name,
            category: state.category,
            currencyCode: state.currencyCode,
            simplifyDebts: state.simplifyDebts,
            memberIds: state.selectedMembers
                .map((member) => member.id)
                .toList(growable: false),
          );
      state = state.copyWith(submission: AsyncData(group));
      return group;
    } catch (error, stackTrace) {
      state = state.copyWith(submission: AsyncError(error, stackTrace));
      return null;
    }
  }
}

final groupCreationControllerProvider =
    NotifierProvider.autoDispose<GroupCreationController, GroupCreationState>(
      GroupCreationController.new,
    );
