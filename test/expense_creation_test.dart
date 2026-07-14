import 'package:expenses_splitter/features/auth/data/profile_model.dart';
import 'package:expenses_splitter/features/expenses/application/expense_creation_controller.dart';
import 'package:expenses_splitter/features/expenses/data/expense_model.dart';
import 'package:expenses_splitter/features/expenses/data/expense_repository.dart';
import 'package:expenses_splitter/features/expenses/screens/add_expense_screen.dart';
import 'package:expenses_splitter/features/expenses/screens/expense_detail_screen.dart';
import 'package:expenses_splitter/features/groups/data/group_detail_model.dart';
import 'package:expenses_splitter/features/groups/data/group_model.dart';
import 'package:expenses_splitter/features/groups/data/group_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeExpenseRepository implements ExpenseRepository {
  FakeExpenseRepository({this.detail});

  final ExpenseDetailModel? detail;
  ExpenseDraft? submittedDraft;
  String? updatedExpenseId;
  String? deletedExpenseId;

  @override
  Future<ExpenseModel> createExpense(ExpenseDraft draft) async {
    submittedDraft = draft;
    return _model(draft);
  }

  @override
  Future<ExpenseDetailModel> getExpenseDetail(String expenseId) async {
    return detail ?? (throw StateError('No expense detail configured.'));
  }

  @override
  Future<ExpenseModel> updateExpense(
    String expenseId,
    ExpenseDraft draft,
  ) async {
    updatedExpenseId = expenseId;
    submittedDraft = draft;
    return _model(draft);
  }

  @override
  Future<void> deleteExpense(String expenseId) async {
    deletedExpenseId = expenseId;
  }

  ExpenseModel _model(ExpenseDraft draft) {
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

GroupDetailModel testDetail({bool includeSecondMember = false}) {
  final date = DateTime.utc(2026, 7, 13);
  final profile = ProfileModel(
    id: 'user-a',
    username: 'yoshi',
    fullName: 'Yoshi',
    role: 'user',
    createdAt: date,
    updatedAt: date,
  );
  final secondProfile = ProfileModel(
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
      createdBy: profile.id,
      createdAt: date,
      updatedAt: date,
    ),
    currentUserId: profile.id,
    members: [
      GroupMemberModel(profile: profile, role: 'owner', joinedAt: date),
      if (includeSecondMember)
        GroupMemberModel(
          profile: secondProfile,
          role: 'member',
          joinedAt: date,
        ),
    ],
    memberBalances: const [],
    expenses: const [],
  );
}

ExpenseDetailModel testExpenseDetail({bool canManage = true}) {
  final group = testDetail(includeSecondMember: true);
  final userA = group.members[0].profile;
  final userB = group.members[1].profile;
  return ExpenseDetailModel(
    expense: ExpenseModel(
      id: 'expense-1',
      groupId: group.group.id,
      description: 'Dinner',
      totalAmount: 30,
      currencyCode: 'USD',
      category: ExpenseCategory.food,
      expenseDate: DateTime.utc(2026, 7, 13),
      createdBy: userA.id,
      createdAt: DateTime.utc(2026, 7, 13),
    ),
    payerId: userA.id,
    splits: [
      ExpenseSplitDetail(profile: userA, paidAmount: 30, owedAmount: 15),
      ExpenseSplitDetail(profile: userB, paidAmount: 0, owedAmount: 15),
    ],
    canManage: canManage,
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

  test('percentage split reconciles rounding to the exact total', () {
    final shares = splitAmountByPercentages(10, {
      'user-a': 33.33,
      'user-b': 66.67,
    });

    expect(shares.map((share) => share.owedAmount), [3.33, 6.67]);
    expect(
      shares.fold<double>(0, (total, share) => total + share.owedAmount),
      10,
    );
  });

  test('share split supports relative weights and zero shares', () {
    final shares = splitAmountByShares(10, {
      'user-a': 1,
      'user-b': 2,
      'user-c': 0,
    });

    expect(shares.map((share) => share.owedAmount), [3.33, 6.67, 0]);
  });

  test('exact split rejects totals that do not match the expense', () {
    expect(
      () => splitAmountExactly(10, {'user-a': 4, 'user-b': 5}),
      throwsArgumentError,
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

  test(
    'expense controller updates and deletes through its repository',
    () async {
      final repository = FakeExpenseRepository();
      final container = ProviderContainer(
        overrides: [expenseRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      final draft = ExpenseDraft(
        groupId: 'group-1',
        description: 'Updated dinner',
        totalAmount: 30,
        currencyCode: 'USD',
        category: ExpenseCategory.food,
        expenseDate: DateTime.utc(2026, 7, 13),
        payerId: 'user-a',
        shares: const [ExpenseShare(userId: 'user-a', owedAmount: 30)],
      );
      final controller = container.read(
        expenseCreationControllerProvider.notifier,
      );

      final updated = await controller.updateExpense('expense-1', draft);
      final deleted = await controller.deleteExpense('expense-1');

      expect(updated?.description, 'Updated dinner');
      expect(repository.updatedExpenseId, 'expense-1');
      expect(deleted, isTrue);
      expect(repository.deletedExpenseId, 'expense-1');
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

  testWidgets('expense form exposes percentage inputs with equal defaults', (
    tester,
  ) async {
    final detail = testDetail(includeSecondMember: true);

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
    await tester.enterText(find.byKey(const Key('expenseAmount')), '10');
    await tester.drag(find.byType(ListView), const Offset(0, -1000));
    await tester.pump();
    final splitControl = tester.widget<SegmentedButton<ExpenseSplitMethod>>(
      find.byType(SegmentedButton<ExpenseSplitMethod>),
    );
    splitControl.onSelectionChanged?.call({ExpenseSplitMethod.percentage});
    await tester.pump();

    expect(find.byKey(const Key('split_percentage_user-a')), findsOneWidget);
    expect(find.byKey(const Key('split_percentage_user-b')), findsOneWidget);
    expect(find.text('100.00% of 100%'), findsOneWidget);
    expect(find.text('Owes USD 5.00'), findsNWidgets(2));
  });

  testWidgets('expense detail shows payer, shares, and management actions', (
    tester,
  ) async {
    final expenseDetail = testExpenseDetail();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          expenseRepositoryProvider.overrideWithValue(
            FakeExpenseRepository(detail: expenseDetail),
          ),
        ],
        child: const MaterialApp(
          home: ExpenseDetailScreen(groupId: 'group-1', expenseId: 'expense-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('USD 30.00'), findsAtLeastNWidgets(1));
    expect(find.text('Yoshi'), findsAtLeastNWidgets(1));
    expect(find.text('Sam'), findsOneWidget);
    expect(find.text('USD 15.00'), findsNWidgets(2));
    expect(find.byTooltip('Edit expense'), findsOneWidget);
    expect(find.byTooltip('Delete expense'), findsOneWidget);
  });

  testWidgets('edit form hydrates the stored expense as exact amounts', (
    tester,
  ) async {
    final groupDetail = testDetail(includeSecondMember: true);
    final expenseDetail = testExpenseDetail();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          groupRepositoryProvider.overrideWithValue(
            FakeExpenseGroupRepository(groupDetail),
          ),
          expenseRepositoryProvider.overrideWithValue(
            FakeExpenseRepository(detail: expenseDetail),
          ),
        ],
        child: const MaterialApp(
          home: AddExpenseScreen(groupId: 'group-1', expenseId: 'expense-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Edit Expense'), findsOneWidget);
    expect(find.text('Dinner'), findsOneWidget);
    expect(find.text('Save Changes'), findsOneWidget);
  });
}
