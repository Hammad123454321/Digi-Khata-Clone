import 'package:equatable/equatable.dart';

class RoleModel extends Equatable {
  const RoleModel({
    required this.id,
    required this.businessId,
    required this.name,
    required this.permissions,
    required this.isActive,
    required this.isSystem,
  });

  factory RoleModel.fromJson(Map<String, dynamic> json) {
    final rawPermissions = json['permissions'];
    final permissions = <String, String>{};
    if (rawPermissions is Map) {
      for (final entry in rawPermissions.entries) {
        final resource = entry.key.toString().trim().toLowerCase();
        final action = entry.value.toString().trim().toLowerCase();
        if (resource.isNotEmpty && action.isNotEmpty) {
          permissions[resource] = action;
        }
      }
    }

    return RoleModel(
      id: (json['id'] ?? '').toString(),
      businessId: (json['business_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      permissions: permissions,
      isActive: json['is_active'] == true,
      isSystem: json['is_system'] == true,
    );
  }

  final String id;
  final String businessId;
  final String name;
  final Map<String, String> permissions;
  final bool isActive;
  final bool isSystem;

  @override
  List<Object?> get props => [
        id,
        businessId,
        name,
        permissions,
        isActive,
        isSystem,
      ];
}
