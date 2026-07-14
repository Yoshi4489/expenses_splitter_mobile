import 'package:expenses_splitter/features/auth/data/profile_model.dart';
import 'package:expenses_splitter/features/groups/data/group_detail_model.dart';
import 'package:expenses_splitter/features/groups/data/group_model.dart';
import 'package:expenses_splitter/features/groups/data/group_repository.dart';
import 'package:expenses_splitter/features/settlements/application/settlement_controller.dart';
import 'package:expenses_splitter/features/settlements/data/settlement_model.dart';
import 'package:expenses_splitter/features/settlements/data/settlement_repository.dart';
import 'package:expenses_splitter/features/settlements/domain/settlement_simplifier.dart';
import 'package:expenses_splitter/features/settlements/screens/record_settlement_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeSettlementRepository implements SettlementRepository {
  SettlementDraft? submittedDraft;
  SettlementStatus? updatedStatus;

  @override
  Future<List<SettlementModel>> listSettlements(String groupId) async =>
      const [];

  @override
  Future<SettlementModel> createSettlement(SettlementDraft draft) async {
    submittedDraft = draft;
    final detail = settlementGroupDetail();
    return SettlementModel(
      id: 'settlement-1',
      groupId: draft.groupId,
      payer: detail.members.first.profile,
      receiver: detail.members.last.profile,
      amount: draft.amount,
      paymentMethod: draft.paymentMethod,
      status: draft.status,
      note: draft.note,
      createdAt: DateTime.utc(2026, 7, 14),
    );
  }

  @override
  Future<SettlementModel> updateStatus(
    String settlementId,
    SettlementStatus status,
  ) async {
    updatedStatus = status;
    final detail = settlementGroupDetail();
    return SettlementModel(
      id: settlementId,
      groupId: detail.group.id,
      payer: detail.members.first.profile,
      receiver: detail.members.last.profile,
      amount: 25,
      paymentMethod: PaymentMethod.cash,
      status: status,
      createdAt: DateTime.utc(2026, 7, 14),
    );
  }
}

class FakeSettlementGroupRepository implements GroupRepository {
  @override
  Future<GroupDetailModel> getGroupDetail(String groupId) async {
    return settlementGroupDetail();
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

GroupDetailModel settlementGroupDetail() {
  final date = DateTime.utc(2026, 7, 14);
  final yoshi = ProfileModel(
    id: 'user-a',
    username: 'yoshi',
    fullName: 'Yoshi',
    role: 'user',
    createdAt: date,
    updatedAt: date,
  );
  final sam = ProfileModel(
    id: 'user-b',
    username: 'sam',
    fullName: 'Sam',
    role: 'user',
    createdAt: date,
    updatedAt: date,
  );
  final owner = GroupMemberModel(profile: yoshi, role: 'owner', joinedAt: date);
  final member = GroupMemberModel(profile: sam, role: 'member', joinedAt: date);
  return GroupDetailModel(
    group: GroupModel(
      id: 'group-1',
      name: 'Bali Trip',
      category: GroupCategory.trip,
      currencyCode: 'USD',
      simplifyDebts: true,
      createdBy: yoshi.id,
      createdAt: date,
      updatedAt: date,
    ),
    currentUserId: yoshi.id,
    members: [owner, member],
    memberBalances: [
      MemberBalanceModel(member: owner, amount: -25),
      MemberBalanceModel(member: member, amount: 25),
    ],
    expenses: const [],
  );
}

void main() {
  test('settlement simplifier pays debtors directly to creditors', () {
    final suggestions = simplifySettlements({
      'creditor': 60,
      'debtor-a': -40,
      'debtor-b': -20,
    });

    expect(suggestions, hasLength(2));
    expect(suggestions[0].payerId, 'debtor-a');
    expect(suggestions[0].receiverId, 'creditor');
    expect(suggestions[0].amount, 40);
    expect(suggestions[1].amount, 20);
  });

  test('settlement simplifier preserves every cent with few payments', () {
    final suggestions = simplifySettlements({
      'a': 50,
      'b': 30,
      'c': -60,
      'd': -20,
    });

    expect(suggestions.length, lessThanOrEqualTo(3));
    expect(
      suggestions.fold<double>(0, (total, item) => total + item.amount),
      80,
    );
  });

  test('settlement controller submits payment status and method', () async {
    final repository = FakeSettlementRepository();
    final container = ProviderContainer(
      overrides: [settlementRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    const draft = SettlementDraft(
      groupId: 'group-1',
      payerId: 'user-a',
      receiverId: 'user-b',
      amount: 25,
      paymentMethod: PaymentMethod.cash,
      status: SettlementStatus.completed,
      note: 'Paid in person',
    );

    final result = await container
        .read(settlementControllerProvider.notifier)
        .createSettlement(draft);

    expect(result?.amount, 25);
    expect(repository.submittedDraft, same(draft));

    final updated = await container
        .read(settlementControllerProvider.notifier)
        .updateStatus('settlement-1', SettlementStatus.completed);
    expect(updated?.status, SettlementStatus.completed);
    expect(repository.updatedStatus, SettlementStatus.completed);
  });

  testWidgets('record-payment form validates an empty amount', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          groupRepositoryProvider.overrideWithValue(
            FakeSettlementGroupRepository(),
          ),
          settlementRepositoryProvider.overrideWithValue(
            FakeSettlementRepository(),
          ),
        ],
        child: const MaterialApp(
          home: RecordSettlementScreen(groupId: 'group-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('saveSettlement')));
    await tester.pump();

    expect(find.text('Enter a valid amount.'), findsOneWidget);
  });

  testWidgets('suggested payment prefills payer, receiver, and amount', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          groupRepositoryProvider.overrideWithValue(
            FakeSettlementGroupRepository(),
          ),
          settlementRepositoryProvider.overrideWithValue(
            FakeSettlementRepository(),
          ),
        ],
        child: const MaterialApp(
          home: RecordSettlementScreen(
            groupId: 'group-1',
            initialPayerId: 'user-a',
            initialReceiverId: 'user-b',
            initialAmount: 25,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('25.00'), findsOneWidget);
    expect(find.text('Bank transfer'), findsOneWidget);
  });
}
