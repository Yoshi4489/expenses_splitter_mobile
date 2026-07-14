import 'package:expenses_splitter/core/widgets/default_app_bar.dart';
import 'package:expenses_splitter/features/expenses/application/expense_creation_controller.dart';
import 'package:expenses_splitter/features/expenses/application/receipt_controller.dart';
import 'package:expenses_splitter/features/expenses/data/expense_model.dart';
import 'package:expenses_splitter/features/expenses/data/expense_repository.dart';
import 'package:expenses_splitter/features/expenses/data/receipt_repository.dart';
import 'package:expenses_splitter/features/groups/data/group_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ExpenseDetailScreen extends ConsumerWidget {
  const ExpenseDetailScreen({
    super.key,
    required this.groupId,
    required this.expenseId,
  });

  final String groupId;
  final String expenseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(expenseCreationControllerProvider, (previous, next) {
      if (next case AsyncError(:final error)) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_errorMessage(error))));
      }
    });
    ref.listen(receiptControllerProvider, (previous, next) {
      if (next case AsyncError(:final error)) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_errorMessage(error))));
      }
    });
    final detail = ref.watch(expenseDetailProvider(expenseId));
    final value = switch (detail) {
      AsyncData(:final value) => value,
      _ => null,
    };

    return Scaffold(
      appBar: DefaultAppBar(
        title: value?.expense.description ?? 'Expense details',
        actions: value?.canManage ?? false
            ? [
                IconButton(
                  tooltip: 'Edit expense',
                  onPressed: () => context.pushNamed(
                    'edit-expense',
                    pathParameters: {
                      'groupId': groupId,
                      'expenseId': expenseId,
                    },
                  ),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Delete expense',
                  onPressed: () => _confirmDelete(context, ref, value!),
                  icon: const Icon(Icons.delete_outline),
                ),
              ]
            : null,
      ),
      body: SafeArea(
        top: false,
        child: detail.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => _DetailError(
            onRetry: () => ref.invalidate(expenseDetailProvider(expenseId)),
          ),
          data: (value) => _ExpenseDetailContent(
            detail: value,
            groupId: groupId,
            expenseId: expenseId,
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    ExpenseDetailModel detail,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete expense?'),
        content: Text(
          'Delete “${detail.expense.description}”? This will recalculate every member’s balance.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final deleted = await ref
        .read(expenseCreationControllerProvider.notifier)
        .deleteExpense(expenseId);
    if (!deleted || !context.mounted) return;
    ref.invalidate(groupDetailProvider(groupId));
    ref.invalidate(groupSummariesProvider);
    final messenger = ScaffoldMessenger.of(context);
    context.pop();
    messenger.showSnackBar(const SnackBar(content: Text('Expense deleted.')));
  }
}

class _ExpenseDetailContent extends ConsumerWidget {
  const _ExpenseDetailContent({
    required this.detail,
    required this.groupId,
    required this.expenseId,
  });

  final ExpenseDetailModel detail;
  final String groupId;
  final String expenseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expense = detail.expense;
    final theme = Theme.of(context);
    final payerName =
        detail.payer?.profile.fullName ??
        detail.payer?.profile.username ??
        'A member';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: theme.colorScheme.primary.withValues(
                    alpha: 0.14,
                  ),
                  child: Icon(_categoryIcon(expense.category), size: 30),
                ),
                const SizedBox(height: 12),
                Text(
                  '${expense.currencyCode} ${expense.totalAmount.toStringAsFixed(2)}',
                  style: theme.textTheme.headlineLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(expense.category.label),
                const Divider(height: 30),
                _DetailRow(label: 'Paid by', value: payerName),
                const SizedBox(height: 10),
                _DetailRow(
                  label: 'Date',
                  value: _formattedDate(expense.expenseDate),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text('Split breakdown', style: theme.textTheme.titleLarge),
        const SizedBox(height: 10),
        Card(
          child: Column(
            children: detail.splits
                .map((split) {
                  final name = split.profile.fullName ?? split.profile.username;
                  final isPayer = split.profile.id == detail.payerId;
                  return ListTile(
                    leading: CircleAvatar(
                      foregroundImage: split.profile.avatarUrl == null
                          ? null
                          : NetworkImage(split.profile.avatarUrl!),
                      child: Text(_initials(name)),
                    ),
                    title: Text(name),
                    subtitle: isPayer
                        ? Text(
                            'Paid ${expense.currencyCode} '
                            '${split.paidAmount.toStringAsFixed(2)}',
                          )
                        : null,
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text('Owes'),
                        Text(
                          '${expense.currencyCode} '
                          '${split.owedAmount.toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  );
                })
                .toList(growable: false),
          ),
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(child: Text('Receipt', style: theme.textTheme.titleLarge)),
            if (detail.canManage)
              TextButton.icon(
                onPressed: ref.watch(receiptControllerProvider).isLoading
                    ? null
                    : () => _pickReceipt(context, ref),
                icon: Icon(
                  expense.receiptPath == null
                      ? Icons.add_photo_alternate_outlined
                      : Icons.sync_outlined,
                ),
                label: Text(expense.receiptPath == null ? 'Attach' : 'Replace'),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (expense.receiptPath == null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Row(
                children: [
                  const Icon(Icons.receipt_long_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      detail.canManage
                          ? 'Add a photo so everyone can check this expense.'
                          : 'No receipt was attached.',
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          _ReceiptCard(
            path: expense.receiptPath!,
            canManage: detail.canManage,
            isLoading: ref.watch(receiptControllerProvider).isLoading,
            onRemove: () => _removeReceipt(context, ref),
          ),
        if (!detail.canManage) ...[
          const SizedBox(height: 16),
          Text(
            'Only the expense creator or a group owner can edit this expense.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ],
    );
  }

  Future<void> _pickReceipt(BuildContext context, WidgetRef ref) async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 2200,
      imageQuality: 88,
    );
    if (file == null) return;
    final uploaded = await ref
        .read(receiptControllerProvider.notifier)
        .upload(
          groupId: groupId,
          expenseId: expenseId,
          bytes: await file.readAsBytes(),
          extension: file.name.split('.').last,
          previousPath: detail.expense.receiptPath,
        );
    if (!uploaded || !context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Receipt attached.')));
  }

  Future<void> _removeReceipt(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove receipt?'),
        content: const Text('The receipt photo will be deleted for everyone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final removed = await ref
        .read(receiptControllerProvider.notifier)
        .remove(expenseId: expenseId, path: detail.expense.receiptPath!);
    if (!removed || !context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Receipt removed.')));
  }
}

class _ReceiptCard extends ConsumerWidget {
  const _ReceiptCard({
    required this.path,
    required this.canManage,
    required this.isLoading,
    required this.onRemove,
  });

  final String path;
  final bool canManage;
  final bool isLoading;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(receiptViewUrlProvider(path));
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 4 / 3,
            child: url.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => const Center(
                child: Text('The receipt image could not be loaded.'),
              ),
              data: (value) => Image.network(
                value,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Center(
                  child: Text('The receipt image could not be displayed.'),
                ),
              ),
            ),
          ),
          if (canManage)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: isLoading ? null : onRemove,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Remove'),
              ),
            ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label),
        const Spacer(),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _DetailError extends StatelessWidget {
  const _DetailError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('This expense could not be loaded.'),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}

String _formattedDate(DateTime date) {
  return '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

String _initials(String name) => name
    .split(RegExp(r'\s+'))
    .where((part) => part.isNotEmpty)
    .take(2)
    .map((part) => part[0].toUpperCase())
    .join();

IconData _categoryIcon(ExpenseCategory category) => switch (category) {
  ExpenseCategory.food => Icons.restaurant,
  ExpenseCategory.transport => Icons.local_taxi_outlined,
  ExpenseCategory.groceries => Icons.shopping_cart_outlined,
  ExpenseCategory.accommodation => Icons.bed_outlined,
  ExpenseCategory.entertainment => Icons.movie_outlined,
  ExpenseCategory.utilities => Icons.bolt_outlined,
  ExpenseCategory.other => Icons.more_horiz,
};

String _errorMessage(Object error) {
  if (error is PostgrestException) return error.message;
  return 'The expense could not be changed. Try again.';
}
