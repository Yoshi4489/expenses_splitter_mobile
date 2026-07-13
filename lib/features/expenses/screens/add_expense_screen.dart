import 'package:expenses_splitter/core/widgets/default_app_bar.dart';
import 'package:expenses_splitter/features/expenses/application/expense_creation_controller.dart';
import 'package:expenses_splitter/features/expenses/data/expense_model.dart';
import 'package:expenses_splitter/features/groups/data/group_detail_model.dart';
import 'package:expenses_splitter/features/groups/data/group_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AddExpenseScreen extends ConsumerStatefulWidget {
  const AddExpenseScreen({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends ConsumerState<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();
  ExpenseCategory _category = ExpenseCategory.food;
  DateTime _expenseDate = DateTime.now();
  String? _payerId;
  Set<String>? _selectedMemberIds;

  @override
  void dispose() {
    _descriptionController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(expenseCreationControllerProvider, (previous, next) {
      if (next case AsyncError(:final error)) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_errorMessage(error))));
      }
    });

    final detail = ref.watch(groupDetailProvider(widget.groupId));
    final submission = ref.watch(expenseCreationControllerProvider);
    final detailValue = switch (detail) {
      AsyncData(:final value) => value,
      _ => null,
    };

    return Scaffold(
      appBar: const DefaultAppBar(title: 'Add Expense'),
      body: SafeArea(
        top: false,
        child: detail.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => _LoadError(
            onRetry: () => ref.invalidate(groupDetailProvider(widget.groupId)),
          ),
          data: _buildForm,
        ),
      ),
      bottomNavigationBar: detailValue == null
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: FilledButton.icon(
                  key: const Key('saveExpense'),
                  onPressed: submission.isLoading
                      ? null
                      : () => _save(detailValue),
                  icon: submission.isLoading
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check),
                  label: Text(
                    submission.isLoading ? 'Saving…' : 'Save Expense',
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildForm(GroupDetailModel detail) {
    _payerId ??= detail.currentUserId;
    final selectedMemberIds = _selectedMemberIds ??= detail.members
        .map((member) => member.profile.id)
        .toSet();
    final amount = _parseAmount();
    final shares = splitAmountEqually(amount ?? 0, selectedMemberIds);
    final sharesByUser = {
      for (final share in shares) share.userId: share.owedAmount,
    };
    final theme = Theme.of(context);

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: [
          Text('What did you pay for?', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 18),
          TextFormField(
            key: const Key('expenseDescription'),
            controller: _descriptionController,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            maxLength: 120,
            decoration: const InputDecoration(
              labelText: 'Description',
              hintText: 'Dinner, taxi, groceries…',
              prefixIcon: Icon(Icons.receipt_long_outlined),
            ),
            validator: (value) =>
                (value?.trim().isEmpty ?? true) ? 'Enter a description.' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('expenseAmount'),
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: 'Amount',
              prefixText: '${detail.group.currencyCode} ',
              prefixIcon: const Icon(Icons.payments_outlined),
            ),
            validator: (value) {
              final parsed = _parseAmount();
              if (parsed == null || parsed <= 0) return 'Enter a valid amount.';
              if (parsed > 999999999) return 'The amount is too large.';
              return null;
            },
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 22),
          Text('CATEGORY', style: theme.textTheme.labelLarge),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ExpenseCategory.values
                .map(
                  (category) => ChoiceChip(
                    key: Key('expenseCategory_${category.databaseValue}'),
                    avatar: Icon(_categoryIcon(category), size: 18),
                    label: Text(category.label),
                    selected: _category == category,
                    onSelected: (_) => setState(() => _category = category),
                  ),
                )
                .toList(growable: false),
          ),
          const SizedBox(height: 20),
          Card(
            child: ListTile(
              leading: const Icon(Icons.calendar_today_outlined),
              title: const Text('Date'),
              subtitle: Text(_formattedDate(_expenseDate)),
              trailing: const Icon(Icons.chevron_right),
              onTap: _pickDate,
            ),
          ),
          const SizedBox(height: 20),
          DropdownButtonFormField<String>(
            initialValue: _payerId,
            decoration: const InputDecoration(
              labelText: 'Paid by',
              prefixIcon: Icon(Icons.account_balance_wallet_outlined),
            ),
            items: detail.members
                .map(
                  (member) => DropdownMenuItem(
                    value: member.profile.id,
                    child: Text(
                      member.profile.id == detail.currentUserId
                          ? 'You'
                          : member.profile.fullName ?? member.profile.username,
                    ),
                  ),
                )
                .toList(growable: false),
            onChanged: (value) {
              if (value == null) return;
              setState(() {
                _payerId = value;
                selectedMemberIds.add(value);
              });
            },
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: Text(
                  'SPLIT EQUALLY BETWEEN',
                  style: theme.textTheme.labelLarge,
                ),
              ),
              Text('${selectedMemberIds.length} selected'),
            ],
          ),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: detail.members
                  .map((member) {
                    final profile = member.profile;
                    final selected = selectedMemberIds.contains(profile.id);
                    final name = profile.id == detail.currentUserId
                        ? 'You'
                        : profile.fullName ?? profile.username;
                    return CheckboxListTile(
                      key: Key('expenseMember_${profile.id}'),
                      value: selected,
                      title: Text(name),
                      subtitle: selected && amount != null
                          ? Text(
                              '${detail.group.currencyCode} '
                              '${(sharesByUser[profile.id] ?? 0).toStringAsFixed(2)}',
                            )
                          : null,
                      secondary: CircleAvatar(
                        foregroundImage: profile.avatarUrl == null
                            ? null
                            : NetworkImage(profile.avatarUrl!),
                        child: Text(_initials(name)),
                      ),
                      onChanged: (checked) {
                        setState(() {
                          if (checked ?? false) {
                            selectedMemberIds.add(profile.id);
                          } else {
                            selectedMemberIds.remove(profile.id);
                          }
                        });
                      },
                    );
                  })
                  .toList(growable: false),
            ),
          ),
          if (selectedMemberIds.isEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Select at least one member.',
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _save(GroupDetailModel detail) async {
    if (!_formKey.currentState!.validate()) return;
    final selectedMemberIds = _selectedMemberIds ?? const <String>{};
    if (selectedMemberIds.isEmpty) {
      setState(() {});
      return;
    }
    final payerId = _payerId;
    if (payerId == null || !selectedMemberIds.contains(payerId)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('The payer must be included in the split.'),
        ),
      );
      return;
    }

    final totalAmount = _parseAmount()!;
    final expense = await ref
        .read(expenseCreationControllerProvider.notifier)
        .createExpense(
          ExpenseDraft(
            groupId: widget.groupId,
            description: _descriptionController.text.trim(),
            totalAmount: totalAmount,
            currencyCode: detail.group.currencyCode,
            category: _category,
            expenseDate: _expenseDate,
            payerId: payerId,
            shares: splitAmountEqually(totalAmount, selectedMemberIds),
          ),
        );
    if (!mounted || expense == null) return;

    ref.invalidate(groupDetailProvider(widget.groupId));
    ref.invalidate(groupSummariesProvider);
    final messenger = ScaffoldMessenger.of(context);
    context.pop();
    messenger.showSnackBar(
      SnackBar(content: Text('${expense.description} was added.')),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expenseDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) setState(() => _expenseDate = picked);
  }

  double? _parseAmount() {
    return double.tryParse(_amountController.text.trim().replaceAll(',', '.'));
  }

  String _errorMessage(Object error) {
    if (error is PostgrestException) return error.message;
    return 'The expense could not be saved. Try again.';
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('The group could not be loaded.'),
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
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[date.month - 1]} ${date.day}, ${date.year}';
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
