import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/injection.dart';
import '../../../data/repositories/invoice_repository.dart';
import '../../../data/repositories/reports_repository.dart';
import '../../invoices/bloc/invoice_bloc.dart';
import '../../reports/bloc/reports_bloc.dart';
import '../../invoices/screens/invoices_screen.dart';
import '../../reports/screens/reports_screen.dart';
import '../../more/screens/more_screen.dart';
import '../../../core/localization/locale_bloc.dart';
import '../../business/bloc/business_bloc.dart';
import '../../business/bloc/business_state.dart';
import 'home_tab.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/security/permission_service.dart';
import '../../../shared/layout/responsive_frame.dart';
import '../../../shared/layout/shell_tab_focus.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  /// Bumped on every tab change so the newly shown tab can reload.
  int _activation = 0;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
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
    final tabs = <_ShellTab>[
      _ShellTab(
        child: const HomeTab(),
        label: loc.home,
        activeIcon: Icons.home,
        inactiveIcon: Icons.home_outlined,
      ),
      if (canViewInvoices)
        _ShellTab(
          child: const InvoicesScreen(),
          label: loc.sale,
          activeIcon: Icons.store,
          inactiveIcon: Icons.store_outlined,
        ),
      if (canViewReports)
        _ShellTab(
          child: const ReportsScreen(),
          label: loc.money,
          activeIcon: Icons.account_balance_wallet,
          inactiveIcon: Icons.account_balance_wallet_outlined,
        ),
      _ShellTab(
        child: const MoreScreen(),
        label: loc.more,
        activeIcon: Icons.grid_view,
        inactiveIcon: Icons.grid_view_outlined,
      ),
    ];
    final currentIndex = _currentIndex.clamp(0, tabs.length - 1);

    return MultiBlocProvider(
      providers: [
        BlocProvider<InvoiceBloc>(
          create: (context) => InvoiceBloc(
            invoiceRepository: getIt<InvoiceRepository>(),
          ),
        ),
        BlocProvider<ReportsBloc>(
          create: (context) => ReportsBloc(
            reportsRepository: getIt<ReportsRepository>(),
          ),
        ),
      ],
      child: BlocListener<BusinessBloc, BusinessState>(
        listener: (context, state) {
          // Update locale when business changes
          if (state is BusinessLoaded) {
            final currentBusiness = state.currentBusiness;
            if (currentBusiness != null &&
                currentBusiness.languagePreference != null) {
              final langCode = currentBusiness.languagePreference!;
              // Only update locale if it's different to avoid unnecessary rebuilds
              final currentLocale = context.read<LocaleBloc>().state.locale;
              if (currentLocale.languageCode != langCode) {
                context.read<LocaleBloc>().add(ChangeLocale(Locale(langCode)));
              }
            }
          }
        },
        child: _buildScaffold(context, tabs, currentIndex),
      ),
    );
  }

  void _select(int index) {
    if (index == _currentIndex) return;
    setState(() {
      _currentIndex = index;
      _activation++;
    });
  }

  Widget _buildScaffold(
    BuildContext context,
    List<_ShellTab> tabs,
    int currentIndex,
  ) {
    final theme = Theme.of(context);
    final body = IndexedStack(
      index: currentIndex,
      children: [
        for (var i = 0; i < tabs.length; i++)
          ShellTabFocus(
            activation: i == currentIndex ? _activation : -1,
            child: tabs[i].child,
          ),
      ],
    );

    // Wide screens: a side rail instead of a phone-style bottom bar.
    if (MediaQuery.sizeOf(context).width >= kSideNavBreakpoint) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: currentIndex,
              onDestinationSelected: _select,
              labelType: NavigationRailLabelType.all,
              backgroundColor: theme.colorScheme.surface,
              indicatorColor: theme.colorScheme.primary.withValues(alpha: 0.12),
              selectedIconTheme:
                  IconThemeData(color: theme.colorScheme.primary),
              selectedLabelTextStyle: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
              destinations: [
                for (final tab in tabs)
                  NavigationRailDestination(
                    icon: Icon(tab.inactiveIcon),
                    selectedIcon: Icon(tab.activeIcon),
                    label: Text(tab.label),
                  ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: body),
          ],
        ),
      );
    }

    return Scaffold(
      body: body,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          boxShadow: [
            BoxShadow(
              color: theme.shadowColor.withValues(
                alpha: theme.brightness == Brightness.dark ? 0.3 : 0.08,
              ),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: currentIndex,
          type: BottomNavigationBarType.fixed,
          backgroundColor: theme.colorScheme.surface,
          selectedItemColor: theme.colorScheme.primary,
          unselectedItemColor: theme.colorScheme.onSurfaceVariant,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          iconSize: 22,
          landscapeLayout: BottomNavigationBarLandscapeLayout.centered,
          selectedIconTheme: const IconThemeData(size: 22),
          unselectedIconTheme: const IconThemeData(size: 20),
          onTap: _select,
          items: [
            for (var i = 0; i < tabs.length; i++)
              BottomNavigationBarItem(
                icon: Icon(
                  currentIndex == i ? tabs[i].activeIcon : tabs[i].inactiveIcon,
                ),
                label: tabs[i].label,
              ),
          ],
        ),
      ),
    );
  }
}

class _ShellTab {
  const _ShellTab({
    required this.child,
    required this.label,
    required this.activeIcon,
    required this.inactiveIcon,
  });

  final Widget child;
  final String label;
  final IconData activeIcon;
  final IconData inactiveIcon;
}
