import 'package:flutter/material.dart';

import '../../../core/routes/app_router.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/security/permission_service.dart';
import '../../../shared/theme/app_theme.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key, this.isSheet = false});

  final bool isSheet;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final loc = AppLocalizations.of(context)!;
    final canViewStock =
        PermissionService.canAccess(context, resource: 'stock', action: 'view');
    final canViewTeam =
        PermissionService.canAccess(context, resource: 'team', action: 'view');
    final canViewExpenses = PermissionService.canAccess(
      context,
      resource: 'expenses',
      action: 'view',
    );
    final canViewCash =
        PermissionService.canAccess(context, resource: 'cash', action: 'view');
    final canViewInvoices = PermissionService.canAccess(
      context,
      resource: 'invoices',
      action: 'view',
    );
    final canViewReports = PermissionService.canAccess(
      context,
      resource: 'reports',
      action: 'view',
    );

    final items = <_MoreItem>[
      if (canViewStock)
        _MoreItem(
          icon: Icons.inventory_2_outlined,
          label: loc.stock,
          onTap: () => Navigator.of(context).pushNamed(AppRouter.stock),
        ),
      if (canViewTeam)
        _MoreItem(
          icon: Icons.groups_outlined,
          label: loc.staff,
          onTap: () => Navigator.of(context).pushNamed(AppRouter.staff),
        ),
      if (canViewExpenses)
        _MoreItem(
          icon: Icons.receipt_long_outlined,
          label: loc.expenses,
          onTap: () => Navigator.of(context).pushNamed(AppRouter.expenses),
        ),
      if (canViewCash)
        _MoreItem(
          icon: Icons.account_balance_outlined,
          label: loc.banks,
          onTap: () => Navigator.of(context).pushNamed(AppRouter.banks),
        ),
      if (canViewTeam)
        _MoreItem(
          icon: Icons.smartphone_outlined,
          label: loc.devices,
          onTap: () => Navigator.of(context).pushNamed(AppRouter.devices),
        ),
      if (canViewReports)
        _MoreItem(
          icon: Icons.notifications_outlined,
          label: loc.reminders,
          onTap: () => Navigator.of(context).pushNamed(AppRouter.reminders),
        ),
      _MoreItem(
        icon: Icons.settings_outlined,
        label: loc.settings,
        onTap: () => Navigator.of(context).pushNamed(AppRouter.settings),
      ),
      if (canViewCash)
        _MoreItem(
          icon: Icons.money_outlined,
          label: loc.cash,
          onTap: () => Navigator.of(context).pushNamed(AppRouter.cash),
        ),
      if (canViewInvoices)
        _MoreItem(
          icon: Icons.receipt_outlined,
          label: loc.invoices,
          onTap: () => Navigator.of(context).pushNamed(AppRouter.invoices),
        ),
    ];

    return Scaffold(
      appBar: isSheet
          ? null
          : AppBar(
              centerTitle: false,
              title: Text(
                loc.more,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              flexibleSpace: Container(
                decoration: const BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                ),
              ),
            ),
      body: items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  loc.noModulesForRole,
                  style: theme.textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
              ),
            )
          // Tiles keep a phone-sized footprint: three across on a phone,
          // more columns rather than giant squares on a wide window.
          : GridView.extent(
              padding: const EdgeInsets.all(16),
              maxCrossAxisExtent: 140,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              children: items,
            ),
    );
  }
}

class _MoreItem extends StatelessWidget {
  const _MoreItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: theme.shadowColor.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 28, color: theme.colorScheme.primary),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
