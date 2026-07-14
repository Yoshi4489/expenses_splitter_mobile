import 'package:expenses_splitter/core/widgets/default_app_bar.dart';
import 'package:expenses_splitter/features/groups/data/group_repository.dart';
import 'package:expenses_splitter/features/settlements/application/settlement_controller.dart';
import 'package:expenses_splitter/features/settlements/data/settlement_model.dart';
import 'package:expenses_splitter/features/settlements/data/settlement_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class SettlementHistoryScreen extends ConsumerWidget {
  const SettlementHistoryScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(settlementControllerProvider, (previous, next) {
      if (next case AsyncError()) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('The payment could not be updated.')),
        );
      }
    });
    final settlements = ref.watch(groupSettlementsProvider(groupId));
    final group = ref.watch(groupDetailProvider(groupId));
    final submission = ref.watch(settlementControllerProvider);
    final currency = switch (group) {
      AsyncData(:final value) => value.group.currencyCode,
      _ => '',
    };

    return Scaffold(
      appBar: const DefaultAppBar(title: 'Payment History'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.pushNamed(
          'record-settlement',
          pathParameters: {'groupId': groupId},
        ),
        icon: const Icon(Icons.add),
        label: const Text('Record payment'),
      ),
      body: SafeArea(
        top: false,
        child: settlements.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: OutlinedButton.icon(
              onPressed: () =>
                  ref.invalidate(groupSettlementsProvider(groupId)),
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ),
          data: (items) => RefreshIndicator(
            onRefresh: () =>
                ref.refresh(groupSettlementsProvider(groupId).future),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
              children: items.isEmpty
                  ? const [
                      Card(
                        child: Padding(
                          padding: EdgeInsets.all(28),
                          child: Column(
                            children: [
                              Icon(Icons.handshake_outlined, size: 48),
                              SizedBox(height: 10),
                              Text('No payments recorded yet.'),
                            ],
                          ),
                        ),
                      ),
                    ]
                  : items
                        .map(
                          (settlement) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _SettlementCard(
                              settlement: settlement,
                              currency: currency,
                              onComplete:
                                  settlement.status == SettlementStatus.pending
                                  ? submission.isLoading
                                        ? null
                                        : () async {
                                            final updated = await ref
                                                .read(
                                                  settlementControllerProvider
                                                      .notifier,
                                                )
                                                .updateStatus(
                                                  settlement.id,
                                                  SettlementStatus.completed,
                                                );
                                            if (updated == null) return;
                                            ref.invalidate(
                                              groupSettlementsProvider(groupId),
                                            );
                                            ref.invalidate(
                                              groupDetailProvider(groupId),
                                            );
                                            ref.invalidate(
                                              groupSummariesProvider,
                                            );
                                          }
                                  : null,
                            ),
                          ),
                        )
                        .toList(growable: false),
            ),
          ),
        ),
      ),
    );
  }
}

class _SettlementCard extends StatelessWidget {
  const _SettlementCard({
    required this.settlement,
    required this.currency,
    required this.onComplete,
  });

  final SettlementModel settlement;
  final String currency;
  final VoidCallback? onComplete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor = switch (settlement.status) {
      SettlementStatus.completed => theme.colorScheme.primary,
      SettlementStatus.pending => Colors.orange,
      SettlementStatus.cancelled => theme.colorScheme.error,
    };
    final payer = settlement.payer.fullName ?? settlement.payer.username;
    final receiver =
        settlement.receiver.fullName ?? settlement.receiver.username;

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: const CircleAvatar(child: Icon(Icons.arrow_forward)),
        title: Text('$payer paid $receiver'),
        subtitle: Text(
          '${settlement.paymentMethod.label} · ${settlement.status.label}'
          '${settlement.note == null ? '' : '\n${settlement.note}'}',
        ),
        isThreeLine: settlement.note != null,
        trailing: onComplete == null
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$currency ${settlement.amount.toStringAsFixed(2)}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Icon(Icons.circle, size: 10, color: statusColor),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$currency ${settlement.amount.toStringAsFixed(2)}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextButton(
                    onPressed: onComplete,
                    child: const Text('Mark paid'),
                  ),
                ],
              ),
      ),
    );
  }
}
