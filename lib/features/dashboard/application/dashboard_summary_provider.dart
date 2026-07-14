import 'package:expenses_splitter/features/dashboard/data/dashboard_summary_model.dart';
import 'package:expenses_splitter/features/groups/data/group_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final dashboardSummaryProvider =
    FutureProvider.autoDispose<DashboardSummaryModel>((ref) async {
      final groups = await ref.watch(groupSummariesProvider.future);
      final totals = <String, ({double owedToUser, double owedByUser})>{};
      for (final summary in groups) {
        final code = summary.group.currencyCode;
        final current = totals[code] ?? (owedToUser: 0, owedByUser: 0);
        totals[code] = (
          owedToUser:
              current.owedToUser +
              (summary.currentUserBalance > 0 ? summary.currentUserBalance : 0),
          owedByUser:
              current.owedByUser +
              (summary.currentUserBalance < 0
                  ? summary.currentUserBalance.abs()
                  : 0),
        );
      }

      final repository = ref.watch(groupRepositoryProvider);
      final details = await Future.wait(
        groups.map((summary) => repository.getGroupDetail(summary.group.id)),
      );
      final activity = <DashboardActivityItem>[];
      for (final detail in details) {
        for (final expense in detail.expenses) {
          activity.add(
            DashboardActivityItem(
              groupId: detail.group.id,
              groupName: detail.group.name,
              expense: expense,
            ),
          );
        }
      }
      activity.sort(
        (a, b) => b.expense.expenseDate.compareTo(a.expense.expenseDate),
      );

      final currencyBalances =
          totals.entries
              .map(
                (entry) => CurrencyBalanceSummary(
                  currencyCode: entry.key,
                  owedToUser: entry.value.owedToUser,
                  owedByUser: entry.value.owedByUser,
                ),
              )
              .toList(growable: false)
            ..sort((a, b) => a.currencyCode.compareTo(b.currencyCode));

      return DashboardSummaryModel(
        groups: groups,
        currencyBalances: currencyBalances,
        recentActivity: activity.take(5).toList(growable: false),
      );
    });
