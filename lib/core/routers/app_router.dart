import 'dart:async';

import 'package:expenses_splitter/features/auth/data/auth_repository.dart';
import 'package:expenses_splitter/features/auth/screens/account_screen.dart';
import 'package:expenses_splitter/features/auth/screens/sign_in_screen.dart';
import 'package:expenses_splitter/features/auth/screens/sign_up_screen.dart';
import 'package:expenses_splitter/features/dashboard/screens/home_screen.dart';
import 'package:expenses_splitter/features/expenses/screens/add_expense_screen.dart';
import 'package:expenses_splitter/features/expenses/screens/expense_detail_screen.dart';
import 'package:expenses_splitter/features/groups/screens/create_group_screen.dart';
import 'package:expenses_splitter/features/groups/screens/group_detail_screen.dart';
import 'package:expenses_splitter/features/groups/screens/group_settings_screen.dart';
import 'package:expenses_splitter/features/groups/screens/my_groups_screen.dart';
import 'package:expenses_splitter/features/invitations/screens/invitations_screen.dart';
import 'package:expenses_splitter/features/invitations/screens/invite_group_screen.dart';
import 'package:expenses_splitter/features/invitations/screens/join_group_screen.dart';
import 'package:expenses_splitter/features/settlements/screens/record_settlement_screen.dart';
import 'package:expenses_splitter/features/settlements/screens/settlement_history_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

String? authRedirect({
  required bool isSignedIn,
  required String matchedLocation,
}) {
  final isAuthRoute =
      matchedLocation == '/sign-in' || matchedLocation == '/sign-up';

  if (!isSignedIn && !isAuthRoute) return '/sign-in';
  if (isSignedIn && isAuthRoute) return '/';
  return null;
}

class AuthRefreshNotifier extends ChangeNotifier {
  AuthRefreshNotifier(Stream<AuthState> authStateChanges) {
    _subscription = authStateChanges.listen(
      (_) => notifyListeners(),
      onError: (Object error, StackTrace stackTrace) {
        // An offline token refresh must not crash the app. The existing session
        // remains the source of truth until Supabase emits another auth event.
      },
    );
  }

  late final StreamSubscription<AuthState> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final authRepository = ref.watch(authRepositoryProvider);
  final refreshNotifier = AuthRefreshNotifier(authRepository.authStateChanges);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      return authRedirect(
        isSignedIn: authRepository.currentUser != null,
        matchedLocation: state.matchedLocation,
      );
    },
    routes: [
      GoRoute(
        path: '/',
        name: 'dashboard',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/sign-in',
        name: 'sign-in',
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: '/sign-up',
        name: 'sign-up',
        builder: (context, state) => const SignUpScreen(),
      ),
      GoRoute(
        path: '/account',
        name: 'account',
        builder: (context, state) => const AccountScreen(),
      ),
      GoRoute(
        path: '/groups',
        name: 'groups',
        builder: (context, state) => const MyGroupsScreen(),
      ),
      GoRoute(
        path: '/invitations',
        name: 'invitations',
        builder: (context, state) => const InvitationsScreen(),
      ),
      GoRoute(
        path: '/groups/join',
        name: 'join-group',
        builder: (context, state) => const JoinGroupScreen(),
      ),
      GoRoute(
        path: '/groups/create',
        name: 'create-group',
        builder: (context, state) => const CreateGroupScreen(),
      ),
      GoRoute(
        path: '/groups/:groupId',
        name: 'group-detail',
        builder: (context, state) =>
            GroupDetailScreen(groupId: state.pathParameters['groupId']!),
      ),
      GoRoute(
        path: '/groups/:groupId/settings',
        name: 'group-settings',
        builder: (context, state) =>
            GroupSettingsScreen(groupId: state.pathParameters['groupId']!),
      ),
      GoRoute(
        path: '/groups/:groupId/expenses/new',
        name: 'add-expense',
        builder: (context, state) =>
            AddExpenseScreen(groupId: state.pathParameters['groupId']!),
      ),
      GoRoute(
        path: '/groups/:groupId/expenses/:expenseId',
        name: 'expense-detail',
        builder: (context, state) => ExpenseDetailScreen(
          groupId: state.pathParameters['groupId']!,
          expenseId: state.pathParameters['expenseId']!,
        ),
      ),
      GoRoute(
        path: '/groups/:groupId/invite',
        name: 'invite-group',
        builder: (context, state) =>
            InviteGroupScreen(groupId: state.pathParameters['groupId']!),
      ),
      GoRoute(
        path: '/groups/:groupId/expenses/:expenseId/edit',
        name: 'edit-expense',
        builder: (context, state) => AddExpenseScreen(
          groupId: state.pathParameters['groupId']!,
          expenseId: state.pathParameters['expenseId']!,
        ),
      ),
      GoRoute(
        path: '/groups/:groupId/settlements',
        name: 'settlement-history',
        builder: (context, state) =>
            SettlementHistoryScreen(groupId: state.pathParameters['groupId']!),
      ),
      GoRoute(
        path: '/groups/:groupId/settlements/new',
        name: 'record-settlement',
        builder: (context, state) => RecordSettlementScreen(
          groupId: state.pathParameters['groupId']!,
          initialPayerId: state.uri.queryParameters['payerId'],
          initialReceiverId: state.uri.queryParameters['receiverId'],
          initialAmount: double.tryParse(
            state.uri.queryParameters['amount'] ?? '',
          ),
        ),
      ),
    ],
  );
});
