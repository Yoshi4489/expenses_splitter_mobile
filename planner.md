# SplitShare Testing Planner

## 1. Purpose and baseline

This document defines the automated, backend, manual, accessibility, performance, and release testing required for the SplitShare expense-splitting app. It is intended to be used as both an implementation backlog and a release checklist.

Baseline recorded on 2026-07-15:

- `flutter analyze --no-pub` completes with no issues.
- `flutter test --no-pub` passes all 38 existing tests.
- Existing tests cover authentication routing, group creation and management, invitations, expense splitting and management, dashboard summaries, receipts, group balances, and settlements.

### Priority definitions

- **P0:** Financial correctness, security, or a critical user journey. A failure blocks release.
- **P1:** Important behavior, recovery, permissions, or usability. A failure normally blocks release.
- **P2:** Quality improvements and lower-risk compatibility checks. A failure requires triage before release.

### Test-case status

Use `[ ]` for not run, `[~]` for blocked or in progress, and `[x]` for passed. For failures, link the defect beside the case and leave it unchecked.

## 2. Test environments and data

### Environments

| Environment | Purpose | Requirements |
| --- | --- | --- |
| Flutter unit/widget | Fast local and CI feedback | Flutter SDK matching `pubspec.yaml`; no production network calls |
| Local/test Supabase | RPC, migration, RLS, storage, and end-to-end tests | Isolated project or local stack; test-only credentials |
| Android | Primary mobile release target | At least one current emulator and one representative physical device |
| iOS | Secondary mobile release target | Simulator plus physical-device smoke test when a macOS runner is available |
| Web/desktop | Optional smoke coverage | Required only if these platforms are declared supported releases |

Never execute destructive integration tests against production. Keep Supabase URLs, publishable keys, and seeded-user credentials in test-only environment configuration.

### Deterministic test identities

Seed a unique set of identities for each integration run:

| Identity | Role |
| --- | --- |
| Alice | Group owner and expense creator |
| Bob | Group member and payer |
| Carol | Invited user who later joins |
| Mallory | Authenticated non-member used for authorization-denial tests |

Use unique email aliases and record prefixes per run. Cleanup must remove test invitations, settlements, expenses, splits, memberships, groups, storage objects, profiles, and authentication users created by the run.

### Financial fixtures

Include:

- Empty groups, two-member groups, and groups with several members.
- USD, EUR, GBP, and CAD groups; currencies must never be combined into one balance.
- `10.00 / 3` equal splits, percentage splits with rounding, zero-weight shares, large values, and exact splits whose sum is invalid.
- Pending and completed settlements, expenses with and without receipts, and active, expired, accepted, declined, and cancelled invitations.

## 3. Automated test backlog

### 3.1 Static checks and test isolation

- [ ] **AUTO-001 (P0):** `flutter analyze --no-pub` reports no issues.
- [ ] **AUTO-002 (P0):** `flutter test --no-pub` passes without order dependence or network access.
- [ ] **AUTO-003 (P1):** Repeated test runs produce identical results and do not share mutable provider, clock, UUID, or repository state.
- [ ] **AUTO-004 (P1):** Test failures print the responsible user, group, expense, currency, and expected financial invariant without exposing credentials.

### 3.2 Financial domain tests

- [ ] **FIN-001 (P0):** Equal splitting assigns every cent exactly once for positive totals and any non-empty member count.
- [ ] **FIN-002 (P0):** Deterministic remainder allocation produces the same result regardless of map iteration order.
- [ ] **FIN-003 (P0):** Percentage splitting accepts a valid 100% allocation, reconciles rounding to the original total, and rejects invalid totals.
- [ ] **FIN-004 (P0):** Weighted splitting supports relative weights and zero-weight members while rejecting all-zero or negative weights.
- [ ] **FIN-005 (P0):** Exact splitting accepts only allocations whose cents equal the expense total.
- [ ] **FIN-006 (P0):** Invalid, zero, negative, non-finite, and excessive amounts are rejected before repository submission.
- [ ] **FIN-007 (P0):** Group balances conserve money: member balances sum to zero for each currency.
- [ ] **FIN-008 (P0):** Pending settlements do not alter completed balances; completed settlements reduce the payer and receiver positions exactly once.
- [ ] **FIN-009 (P0):** Settlement simplification preserves every member's net balance and does not create self-payments, zero payments, or cross-currency payments.
- [ ] **FIN-010 (P1):** Very large valid amounts remain cent-exact and do not overflow or lose precision in display and calculations.

Coverage target: at least 90% line coverage for expense split, balance, and settlement domain logic. More importantly, every financial invariant above must have direct assertions.

### 3.3 Models, controllers, and repositories

- [ ] **APP-001 (P1):** Every Supabase model parses complete, optional, null, and malformed response shapes predictably.
- [ ] **APP-002 (P0):** Controllers submit all required IDs, amounts, currencies, methods, statuses, and split values to repositories.
- [ ] **APP-003 (P1):** Controllers expose loading, success, and error states and prevent accidental duplicate submissions.
- [ ] **APP-004 (P1):** Successful mutations invalidate or refresh all affected dashboard, group, expense, invitation, receipt, and settlement providers.
- [ ] **APP-005 (P1):** Repository authentication preconditions reject operations when no current user exists.
- [ ] **APP-006 (P1):** Repository queries and RPC calls use the expected table/function names and parameter shapes.
- [ ] **APP-007 (P1):** Timeout, offline, malformed-response, and authorization errors become safe user-facing messages rather than uncaught exceptions.
- [ ] **APP-008 (P1):** Receipt cleanup failure does not corrupt the database result and is safe to retry.

Coverage target: at least 80% line coverage for application controllers and repositories. Use fakes at controller boundaries; reserve real Supabase calls for integration tests.

### 3.4 Widget and navigation tests

- [ ] **UI-001 (P0):** Signed-out users are redirected to sign-in; signed-in users cannot remain on sign-in or sign-up routes.
- [ ] **UI-002 (P1):** Session changes refresh routing, and an offline token-refresh error does not crash the app.
- [ ] **UI-003 (P1):** Sign-up validates fields and terms acceptance and displays confirmation and backend-error states.
- [ ] **UI-004 (P1):** Sign-in validates inputs, handles incorrect credentials, and provides password-reset feedback.
- [ ] **UI-005 (P1):** Dashboard renders loading, empty, error/retry, multi-currency totals, payable/receivable groups, and sorted recent activity.
- [ ] **UI-006 (P0):** Group creation validates the name, selects members, currency, category, and debt simplification, and shows a correct review state.
- [ ] **UI-007 (P1):** Group detail filters expenses, displays balances and suggested payments, and navigates to expense and settlement actions.
- [ ] **UI-008 (P0):** Owner sees settings, member-management, transfer, and delete controls; a regular member sees only permitted controls.
- [ ] **UI-009 (P1):** Destructive group actions require confirmation and show success or failure feedback.
- [ ] **UI-010 (P0):** Invitation inbox supports empty, loading, error, accept, and decline states; owners can create and cancel invitations.
- [ ] **UI-011 (P0):** Joining by code validates empty, invalid, expired, already-used, and successful codes.
- [ ] **UI-012 (P0):** Expense form validates description, amount, payer, participants, and each split method before submission.
- [ ] **UI-013 (P0):** Editing hydrates the stored expense, preserves unchanged values, and refreshes dependent views after save.
- [ ] **UI-014 (P0):** Expense deletion requires confirmation, respects permissions, and removes the item from group and dashboard views.
- [ ] **UI-015 (P1):** Receipt attach, replace, view, loading failure, and remove states behave correctly and require confirmation where applicable.
- [ ] **UI-016 (P0):** Settlement form prevents identical payer/receiver, invalid amounts, and missing members; query parameters prefill suggested payments.
- [ ] **UI-017 (P1):** Settlement history covers empty/error states and permits only valid status transitions.
- [ ] **UI-018 (P1):** All screens render loading, empty, error, retry, success, and disabled-action states without overflow.

## 4. Supabase integration and security tests

Run these tests against a freshly migrated local or isolated test database. Seed users through supported authentication flows so `auth.uid()` and RLS behavior match production.

### 4.1 Migrations and RPC integrity

- [ ] **DB-001 (P0):** All migrations apply successfully from an empty database in filename order.
- [ ] **DB-002 (P0):** Group creation writes the owner and selected members atomically; any invalid member causes a full rollback.
- [ ] **DB-003 (P0):** Expense creation/update writes expense and split rows atomically and rejects invalid totals, users, payer, or group membership.
- [ ] **DB-004 (P0):** Expense deletion removes or preserves dependent data exactly as defined without leaving orphan splits or receipt references.
- [ ] **DB-005 (P0):** Invitation creation, listing, acceptance, decline, and cancellation enforce status, expiry, target-user, and duplicate-membership rules.
- [ ] **DB-006 (P0):** Settlement creation and status updates validate membership, payer/receiver difference, amount, allowed status, and group consistency.
- [ ] **DB-007 (P0):** Group update, add/remove member, ownership transfer, leave, and delete functions preserve at least one valid owner and all relational constraints.
- [ ] **DB-008 (P1):** Profile updates affect only the authenticated profile and enforce unique/valid account fields.

### 4.2 RLS and authorization matrix

For every read and mutation, assert both an allowed identity and a denied identity.

- [ ] **SEC-001 (P0):** Anonymous users cannot call authenticated RPCs or read protected group data.
- [ ] **SEC-002 (P0):** Mallory cannot read or mutate another group's members, expenses, splits, settlements, or invitations.
- [ ] **SEC-003 (P0):** Bob can read member-visible data but cannot perform owner-only group or membership operations.
- [ ] **SEC-004 (P0):** Only authorized expense managers can create, edit, delete, or attach receipts to expenses.
- [ ] **SEC-005 (P0):** Invitation visibility is limited to the owner/inviter and intended invitee as defined by the migration policies.
- [ ] **SEC-006 (P0):** Only the intended user can accept or decline a targeted invitation; only an authorized owner can cancel it.
- [ ] **SEC-007 (P0):** Direct table writes cannot bypass validation implemented by RPCs and RLS policies.
- [ ] **SEC-008 (P0):** Function execute permissions are unavailable to `public` and available only to the intended authenticated role.

### 4.3 Storage policies

- [ ] **STO-001 (P0):** Users can upload, replace, and delete only their own avatar path; public avatar reads work as designed.
- [ ] **STO-002 (P0):** Group members can obtain and use signed receipt URLs while Mallory and anonymous users cannot.
- [ ] **STO-003 (P0):** Only an authorized expense manager can upload or delete a receipt object.
- [ ] **STO-004 (P1):** Unsupported file types, oversized images, missing objects, expired signed URLs, and interrupted uploads fail safely.
- [ ] **STO-005 (P1):** Replacing or deleting a receipt keeps its database reference and storage object consistent, including retry behavior.

## 5. End-to-end journeys

Automate the first five journeys where the test environment supports stable authentication and database reset. Retain the same cases as a manual release checklist.

- [ ] **E2E-001 (P0):** Alice signs up/signs in, creates a USD group with Bob, adds a `10.00` expense split equally, and both users see complementary balances.
- [ ] **E2E-002 (P0):** Alice invites Carol; Carol sees and accepts the invitation; the group membership updates for both users.
- [ ] **E2E-003 (P0):** Alice creates, edits, attaches a receipt to, replaces the receipt on, and deletes an expense; every affected view refreshes.
- [ ] **E2E-004 (P0):** Bob records a suggested payment to Alice; pending and completed states change balances only at the correct time.
- [ ] **E2E-005 (P0):** Alice transfers ownership to Bob; permissions update immediately, and the former owner can leave without corrupting group data.
- [ ] **E2E-006 (P0):** Mallory attempts direct navigation and backend calls for the group and receives no protected data.
- [ ] **E2E-007 (P1):** The app is interrupted or loses connectivity during a mutation, then recovers without duplicated expenses, invitations, or settlements.
- [ ] **E2E-008 (P1):** Signing out clears protected navigation and signing back in restores server-backed state without leaking the previous user's data.

## 6. Manual quality checklist

### Accessibility and responsive UI

- [ ] **A11Y-001 (P1):** All interactive controls have meaningful screen-reader names, roles, states, and logical traversal order.
- [ ] **A11Y-002 (P1):** Forms associate errors with their fields and do not communicate status using color alone.
- [ ] **A11Y-003 (P1):** Text remains readable and actions remain reachable at 200% text scaling on narrow phone layouts.
- [ ] **A11Y-004 (P1):** Touch targets are comfortably usable and focus is visible for keyboard navigation where supported.
- [ ] **A11Y-005 (P2):** Light and dark themes maintain readable contrast and do not introduce clipped text, invisible icons, or unreadable dialogs.
- [ ] **A11Y-006 (P2):** Portrait/landscape changes, safe areas, keyboard appearance, and common phone/tablet sizes do not hide critical actions.

### Reliability and performance

- [ ] **PERF-001 (P1):** A release build launches, authenticates, and opens the dashboard without crash or unhandled exception.
- [ ] **PERF-002 (P1):** Dashboard and group screens remain responsive with at least 100 expenses and 20 members.
- [ ] **PERF-003 (P1):** Repeated navigation, refresh, image selection, and sign-in/sign-out do not show unbounded memory growth or duplicate requests.
- [ ] **PERF-004 (P2):** Loading indicators appear for network actions and users receive feedback rather than an apparently frozen interface.
- [ ] **PERF-005 (P2):** Poor connectivity, airplane mode, timeout, and backend-error recovery are understandable and retryable.

### Platform smoke tests

- [ ] **PLAT-001 (P0):** Android release build installs, launches, signs in, completes one expense journey, records a settlement, and reopens successfully.
- [ ] **PLAT-002 (P1):** Android image picker, camera/gallery permissions, receipt viewing, back navigation, keyboard, and system dark mode work correctly.
- [ ] **PLAT-003 (P1):** iOS build completes the critical smoke journey when a macOS runner and test device are available.
- [ ] **PLAT-004 (P1):** iOS photo permissions, safe areas, keyboard, swipe-back behavior, and system dark mode work correctly.
- [ ] **PLAT-005 (P2):** Web and desktop builds receive launch, sign-in, navigation, and responsive-layout smoke tests only when declared supported.

## 7. CI and execution schedule

### Pull requests

Run:

```powershell
flutter analyze --no-pub
flutter test --no-pub
```

Block merging if either command fails. Tests added for a defect must fail before the fix and pass afterward.

### Database-changing pull requests

In addition to Flutter checks:

- Recreate the isolated Supabase database from migrations.
- Run RPC, RLS, authorization, and storage-policy tests.
- Verify rollback behavior and migration repeatability before merging.

### Nightly or scheduled

- Run integration journeys against a reset test backend.
- Produce Flutter coverage and enforce 90% domain and 80% controller/repository targets.
- Run Android emulator regression coverage and retain logs/screenshots for failures.

### Release candidate

- Run every P0 and P1 automated test.
- Complete the Android release smoke checklist and the iOS checklist when available.
- Complete accessibility, poor-network, and large-dataset checks.
- Record the app version, commit, backend migration version, platform, device/OS, tester, date, result, evidence, and linked defects.

## 8. Exit criteria and defect reporting

A release candidate is accepted only when:

- Static analysis and all required automated suites pass.
- All P0 and P1 cases pass with no unresolved critical or high-severity defects.
- Every unauthorized database and storage operation in the security matrix is rejected.
- Every financial test preserves the original amount to the cent and keeps currencies separate.
- The Android release build passes its critical journey; iOS receives a smoke pass when the required runner/device is available.
- Known P2 failures have a documented impact, owner, and disposition.

Each defect must include:

- Test-case ID, app version/commit, platform, device/OS, and backend environment.
- Preconditions and test data with credentials removed.
- Exact reproduction steps, expected result, actual result, and reproducibility rate.
- Screenshots, video, logs, or database evidence where useful.
- Severity, affected users/data, workaround, and regression-test requirement.

## 9. Completion record

| Run date | App commit/version | Backend migration | Platform/device | Tester | P0 result | P1 result | Evidence/notes |
| --- | --- | --- | --- | --- | --- | --- | --- |
|  |  |  |  |  |  |  |  |
