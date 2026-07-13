import 'package:expenses_splitter/core/routers/app_router.dart';
import 'package:expenses_splitter/features/auth/application/auth_controller.dart';
import 'package:expenses_splitter/features/auth/data/auth_repository.dart';
import 'package:expenses_splitter/features/auth/data/profile_model.dart';
import 'package:expenses_splitter/features/auth/screens/sign_in_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeAuthRepository implements AuthRepository {
  int signInCalls = 0;
  bool shouldRequireEmailConfirmation = false;

  @override
  User? get currentUser => null;

  @override
  Stream<AuthState> get authStateChanges => const Stream.empty();

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> signIn({required String email, required String password}) async {
    signInCalls++;
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<SignUpResult> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    return SignUpResult(
      requiresEmailConfirmation: shouldRequireEmailConfirmation,
    );
  }
}

void main() {
  group('auth routing', () {
    test('sends signed-out users to sign in', () {
      expect(authRedirect(isSignedIn: false, matchedLocation: '/'), '/sign-in');
    });

    test('sends signed-in users away from auth screens', () {
      expect(authRedirect(isSignedIn: true, matchedLocation: '/sign-in'), '/');
      expect(authRedirect(isSignedIn: true, matchedLocation: '/sign-up'), '/');
    });

    test('allows routes appropriate for the current session', () {
      expect(
        authRedirect(isSignedIn: false, matchedLocation: '/sign-in'),
        isNull,
      );
      expect(authRedirect(isSignedIn: true, matchedLocation: '/'), isNull);
    });
  });

  test('profile model reads the Supabase profile shape', () {
    final profile = ProfileModel.fromJson({
      'id': 'profile-id',
      'username': 'alex_12345678',
      'full_name': 'Alex Smith',
      'avatar_url': null,
      'role': 'user',
      'created_at': '2026-07-13T10:00:00.000Z',
      'updated_at': '2026-07-13T10:00:00.000Z',
    });

    expect(profile.fullName, 'Alex Smith');
    expect(profile.username, 'alex_12345678');
    expect(profile.role, 'user');
  });

  test('auth controller delegates valid login submissions', () async {
    final repository = FakeAuthRepository();
    final container = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    final succeeded = await container
        .read(authControllerProvider.notifier)
        .signIn(email: 'alex@example.com', password: 'password123');

    expect(succeeded, isTrue);
    expect(repository.signInCalls, 1);
    expect(container.read(authControllerProvider), const AsyncData<void>(null));
  });

  testWidgets('sign in form blocks an empty submission', (tester) async {
    final repository = FakeAuthRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(home: SignInScreen()),
      ),
    );

    await tester.tap(find.byKey(const Key('signInSubmit')));
    await tester.pump();

    expect(find.text('Enter your email address.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
    expect(repository.signInCalls, 0);
  });
}
