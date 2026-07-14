import 'package:expenses_splitter/features/auth/data/profile_model.dart';

enum SettlementStatus {
  pending('pending', 'Pending'),
  completed('completed', 'Completed'),
  cancelled('cancelled', 'Cancelled');

  const SettlementStatus(this.databaseValue, this.label);

  final String databaseValue;
  final String label;
}

enum PaymentMethod {
  cash('cash', 'Cash'),
  bankTransfer('bank_transfer', 'Bank transfer'),
  card('card', 'Card'),
  other('other', 'Other');

  const PaymentMethod(this.databaseValue, this.label);

  final String databaseValue;
  final String label;
}

class SettlementDraft {
  const SettlementDraft({
    required this.groupId,
    required this.payerId,
    required this.receiverId,
    required this.amount,
    required this.paymentMethod,
    required this.status,
    this.note,
  });

  final String groupId;
  final String payerId;
  final String receiverId;
  final double amount;
  final PaymentMethod paymentMethod;
  final SettlementStatus status;
  final String? note;
}

class SettlementModel {
  const SettlementModel({
    required this.id,
    required this.groupId,
    required this.payer,
    required this.receiver,
    required this.amount,
    required this.paymentMethod,
    required this.status,
    required this.createdAt,
    this.note,
  });

  final String id;
  final String groupId;
  final ProfileModel payer;
  final ProfileModel receiver;
  final double amount;
  final PaymentMethod paymentMethod;
  final SettlementStatus status;
  final String? note;
  final DateTime createdAt;

  factory SettlementModel.fromJson(Map<String, dynamic> json) {
    return SettlementModel(
      id: json['id'] as String,
      groupId: json['group_id'] as String,
      payer: ProfileModel.fromJson(
        Map<String, dynamic>.from(json['payer'] as Map),
      ),
      receiver: ProfileModel.fromJson(
        Map<String, dynamic>.from(json['receiver'] as Map),
      ),
      amount: (json['amount'] as num).toDouble(),
      paymentMethod: PaymentMethod.values.firstWhere(
        (method) => method.databaseValue == json['payment_method'],
        orElse: () => PaymentMethod.other,
      ),
      status: SettlementStatus.values.firstWhere(
        (status) => status.databaseValue == json['status'],
        orElse: () => SettlementStatus.pending,
      ),
      note: json['short_note'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
