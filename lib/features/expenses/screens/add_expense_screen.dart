import 'package:expenses_splitter/core/widgets/default_app_bar.dart';
import 'package:expenses_splitter/features/expenses/application/expense_creation_controller.dart';
import 'package:expenses_splitter/features/expenses/data/expense_model.dart';
import 'package:expenses_splitter/features/expenses/data/expense_repository.dart';
import 'package:expenses_splitter/features/groups/data/group_detail_model.dart';
import 'package:expenses_splitter/features/groups/data/group_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AddExpenseScreen extends ConsumerStatefulWidget {
  const AddExpenseScreen({super.key, required this.groupId, this.expenseId});

  final String groupId;
  final String? expenseId;

  @override
  ConsumerState<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends ConsumerState<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();
  ExpenseCategory _category = ExpenseCategory.food;
  ExpenseSplitMethod _splitMethod = ExpenseSplitMethod.equal;
  DateTime _expenseDate = DateTime.now();
  String? _payerId;
  Set<String>? _selectedMemberIds;
  final Map<String, TextEditingController> _splitControllers = {};
  String? _initializedExpenseId;

  @override
  void dispose() {
    _descriptionController.dispose();
    _amountController.dispose();
    for (final controller in _splitControllers.values) {
      controller.dispose();
    }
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
    final existingDetail = widget.expenseId == null
        ? const AsyncData<ExpenseDetailModel?>(null)
        : ref
              .watch(expenseDetailProvider(widget.expenseId!))
              .whenData<ExpenseDetailModel?>((value) => value);
    final submission = ref.watch(expenseCreationControllerProvider);
    final detailValue = switch (detail) {
      AsyncData(:final value) => value,
      _ => null,
    };
    final existingValue = switch (existingDetail) {
      AsyncData(:final value) => value,
      _ => null,
    };
    final editorReady =
        detailValue != null &&
        (widget.expenseId == null || existingValue != null);

    return Scaffold(
      appBar: DefaultAppBar(
        title: widget.expenseId == null ? 'Add Expense' : 'Edit Expense',
      ),
      body: SafeArea(
        top: false,
        child: detail.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => _LoadError(
            onRetry: () => ref.invalidate(groupDetailProvider(widget.groupId)),
          ),
          data: (groupDetail) {
            return existingDetail.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => _LoadError(
                message: 'The expense could not be loaded.',
                onRetry: () =>
                    ref.invalidate(expenseDetailProvider(widget.expenseId!)),
              ),
              data: (expenseDetail) =>
                  _buildForm(groupDetail, existing: expenseDetail),
            );
          },
        ),
      ),
      bottomNavigationBar: !editorReady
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
                    submission.isLoading
                        ? 'Saving…'
                        : widget.expenseId == null
                        ? 'Save Expense'
                        : 'Save Changes',
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildForm(GroupDetailModel detail, {ExpenseDetailModel? existing}) {
    if (existing != null && _initializedExpenseId != existing.expense.id) {
      _hydrateExistingExpense(detail, existing);
    }
    _payerId ??= detail.currentUserId;
    final selectedMemberIds = _selectedMemberIds ??= detail.members
        .map((member) => member.profile.id)
        .toSet();
    final amount = _parseAmount();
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
          Text('SPLIT METHOD', style: theme.textTheme.labelLarge),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<ExpenseSplitMethod>(
              segments: ExpenseSplitMethod.values
                  .map(
                    (method) => ButtonSegment(
                      value: method,
                      label: Text(
                        method.label,
                        key: Key('splitMethod_${method.name}'),
                      ),
                    ),
                  )
                  .toList(growable: false),
              selected: {_splitMethod},
              onSelectionChanged: (selection) {
                _changeSplitMethod(selection.single, detail);
              },
            ),
          ),
          const SizedBox(height: 18),
          _buildSplitEditor(
            detail: detail,
            amount: amount,
            selectedMemberIds: selectedMemberIds,
          ),
        ],
      ),
    );
  }

  Widget _buildSplitEditor({
    required GroupDetailModel detail,
    required double? amount,
    required Set<String> selectedMemberIds,
  }) {
    final theme = Theme.of(context);
    final previewShares = _previewShares(detail, amount);
    final previewByUser = {
      for (final share in previewShares) share.userId: share.owedAmount,
    };

    if (_splitMethod == ExpenseSplitMethod.equal) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(child: Text('Split equally between')),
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
                    final name = _memberName(detail, profile.id);
                    return CheckboxListTile(
                      key: Key('expenseMember_${profile.id}'),
                      value: selected,
                      title: Text(name),
                      subtitle: selected && amount != null
                          ? Text(
                              '${detail.group.currencyCode} '
                              '${(previewByUser[profile.id] ?? 0).toStringAsFixed(2)}',
                            )
                          : null,
                      secondary: _memberAvatar(name, profile.avatarUrl),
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
      );
    }

    _ensureSplitInputs(detail);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(_splitInstructions),
        const SizedBox(height: 10),
        Card(
          child: Column(
            children: detail.members
                .map((member) {
                  final profile = member.profile;
                  final name = _memberName(detail, profile.id);
                  final owedAmount = previewByUser[profile.id];
                  return ListTile(
                    leading: _memberAvatar(name, profile.avatarUrl),
                    title: Text(name),
                    subtitle:
                        owedAmount == null ||
                            _splitMethod == ExpenseSplitMethod.exact
                        ? null
                        : Text(
                            'Owes ${detail.group.currencyCode} '
                            '${owedAmount.toStringAsFixed(2)}',
                          ),
                    trailing: SizedBox(
                      width: 116,
                      child: TextFormField(
                        key: Key('split_${_splitMethod.name}_${profile.id}'),
                        controller: _splitControllers[profile.id],
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textAlign: TextAlign.end,
                        decoration: InputDecoration(
                          isDense: true,
                          prefixText: _splitMethod == ExpenseSplitMethod.exact
                              ? '${detail.group.currencyCode} '
                              : null,
                          suffixText:
                              _splitMethod == ExpenseSplitMethod.percentage
                              ? '%'
                              : null,
                        ),
                        validator: (value) {
                          final parsed = _parseNumber(value);
                          return parsed == null || parsed < 0
                              ? 'Invalid'
                              : null;
                        },
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  );
                })
                .toList(growable: false),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _splitStatus(detail, amount),
          textAlign: TextAlign.end,
          style: theme.textTheme.bodySmall?.copyWith(
            color: _isSplitValid(detail, amount)
                ? theme.colorScheme.primary
                : theme.colorScheme.error,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  void _hydrateExistingExpense(
    GroupDetailModel groupDetail,
    ExpenseDetailModel existing,
  ) {
    final expense = existing.expense;
    _descriptionController.text = expense.description;
    _amountController.text = expense.totalAmount.toStringAsFixed(2);
    _category = expense.category;
    _expenseDate = expense.expenseDate;
    _payerId = existing.payerId;
    _selectedMemberIds = existing.splits
        .map((split) => split.profile.id)
        .toSet();
    _splitMethod = ExpenseSplitMethod.exact;
    _resetSplitInputs(groupDetail);
    for (final split in existing.splits) {
      _splitControllers[split.profile.id]?.text = split.owedAmount
          .toStringAsFixed(2);
    }
    _initializedExpenseId = expense.id;
  }

  void _changeSplitMethod(ExpenseSplitMethod method, GroupDetailModel detail) {
    if (method == _splitMethod) return;
    setState(() {
      _splitMethod = method;
      _resetSplitInputs(detail);
    });
  }

  void _ensureSplitInputs(GroupDetailModel detail) {
    if (_splitControllers.length != detail.members.length) {
      _resetSplitInputs(detail);
    }
  }

  void _resetSplitInputs(GroupDetailModel detail) {
    for (final controller in _splitControllers.values) {
      controller.dispose();
    }
    _splitControllers.clear();
    final ids = detail.members
        .map((member) => member.profile.id)
        .toList(growable: false);
    final defaults = switch (_splitMethod) {
      ExpenseSplitMethod.equal => const <ExpenseShare>[],
      ExpenseSplitMethod.exact => splitAmountEqually(_parseAmount() ?? 0, ids),
      ExpenseSplitMethod.percentage => splitAmountEqually(100, ids),
      ExpenseSplitMethod.shares =>
        ids
            .map((id) => ExpenseShare(userId: id, owedAmount: 1))
            .toList(growable: false),
    };
    final values = {
      for (final share in defaults) share.userId: share.owedAmount,
    };
    for (final id in ids) {
      final value = values[id] ?? 0;
      _splitControllers[id] = TextEditingController(
        text: _splitMethod == ExpenseSplitMethod.shares
            ? value.toStringAsFixed(0)
            : value.toStringAsFixed(2),
      );
    }
  }

  List<ExpenseShare> _previewShares(GroupDetailModel detail, double? amount) {
    if (amount == null || amount <= 0) return const [];
    try {
      return _createShares(detail, amount);
    } on ArgumentError {
      return const [];
    }
  }

  List<ExpenseShare> _createShares(GroupDetailModel detail, double amount) {
    if (_splitMethod == ExpenseSplitMethod.equal) {
      return splitAmountEqually(amount, _selectedMemberIds ?? const <String>{});
    }
    final values = {
      for (final member in detail.members)
        member.profile.id:
            _parseNumber(_splitControllers[member.profile.id]?.text) ?? -1,
    };
    return switch (_splitMethod) {
      ExpenseSplitMethod.equal => throw StateError('Handled above'),
      ExpenseSplitMethod.exact => splitAmountExactly(amount, values),
      ExpenseSplitMethod.percentage => splitAmountByPercentages(amount, values),
      ExpenseSplitMethod.shares => splitAmountByShares(amount, values),
    };
  }

  bool _isSplitValid(GroupDetailModel detail, double? amount) {
    if (amount == null || amount <= 0) return false;
    try {
      return _createShares(detail, amount).isNotEmpty;
    } on ArgumentError {
      return false;
    }
  }

  String _splitStatus(GroupDetailModel detail, double? amount) {
    final values = _splitControllers.values
        .map((controller) => _parseNumber(controller.text) ?? 0)
        .fold<double>(0, (total, value) => total + value);
    return switch (_splitMethod) {
      ExpenseSplitMethod.equal => '',
      ExpenseSplitMethod.exact =>
        amount == null
            ? 'Enter the expense amount first'
            : '${detail.group.currencyCode} ${values.toStringAsFixed(2)} of '
                  '${detail.group.currencyCode} ${amount.toStringAsFixed(2)}',
      ExpenseSplitMethod.percentage => '${values.toStringAsFixed(2)}% of 100%',
      ExpenseSplitMethod.shares => '${values.toStringAsFixed(2)} total shares',
    };
  }

  String get _splitInstructions => switch (_splitMethod) {
    ExpenseSplitMethod.equal => '',
    ExpenseSplitMethod.exact => 'Enter the exact amount each member owes.',
    ExpenseSplitMethod.percentage =>
      'Enter percentages that add up to exactly 100%.',
    ExpenseSplitMethod.shares =>
      'Give members relative shares, such as 2 shares and 1 share.',
  };

  String _memberName(GroupDetailModel detail, String userId) {
    final profile = detail.members
        .firstWhere((member) => member.profile.id == userId)
        .profile;
    return userId == detail.currentUserId
        ? 'You'
        : profile.fullName ?? profile.username;
  }

  Widget _memberAvatar(String name, String? avatarUrl) {
    return CircleAvatar(
      foregroundImage: avatarUrl == null ? null : NetworkImage(avatarUrl),
      child: Text(_initials(name)),
    );
  }

  Future<void> _save(GroupDetailModel detail) async {
    if (!_formKey.currentState!.validate()) return;
    final selectedMemberIds = _selectedMemberIds ?? const <String>{};
    if (_splitMethod == ExpenseSplitMethod.equal && selectedMemberIds.isEmpty) {
      setState(() {});
      return;
    }
    final totalAmount = _parseAmount()!;
    late final List<ExpenseShare> shares;
    try {
      shares = _createShares(detail, totalAmount);
    } on ArgumentError catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message?.toString() ?? 'Check the split.'),
        ),
      );
      return;
    }
    final payerId = _payerId;
    if (payerId == null || !shares.any((share) => share.userId == payerId)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('The payer must be included in the split.'),
        ),
      );
      return;
    }

    final draft = ExpenseDraft(
      groupId: widget.groupId,
      description: _descriptionController.text.trim(),
      totalAmount: totalAmount,
      currencyCode: detail.group.currencyCode,
      category: _category,
      expenseDate: _expenseDate,
      payerId: payerId,
      shares: shares,
    );
    final controller = ref.read(expenseCreationControllerProvider.notifier);
    final expense = widget.expenseId == null
        ? await controller.createExpense(draft)
        : await controller.updateExpense(widget.expenseId!, draft);
    if (!mounted || expense == null) return;

    if (widget.expenseId != null) {
      ref.invalidate(expenseDetailProvider(widget.expenseId!));
    }
    ref.invalidate(groupDetailProvider(widget.groupId));
    ref.invalidate(groupSummariesProvider);
    final messenger = ScaffoldMessenger.of(context);
    context.pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          widget.expenseId == null
              ? '${expense.description} was added.'
              : '${expense.description} was updated.',
        ),
      ),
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
    return _parseNumber(_amountController.text);
  }

  double? _parseNumber(String? value) =>
      double.tryParse((value ?? '').trim().replaceAll(',', '.'));

  String _errorMessage(Object error) {
    if (error is PostgrestException) return error.message;
    return 'The expense could not be saved. Try again.';
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({
    required this.onRetry,
    this.message = 'The group could not be loaded.',
  });

  final VoidCallback onRetry;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message),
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
