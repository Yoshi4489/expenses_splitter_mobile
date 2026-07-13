import 'package:expenses_splitter/features/auth/data/profile_model.dart';
import 'package:expenses_splitter/features/expenses/application/expense_creation_controller.dart';
import 'package:expenses_splitter/features/expenses/data/expense_model.dart';
import 'package:expenses_splitter/features/expenses/data/expense_repository.dart';
import 'package:expenses_splitter/features/expenses/screens/add_expense_screen.dart';
import 'package:expenses_splitter/features/groups/data/group_detail_model.dart';
import 'package:expenses_splitter/features/groups/data/group_model.dart';
import 'package:expenses_splitter/features/groups/data/group_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeExpenseRepository implements ExpenseRepository {
  ExpenseDraft? submittedDraft;

  @override
  Future<ExpenseModel> createExpense(ExpenseDraft draft) async {
    submittedDraft = draft;
    return ExpenseModel(
      id: 'expense-1',
      groupId: draft.groupId,
      description: draft.description,
      totalAmount: draft.totalAmount,
      currencyCode: draft.currencyCode,
      category: draft.category,
      expenseDate: draft.expenseDate,
      createdBy: 'user-a',
      createdAt: DateTime.utc(2026, 7, 13),
    );
  }
}

class FakeExpenseGroupRepository implements GroupRepository {
  FakeExpenseGroupRepository(this.detail);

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

GroupDetailModel testDetail() {
  final date = DateTime.utc(2026, 7, 13);
  final profile = ProfileModel(
    id: 'user-a',
    username: 'yoshi',
    fullName: 'Yoshi',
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
      createdBy: profile.id,
      createdAt: date,
      updatedAt: date,
    ),
    currentUserId: profile.id,
    members: [
      GroupMemberModel(profile: profile, role: 'owner', joinedAt: date),
    ],
    memberBalances: const [],
    expenses: const [],
  );
}

void main() {
  test('equal split allocates every cent exactly once', () {
    final shares = splitAmountEqually(10, ['user-c', 'user-a', 'user-b']);

    expect(shares.map((share) => share.userId), ['user-a', 'user-b', 'user-c']);
    expect(shares.map((share) => share.owedAmount), [3.34, 3.33, 3.33]);
    expect(
      shares.fold<double>(0, (total, share) => total + share.owedAmount),
      closeTo(10, 0.001),
    );
  });

  test(
    'expense controller sends the complete draft to its repository',
    () async {
      final repository = FakeExpenseRepository();
      final container = ProviderContainer(
        overrides: [expenseRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      final draft = ExpenseDraft(
        groupId: 'group-1',
        description: 'Dinner',
        totalAmount: 25,
        currencyCode: 'USD',
        category: ExpenseCategory.food,
        expenseDate: DateTime.utc(2026, 7, 13),
        payerId: 'user-a',
        shares: const [ExpenseShare(userId: 'user-a', owedAmount: 25)],
      );

      final result = await container
          .read(expenseCreationControllerProvider.notifier)
          .createExpense(draft);

      expect(result?.description, 'Dinner');
      expect(repository.submittedDraft, same(draft));
    },
  );

  testWidgets('expense form validates description and amount', (tester) async {
    final detail = testDetail();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          groupRepositoryProvider.overrideWithValue(
            FakeExpenseGroupRepository(detail),
          ),
          expenseRepositoryProvider.overrideWithValue(FakeExpenseRepository()),
        ],
        child: const MaterialApp(home: AddExpenseScreen(groupId: 'group-1')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('saveExpense')));
    await tester.pump();

    expect(find.text('Enter a description.'), findsOneWidget);
    expect(find.text('Enter a valid amount.'), findsOneWidget);
  });
}
