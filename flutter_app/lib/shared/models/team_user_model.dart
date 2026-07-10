import 'package:equatable/equatable.dart';

class TeamUserModel extends Equatable {
  const TeamUserModel({
    this.membershipId,
    this.userId,
    this.name,
    this.phone,
    required this.legacyRole,
    this.roleId,
    this.roleName,
    required this.isActive,
    required this.isPending,
    this.inviteId,
  });

  factory TeamUserModel.fromJson(Map<String, dynamic> json) {
    return TeamUserModel(
      membershipId: _nullableString(json['membership_id']),
      userId: _nullableString(json['user_id']),
      name: _nullableString(json['name']),
      phone: _nullableString(json['phone']),
      legacyRole: _nullableString(json['legacy_role']) ?? 'staff',
      roleId: _nullableString(json['role_id']),
      roleName: _nullableString(json['role_name']),
      isActive: json['is_active'] != false,
      isPending: json['is_pending'] == true,
      inviteId: _nullableString(json['invite_id']),
    );
  }

  final String? membershipId;
  final String? userId;
  final String? name;
  final String? phone;
  final String legacyRole;
  final String? roleId;
  final String? roleName;
  final bool isActive;
  final bool isPending;
  final String? inviteId;

  @override
  List<Object?> get props => [
        membershipId,
        userId,
        name,
        phone,
        legacyRole,
        roleId,
        roleName,
        isActive,
        isPending,
        inviteId,
      ];
}

String? _nullableString(dynamic value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}
