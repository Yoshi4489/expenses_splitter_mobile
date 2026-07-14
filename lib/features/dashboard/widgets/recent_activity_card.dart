import 'package:expenses_splitter/features/dashboard/data/dashboard_summary_model.dart';
import 'package:flutter/material.dart';

class RecentActivityCard extends StatelessWidget {
  const RecentActivityCard({
    super.key,
    required this.items,
    required this.onExpenseTap,
  });

  final List<DashboardActivityItem> items;
  final void Function(String groupId, String expenseId) onExpenseTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Recent activity', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'Recent expenses will appear here.',
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                ),
              )
            else
              ...items.map(
                (item) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  onTap: () => onExpenseTap(item.groupId, item.expense.id),
                  leading: CircleAvatar(
                    backgroundColor: theme.colorScheme.primary.withValues(
                      alpha: 0.14,
                    ),
                    child: Icon(_activityIcon(item.expense.category)),
                  ),
                  title: Text(item.expense.description),
                  subtitle: Text(
                    '${item.groupName} · ${item.expense.paidByName} paid',
                  ),
                  trailing: Text(
                    '${item.expense.currencyCode} '
                    '${item.expense.totalAmount.toStringAsFixed(2)}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

IconData _activityIcon(String category) => switch (category.toLowerCase()) {
  'food' || 'restaurant' => Icons.restaurant,
  'transport' => Icons.local_taxi_outlined,
  'groceries' => Icons.shopping_cart_outlined,
  'travel' => Icons.flight_takeoff,
  'accommodation' => Icons.bed_outlined,
  'entertainment' => Icons.movie_outlined,
  'utilities' => Icons.bolt_outlined,
  _ => Icons.receipt_long_outlined,
};
