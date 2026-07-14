import 'package:expenses_splitter/features/auth/data/profile_model.dart';
import 'package:expenses_splitter/features/groups/application/group_management_controller.dart';
import 'package:expenses_splitter/features/groups/data/group_detail_model.dart';
import 'package:expenses_splitter/features/groups/data/group_management_repository.dart';
import 'package:expenses_splitter/features/groups/data/group_model.dart';
import 'package:expenses_splitter/features/groups/data/group_repository.dart';
import 'package:expenses_splitter/features/groups/screens/group_settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeGroupManagementRepository implements GroupManagementRepository {
  String? updatedName;
  String? addedUserId;
  String? removedUserId;
  String? newOwnerId;
  bool left = false;
  bool deleted = false;

  @override
  Future<GroupModel> updateGroup({
    required String groupId,
    required String name,
    required GroupCategory category,
    required String currencyCode,
    required bool simplifyDebts,
  }) async {
    updatedName = name;
    return managementDetail(isOwner: true).group;
  }

  @override
  Future<void> addMember(String groupId, String userId) async {
    addedUserId = userId;
  }

  @override
  Future<void> removeMember(String groupId, String userId) async {
    removedUserId = userId;
  }

  @override
  Future<void> transferOwnership(String groupId, String newOwnerId) async {
    this.newOwnerId = newOwnerId;
  }

  @override
  Future<void> leaveGroup(String groupId) async {
    left = true;
  }

  @override
  Future<void> deleteGroup(String groupId) async {
    deleted = true;
  }
}

class FakeSettingsGroupRepository implements GroupRepository {
  FakeSettingsGroupRepository(this.detail);

  final GroupDetailModel detail;

  @override
  Future<GroupDetailModel> getGroupDetail(String groupId) async => detail;

  @override
  Future<List<GroupSummaryModel>> listGroups() async => const [];

  @override
  Future<List<ProfileModel>> listAvailableMembers() async => const [];

  @override
  Future<GroupModel> createGroup({
    required String name,
    required GroupCategory category,
    required String currencyCode,
    required bool simplifyDebts,
    required List<String> memberIds,
  }) {
    throw UnimplementedError();
  }
}

GroupDetailModel managementDetail({required bool isOwner}) {
  final date = DateTime.utc(2026, 7, 14);
  final current = ProfileModel(
    id: 'user-a',
    username: 'yoshi',
    fullName: 'Yoshi',
    role: 'user',
    createdAt: date,
    updatedAt: date,
  );
  final other = ProfileModel(
    id: 'user-b',
    username: 'sam',
    fullName: 'Sam',
    role: 'user',
    createdAt: date,
    updatedAt: date,
  );
  return GroupDetailModel(
    group: GroupModel(
      id: 'group-1',
      name: 'Bali Trip',
      category: GroupCategory.trip,
      currencyCode: 'USD',
      simplifyDebts: true,
      createdBy: isOwner ? current.id : other.id,
      createdAt: date,
      updatedAt: date,
    ),
    currentUserId: current.id,
    members: [
      GroupMemberModel(
        profile: current,
        role: isOwner ? 'owner' : 'member',
        joinedAt: date,
      ),
      GroupMemberModel(
        profile: other,
        role: isOwner ? 'member' : 'owner',
        joinedAt: date,
      ),
    ],
    memberBalances: const [],
    expenses: const [],
  );
}

void main() {
  test('group management controller delegates every owner operation', () async {
    final repository = FakeGroupManagementRepository();
    final container = ProviderContainer(
      overrides: [
        groupManagementRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    final controller = container.read(
      groupManagementControllerProvider.notifier,
    );

    expect(
      await controller.updateGroup(
        groupId: 'group-1',
        name: 'Updated Trip',
        category: GroupCategory.trip,
        currencyCode: 'USD',
        simplifyDebts: true,
      ),
      isTrue,
    );
    await controller.addMember('group-1', 'user-c');
    await controller.removeMember('group-1', 'user-b');
    await controller.transferOwnership('group-1', 'user-b');
    await controller.leaveGroup('group-1');
    await controller.deleteGroup('group-1');

    expect(repository.updatedName, 'Updated Trip');
    expect(repository.addedUserId, 'user-c');
    expect(repository.removedUserId, 'user-b');
    expect(repository.newOwnerId, 'user-b');
    expect(repository.left, isTrue);
    expect(repository.deleted, isTrue);
  });

  testWidgets('owner sees editing and member-management controls', (
    tester,
  ) async {
    final repository = FakeGroupManagementRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          groupRepositoryProvider.overrideWithValue(
            FakeSettingsGroupRepository(managementDetail(isOwner: true)),
          ),
          groupManagementRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(home: GroupSettingsScreen(groupId: 'group-1')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Group details'), findsOneWidget);
    expect(find.text('Save changes'), findsOneWidget);
    expect(find.text('Add'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pump();
    expect(find.text('Owner'), findsOneWidget);
  });

  testWidgets('regular member sees leave control but no owner editor', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          groupRepositoryProvider.overrideWithValue(
            FakeSettingsGroupRepository(managementDetail(isOwner: false)),
          ),
          groupManagementRepositoryProvider.overrideWithValue(
            FakeGroupManagementRepository(),
          ),
        ],
        child: const MaterialApp(home: GroupSettingsScreen(groupId: 'group-1')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Group details'), findsNothing);
    expect(find.text('Save changes'), findsNothing);
    expect(find.text('Leave group'), findsOneWidget);
    expect(find.text('Delete group'), findsNothing);
  });
}
