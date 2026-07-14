import 'package:expenses_splitter/features/auth/data/profile_model.dart';
import 'package:expenses_splitter/features/groups/data/group_detail_model.dart';
import 'package:expenses_splitter/features/groups/data/group_model.dart';
import 'package:expenses_splitter/features/groups/data/group_repository.dart';
import 'package:expenses_splitter/features/invitations/application/invitation_controller.dart';
import 'package:expenses_splitter/features/invitations/data/invitation_model.dart';
import 'package:expenses_splitter/features/invitations/data/invitation_repository.dart';
import 'package:expenses_splitter/features/invitations/screens/invitations_screen.dart';
import 'package:expenses_splitter/features/invitations/screens/invite_group_screen.dart';
import 'package:expenses_splitter/features/invitations/screens/join_group_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeInvitationRepository implements InvitationRepository {
  String? createdInviteeId;
  String? acceptedCode;
  String? declinedId;
  String? cancelledId;

  @override
  Future<List<GroupInvitationModel>> listMyPendingInvitations() async => [
    invitationFixture(),
  ];

  @override
  Future<List<GroupInvitationModel>> listGroupInvitations(
    String groupId,
  ) async {
    return const [];
  }

  @override
  Future<GroupInvitationModel> createInvitation(
    String groupId, {
    String? inviteeId,
  }) async {
    createdInviteeId = inviteeId;
    return invitationFixture(invitee: inviteeId == null ? null : samProfile());
  }

  @override
  Future<GroupModel> acceptInvitation(String code) async {
    acceptedCode = code;
    return invitationGroup();
  }

  @override
  Future<void> declineInvitation(String invitationId) async {
    declinedId = invitationId;
  }

  @override
  Future<void> cancelInvitation(String invitationId) async {
    cancelledId = invitationId;
  }

  @override
  Future<List<ProfileModel>> searchUsers(String query) async => [samProfile()];
}

class FakeInvitationGroupRepository implements GroupRepository {
  @override
  Future<GroupDetailModel> getGroupDetail(String groupId) async {
    final owner = yoshiProfile();
    return GroupDetailModel(
      group: invitationGroup(),
      currentUserId: owner.id,
      members: [
        GroupMemberModel(
          profile: owner,
          role: 'owner',
          joinedAt: DateTime.utc(2026, 7, 14),
        ),
      ],
      memberBalances: const [],
      expenses: const [],
    );
  }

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

ProfileModel yoshiProfile() => ProfileModel(
  id: 'user-a',
  username: 'yoshi',
  fullName: 'Yoshi',
  role: 'user',
  createdAt: DateTime.utc(2026, 7, 14),
  updatedAt: DateTime.utc(2026, 7, 14),
);

ProfileModel samProfile() => ProfileModel(
  id: 'user-b',
  username: 'sam',
  fullName: 'Sam',
  role: 'user',
  createdAt: DateTime.utc(2026, 7, 14),
  updatedAt: DateTime.utc(2026, 7, 14),
);

GroupModel invitationGroup() => GroupModel(
  id: 'group-1',
  name: 'Bali Trip',
  category: GroupCategory.trip,
  currencyCode: 'USD',
  simplifyDebts: true,
  createdBy: 'user-a',
  createdAt: DateTime.utc(2026, 7, 14),
  updatedAt: DateTime.utc(2026, 7, 14),
);

GroupInvitationModel invitationFixture({ProfileModel? invitee}) {
  return GroupInvitationModel(
    id: 'invite-1',
    group: invitationGroup(),
    invitedBy: yoshiProfile(),
    invitee: invitee ?? samProfile(),
    code: 'AB12CD34',
    status: InvitationStatus.pending,
    expiresAt: DateTime.utc(2026, 7, 21),
    createdAt: DateTime.utc(2026, 7, 14),
  );
}

void main() {
  test(
    'invitation controller handles create, accept, decline, and cancel',
    () async {
      final repository = FakeInvitationRepository();
      final container = ProviderContainer(
        overrides: [invitationRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      final controller = container.read(invitationControllerProvider.notifier);

      final created = await controller.createInvitation(
        'group-1',
        inviteeId: 'user-b',
      );
      final joined = await controller.acceptInvitation('AB12CD34');
      final declined = await controller.declineInvitation('invite-1');
      final cancelled = await controller.cancelInvitation('invite-2');

      expect(created?.code, 'AB12CD34');
      expect(repository.createdInviteeId, 'user-b');
      expect(joined?.id, 'group-1');
      expect(repository.acceptedCode, 'AB12CD34');
      expect(declined, isTrue);
      expect(cancelled, isTrue);
    },
  );

  testWidgets('join screen validates an empty invitation code', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          invitationRepositoryProvider.overrideWithValue(
            FakeInvitationRepository(),
          ),
        ],
        child: const MaterialApp(home: JoinGroupScreen()),
      ),
    );
    await tester.tap(find.byKey(const Key('joinGroup')));
    await tester.pump();

    expect(find.text('Enter an eight-character invite code.'), findsOneWidget);
  });

  testWidgets('invitations inbox displays targeted group invitations', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          invitationRepositoryProvider.overrideWithValue(
            FakeInvitationRepository(),
          ),
        ],
        child: const MaterialApp(home: InvitationsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bali Trip'), findsOneWidget);
    expect(find.text('Yoshi invited you to join this group.'), findsOneWidget);
    expect(find.text('Accept'), findsOneWidget);
    expect(find.text('Decline'), findsOneWidget);
  });

  testWidgets('group owner can generate a free invite code', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          groupRepositoryProvider.overrideWithValue(
            FakeInvitationGroupRepository(),
          ),
          invitationRepositoryProvider.overrideWithValue(
            FakeInvitationRepository(),
          ),
        ],
        child: const MaterialApp(home: InviteGroupScreen(groupId: 'group-1')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('generateInviteCode')));
    await tester.pumpAndSettle();

    expect(find.text('AB12CD34'), findsOneWidget);
    expect(find.text('Copy invite'), findsOneWidget);
  });
}
