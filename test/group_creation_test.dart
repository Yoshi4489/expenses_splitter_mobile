import 'package:expenses_splitter/features/auth/data/profile_model.dart';
import 'package:expenses_splitter/features/groups/application/group_creation_controller.dart';
import 'package:expenses_splitter/features/groups/data/group_model.dart';
import 'package:expenses_splitter/features/groups/data/group_detail_model.dart';
import 'package:expenses_splitter/features/groups/data/group_repository.dart';
import 'package:expenses_splitter/features/groups/screens/create_group_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeGroupRepository implements GroupRepository {
  int createCalls = 0;
  String? submittedName;
  GroupCategory? submittedCategory;
  List<String>? submittedMemberIds;

  @override
  Future<List<ProfileModel>> listAvailableMembers() async => const [];

  @override
  Future<List<GroupSummaryModel>> listGroups() async => const [];

  @override
  Future<GroupDetailModel> getGroupDetail(String groupId) {
    throw UnimplementedError();
  }

  @override
  Future<GroupModel> createGroup({
    required String name,
    required GroupCategory category,
    required String currencyCode,
    required bool simplifyDebts,
    required List<String> memberIds,
  }) async {
    createCalls++;
    submittedName = name;
    submittedCategory = category;
    submittedMemberIds = memberIds;

    return GroupModel(
      id: 'group-id',
      name: name,
      category: category,
      currencyCode: currencyCode,
      simplifyDebts: simplifyDebts,
      createdBy: 'owner-id',
      createdAt: DateTime.utc(2026, 7, 13),
      updatedAt: DateTime.utc(2026, 7, 13),
    );
  }
}

void main() {
  test('group model reads the Supabase group shape', () {
    final group = GroupModel.fromJson({
      'id': 'group-id',
      'name': 'Summer Roadtrip',
      'category': 'trip',
      'currency_code': 'USD',
      'simplify_debts': true,
      'created_by': 'owner-id',
      'created_at': '2026-07-13T10:00:00.000Z',
      'updated_at': '2026-07-13T10:00:00.000Z',
    });

    expect(group.name, 'Summer Roadtrip');
    expect(group.category, GroupCategory.trip);
    expect(group.currencyCode, 'USD');
    expect(group.simplifyDebts, isTrue);
  });

  test('group controller sends the complete draft to its repository', () async {
    final repository = FakeGroupRepository();
    final container = ProviderContainer(
      overrides: [groupRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    final controller = container.read(groupCreationControllerProvider.notifier);
    controller.setDetails(
      name: '  Apartment 4B  ',
      category: GroupCategory.home,
    );
    controller.setCurrency('EUR');
    controller.setSimplifyDebts(false);

    final result = await controller.createGroup();

    expect(result?.name, 'Apartment 4B');
    expect(repository.createCalls, 1);
    expect(repository.submittedName, 'Apartment 4B');
    expect(repository.submittedCategory, GroupCategory.home);
    expect(repository.submittedMemberIds, isEmpty);
  });

  testWidgets('details step requires a group name', (tester) async {
    final repository = FakeGroupRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [groupRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(home: CreateGroupScreen()),
      ),
    );

    await tester.tap(find.byKey(const Key('groupContinue')));
    await tester.pump();

    expect(find.text('Enter a group name.'), findsOneWidget);
    expect(find.text('Step 1 of 3'), findsOneWidget);
  });

  testWidgets('valid details advance to the member step', (tester) async {
    final repository = FakeGroupRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [groupRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(home: CreateGroupScreen()),
      ),
    );

    await tester.enterText(
      find.byKey(const Key('groupName')),
      'Bali Trip 2026',
    );
    await tester.tap(find.byKey(const Key('category_trip')));
    await tester.tap(find.byKey(const Key('groupContinue')));
    await tester.pumpAndSettle();

    expect(find.text('Step 2 of 3'), findsOneWidget);
    expect(find.text('Add Members'), findsOneWidget);
  });
}
