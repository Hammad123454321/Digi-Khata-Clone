import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/business/bloc/business_bloc.dart';
import '../../features/business/bloc/business_state.dart';
import '../di/injection.dart';
import '../storage/local_storage_service.dart';

class PermissionService {
  PermissionService._();

  static const Map<String, int> _actionPriority = {
    'view': 1,
    'edit': 2,
    'manage': 3,
  };

  static const Map<String, String> _resourceAliases = {
    'banks': 'cash',
    'roles': 'team',
    'staff': 'team',
    'devices': 'team',
  };

  static bool canAccess(
    BuildContext context, {
    required String resource,
    required String action,
  }) {
    final permissions = _resolvePermissions(context);
    return canAccessRaw(
      permissions,
      resource: resource,
      action: action,
    );
  }

  static bool canAccessRaw(
    Map<String, dynamic>? permissions, {
    required String resource,
    required String action,
  }) {
    final normalizedAction = action.trim().toLowerCase();
    final requiredLevel = _actionPriority[normalizedAction];
    if (requiredLevel == null) return false;
    if (permissions == null || permissions.isEmpty) return false;

    final normalizedResource = _normalizedResource(resource);
    final wildcard = permissions['*']?.toString().toLowerCase();
    if (_satisfies(wildcard, requiredLevel)) {
      return true;
    }

    final granted = permissions[normalizedResource]?.toString().toLowerCase();
    if (_satisfies(granted, requiredLevel)) {
      return true;
    }

    return false;
  }

  static Map<String, dynamic>? _resolvePermissions(BuildContext context) {
    try {
      final state = context.read<BusinessBloc>().state;
      if (state is BusinessLoaded) {
        final business = state.currentBusiness;
        if (business?.permissions != null && business!.permissions!.isNotEmpty) {
          return business.permissions;
        }
      }
    } catch (_) {
      // Fall back to local storage when bloc state is unavailable.
    }

    final storage = getIt<LocalStorageService>();
    final businessId = storage.getSelectedBusinessId();
    if (businessId == null || businessId.isEmpty) return null;
    return storage.getBusinessPermissions(businessId);
  }

  static String _normalizedResource(String resource) {
    final normalized = resource.trim().toLowerCase();
    return _resourceAliases[normalized] ?? normalized;
  }

  static bool _satisfies(String? grantedAction, int requiredLevel) {
    if (grantedAction == null) return false;
    final grantedLevel = _actionPriority[grantedAction];
    if (grantedLevel == null) return false;
    return grantedLevel >= requiredLevel;
  }
}
