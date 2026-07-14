import 'package:expenses_splitter/features/groups/data/group_detail_model.dart';
import 'package:expenses_splitter/features/groups/data/group_model.dart';
import 'package:flutter/material.dart';

class ToPaySummaryCard extends StatelessWidget {
  const ToPaySummaryCard({
    super.key,
    required this.groups,
    required this.onGroupTap,
  });

  final List<GroupSummaryModel> groups;
  final ValueChanged<String> onGroupTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.error;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Groups that you owe', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (groups.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'You do not owe any groups right now.',
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                ),
              )
            else
              ...groups
                  .take(3)
                  .map(
                    (summary) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      onTap: () => onGroupTap(summary.group.id),
                      leading: CircleAvatar(
                        backgroundColor: color.withValues(alpha: 0.14),
                        foregroundColor: color,
                        child: Icon(_groupIcon(summary.group.category)),
                      ),
                      title: Text(summary.group.name),
                      subtitle: Text(
                        '${summary.memberCount} '
                        '${summary.memberCount == 1 ? 'member' : 'members'}',
                      ),
                      trailing: Text(
                        '${summary.group.currencyCode} '
                        '${summary.currentUserBalance.abs().toStringAsFixed(2)}',
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

IconData _groupIcon(GroupCategory category) => switch (category) {
  GroupCategory.trip => Icons.flight_takeoff,
  GroupCategory.home => Icons.home_outlined,
  GroupCategory.couple => Icons.favorite_outline,
  GroupCategory.other => Icons.groups_outlined,
};
