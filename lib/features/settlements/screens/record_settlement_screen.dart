import 'package:expenses_splitter/core/widgets/default_app_bar.dart';
import 'package:expenses_splitter/features/groups/data/group_detail_model.dart';
import 'package:expenses_splitter/features/groups/data/group_repository.dart';
import 'package:expenses_splitter/features/settlements/application/settlement_controller.dart';
import 'package:expenses_splitter/features/settlements/data/settlement_model.dart';
import 'package:expenses_splitter/features/settlements/data/settlement_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RecordSettlementScreen extends ConsumerStatefulWidget {
  const RecordSettlementScreen({
    super.key,
    required this.groupId,
    this.initialPayerId,
    this.initialReceiverId,
    this.initialAmount,
  });

  final String groupId;
  final String? initialPayerId;
  final String? initialReceiverId;
  final double? initialAmount;

  @override
  ConsumerState<RecordSettlementScreen> createState() =>
      _RecordSettlementScreenState();
}

class _RecordSettlementScreenState
    extends ConsumerState<RecordSettlementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  String? _payerId;
  String? _receiverId;
  PaymentMethod _paymentMethod = PaymentMethod.bankTransfer;
  bool _completed = true;

  @override
  void initState() {
    super.initState();
    if (widget.initialAmount != null) {
      _amountController.text = widget.initialAmount!.toStringAsFixed(2);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(settlementControllerProvider, (previous, next) {
      if (next case AsyncError(:final error)) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_errorMessage(error))));
      }
    });
    final detail = ref.watch(groupDetailProvider(widget.groupId));
    final submission = ref.watch(settlementControllerProvider);
    final value = switch (detail) {
      AsyncData(:final value) => value,
      _ => null,
    };

    return Scaffold(
      appBar: const DefaultAppBar(title: 'Record Payment'),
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
      bottomNavigationBar: value == null
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: FilledButton.icon(
                  key: const Key('saveSettlement'),
                  onPressed: submission.isLoading ? null : () => _save(value),
                  icon: submission.isLoading
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check),
                  label: Text(
                    submission.isLoading ? 'Saving…' : 'Record Payment',
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildForm(GroupDetailModel detail) {
    _payerId ??= widget.initialPayerId ?? detail.currentUserId;
    _receiverId ??=
        widget.initialReceiverId ??
        detail.members
            .map((member) => member.profile.id)
            .where((id) => id != _payerId)
            .firstOrNull;

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: [
          Text(
            'Who paid whom?',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 18),
          DropdownButtonFormField<String>(
            initialValue: _payerId,
            decoration: const InputDecoration(
              labelText: 'Payer',
              prefixIcon: Icon(Icons.person_outline),
            ),
            items: _memberItems(detail),
            validator: (value) => value == null ? 'Select a payer.' : null,
            onChanged: (value) => setState(() => _payerId = value),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _receiverId,
            decoration: const InputDecoration(
              labelText: 'Receiver',
              prefixIcon: Icon(Icons.person_add_alt_outlined),
            ),
            items: _memberItems(detail),
            validator: (value) {
              if (value == null) return 'Select a receiver.';
              if (value == _payerId) return 'Choose a different receiver.';
              return null;
            },
            onChanged: (value) => setState(() => _receiverId = value),
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('settlementAmount'),
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Amount',
              prefixText: '${detail.group.currencyCode} ',
              prefixIcon: const Icon(Icons.payments_outlined),
            ),
            validator: (value) {
              final amount = _parseAmount();
              return amount == null || amount <= 0
                  ? 'Enter a valid amount.'
                  : null;
            },
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<PaymentMethod>(
            initialValue: _paymentMethod,
            decoration: const InputDecoration(
              labelText: 'Payment method',
              prefixIcon: Icon(Icons.account_balance_wallet_outlined),
            ),
            items: PaymentMethod.values
                .map(
                  (method) => DropdownMenuItem(
                    value: method,
                    child: Text(method.label),
                  ),
                )
                .toList(growable: false),
            onChanged: (value) {
              if (value != null) setState(() => _paymentMethod = value);
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _noteController,
            textCapitalization: TextCapitalization.sentences,
            maxLength: 240,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Note (optional)',
              hintText: 'Dinner repayment, bank reference…',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: SwitchListTile(
              value: _completed,
              title: const Text('Payment completed'),
              subtitle: Text(
                _completed
                    ? 'Balances update immediately.'
                    : 'Save as pending without changing balances.',
              ),
              onChanged: (value) => setState(() => _completed = value),
            ),
          ),
        ],
      ),
    );
  }

  List<DropdownMenuItem<String>> _memberItems(GroupDetailModel detail) {
    return detail.members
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
        .toList(growable: false);
  }

  Future<void> _save(GroupDetailModel detail) async {
    if (!_formKey.currentState!.validate()) return;
    final settlement = await ref
        .read(settlementControllerProvider.notifier)
        .createSettlement(
          SettlementDraft(
            groupId: widget.groupId,
            payerId: _payerId!,
            receiverId: _receiverId!,
            amount: _parseAmount()!,
            paymentMethod: _paymentMethod,
            status: _completed
                ? SettlementStatus.completed
                : SettlementStatus.pending,
            note: _noteController.text.trim().isEmpty
                ? null
                : _noteController.text.trim(),
          ),
        );
    if (!mounted || settlement == null) return;
    ref.invalidate(groupSettlementsProvider(widget.groupId));
    ref.invalidate(groupDetailProvider(widget.groupId));
    ref.invalidate(groupSummariesProvider);
    final messenger = ScaffoldMessenger.of(context);
    context.pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          settlement.status == SettlementStatus.completed
              ? 'Payment recorded and balances updated.'
              : 'Pending payment recorded.',
        ),
      ),
    );
  }

  double? _parseAmount() =>
      double.tryParse(_amountController.text.trim().replaceAll(',', '.'));
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: OutlinedButton.icon(
        onPressed: onRetry,
        icon: const Icon(Icons.refresh),
        label: const Text('Try loading the group again'),
      ),
    );
  }
}

String _errorMessage(Object error) {
  if (error is PostgrestException) return error.message;
  return 'The payment could not be recorded. Try again.';
}
