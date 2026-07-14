import 'package:expenses_splitter/features/settlements/data/settlement_model.dart';
import 'package:expenses_splitter/features/settlements/data/settlement_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SettlementController extends Notifier<AsyncValue<SettlementModel?>> {
  @override
  AsyncValue<SettlementModel?> build() => const AsyncData(null);

  Future<SettlementModel?> createSettlement(SettlementDraft draft) async {
    state = const AsyncLoading();
    try {
      final settlement = await ref
          .read(settlementRepositoryProvider)
          .createSettlement(draft);
      state = AsyncData(settlement);
      return settlement;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      return null;
    }
  }

  Future<SettlementModel?> updateStatus(
    String settlementId,
    SettlementStatus status,
  ) async {
    state = const AsyncLoading();
    try {
      final settlement = await ref
          .read(settlementRepositoryProvider)
          .updateStatus(settlementId, status);
      state = AsyncData(settlement);
      return settlement;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      return null;
    }
  }
}

final settlementControllerProvider =
    NotifierProvider.autoDispose<
      SettlementController,
      AsyncValue<SettlementModel?>
    >(SettlementController.new);
