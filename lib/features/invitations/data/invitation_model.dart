import 'package:expenses_splitter/features/auth/data/profile_model.dart';
import 'package:expenses_splitter/features/groups/data/group_model.dart';

enum InvitationStatus {
  pending,
  accepted,
  declined,
  cancelled;

  static InvitationStatus fromDatabase(String value) {
    return InvitationStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => InvitationStatus.pending,
    );
  }
}

class GroupInvitationModel {
  const GroupInvitationModel({
    required this.id,
    required this.group,
    required this.invitedBy,
    required this.code,
    required this.status,
    required this.expiresAt,
    required this.createdAt,
    this.invitee,
  });

  final String id;
  final GroupModel group;
  final ProfileModel invitedBy;
  final ProfileModel? invitee;
  final String code;
  final InvitationStatus status;
  final DateTime expiresAt;
  final DateTime createdAt;

  bool get isTargeted => invitee != null;

  factory GroupInvitationModel.fromJson(Map<String, dynamic> json) {
    final inviteeJson = json['invitee'];
    return GroupInvitationModel(
      id: json['id'] as String,
      group: GroupModel.fromJson(
        Map<String, dynamic>.from(json['group'] as Map),
      ),
      invitedBy: ProfileModel.fromJson(
        Map<String, dynamic>.from(json['inviter'] as Map),
      ),
      invitee: inviteeJson == null
          ? null
          : ProfileModel.fromJson(
              Map<String, dynamic>.from(inviteeJson as Map),
            ),
      code: json['code'] as String,
      status: InvitationStatus.fromDatabase(json['status'] as String),
      expiresAt: DateTime.parse(json['expires_at'] as String),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
