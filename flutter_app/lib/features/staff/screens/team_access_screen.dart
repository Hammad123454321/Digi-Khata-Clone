import 'package:flutter/material.dart';

import '../../../core/di/injection.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/utils/result.dart';
import '../../../data/repositories/team_repository.dart';
import '../../../shared/models/role_model.dart';
import '../../../shared/models/team_user_model.dart';
import '../../../shared/theme/app_spacing.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/app_button.dart';

class TeamAccessScreen extends StatefulWidget {
  const TeamAccessScreen({
    super.key,
    this.openAddUserOnStart = false,
  });

  final bool openAddUserOnStart;

  @override
  State<TeamAccessScreen> createState() => _TeamAccessScreenState();
}

class _TeamAccessScreenState extends State<TeamAccessScreen> {
  final TeamRepository _teamRepository = getIt<TeamRepository>();
  List<RoleModel> _roles = const [];
  List<TeamUserModel> _teamUsers = const [];
  bool _isLoading = true;
  bool _isRefreshing = false;
  String? _errorMessage;
  bool _startupActionHandled = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData({bool refresh = false}) async {
    if (!mounted) return;
    setState(() {
      _errorMessage = null;
      if (refresh) {
        _isRefreshing = true;
      } else {
        _isLoading = true;
      }
    });

    final rolesResult = await _teamRepository.getRoles();
    final usersResult = await _teamRepository.getTeamUsers();

    if (!mounted) return;

    if (rolesResult is Success<List<RoleModel>> &&
        usersResult is Success<List<TeamUserModel>>) {
      final roles = rolesResult.data.toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      final users = usersResult.data.toList()
        ..sort((a, b) {
          final left = (a.name ?? a.email ?? '').toLowerCase();
          final right = (b.name ?? b.email ?? '').toLowerCase();
          return left.compareTo(right);
        });

      setState(() {
        _roles = roles;
        _teamUsers = users;
        _isLoading = false;
        _isRefreshing = false;
      });

      if (widget.openAddUserOnStart && !_startupActionHandled) {
        _startupActionHandled = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _openAddTeamUserSheet();
          }
        });
      }
      return;
    }

    if (!mounted) return;
    final loc = AppLocalizations.of(context)!;
    setState(() {
      _errorMessage = loc.unableToLoadTeamAccess;
      _isLoading = false;
      _isRefreshing = false;
    });
  }

  Future<void> _openCreateRoleSheet() async {
    final loc = AppLocalizations.of(context)!;
    final result = await showModalBottomSheet<_CreateRolePayload>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _CreateRoleSheet(),
    );
    if (result == null) return;

    final createResult = await _teamRepository.createRole(
      name: result.name,
      permissions: result.permissions,
    );

    if (!mounted) return;
    if (createResult.isFailure) {
      _showError(loc.unableToCreateRole);
      return;
    }
    _showSuccess(loc.roleCreated);
    await _loadData(refresh: true);
  }

  Future<void> _openAddTeamUserSheet() async {
    final loc = AppLocalizations.of(context)!;
    if (_roles.isEmpty) {
      _showError(loc.createAtLeastOneRole);
      return;
    }

    final result = await showModalBottomSheet<_CreateTeamUserPayload>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CreateTeamUserSheet(roles: _roles),
    );
    if (result == null) return;

    final createResult = await _teamRepository.createTeamUser(
      name: result.name,
      email: result.email,
      roleId: result.roleId,
    );
    if (!mounted) return;
    if (createResult.isFailure) {
      _showError(loc.unableToAddTeamUser);
      return;
    }
    _showSuccess(loc.teamUserAdded);
    await _loadData(refresh: true);
  }

  Future<void> _openChangeRoleSheet(TeamUserModel user) async {
    if (user.membershipId == null || _roles.isEmpty) return;
    final loc = AppLocalizations.of(context)!;

    final result = await showModalBottomSheet<_ChangeRolePayload>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ChangeRoleSheet(
        roles: _roles,
        selectedRoleId: user.roleId,
        initialActive: user.isActive,
      ),
    );
    if (result == null) return;

    final updateResult = await _teamRepository.updateTeamUserRole(
      membershipId: user.membershipId!,
      roleId: result.roleId,
      isActive: result.isActive,
    );
    if (!mounted) return;
    if (updateResult.isFailure) {
      _showError(loc.unableToUpdateTeamUser);
      return;
    }
    _showSuccess(loc.teamUserUpdated);
    await _loadData(refresh: true);
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.successColor,
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final loc = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          loc.teamAndRoles,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: AppTheme.primaryGradient,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _isRefreshing ? null : () => _loadData(refresh: true),
            icon: _isRefreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Icon(Icons.refresh, color: Colors.white),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xxl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        AppButton(
                          onPressed: () => _loadData(),
                          label: loc.retry,
                          icon: Icons.refresh,
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => _loadData(refresh: true),
                  child: ListView(
                    padding: AppSpacing.screen,
                    children: [
                      _SummaryCard(
                        roleCount: _roles.length,
                        teamCount: _teamUsers.length,
                        pendingCount:
                            _teamUsers.where((u) => u.isPending).length,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _openCreateRoleSheet,
                              icon: const Icon(Icons.admin_panel_settings),
                              label: Text(loc.createRole),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _openAddTeamUserSheet,
                              icon: const Icon(Icons.person_add),
                              label: Text(loc.addTeamUser),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Text(
                        loc.roles,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      if (_roles.isEmpty)
                        _EmptySection(message: loc.noRolesCreatedYet)
                      else
                        ..._roles.map(
                          (role) => Card(
                            margin: AppSpacing.gapMd,
                            child: ListTile(
                              title: Text(role.name),
                              subtitle: Text(
                                loc.permissionsCount(role.permissions.length),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        loc.teamUsers,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      if (_teamUsers.isEmpty)
                        _EmptySection(message: loc.noTeamUsersYet)
                      else
                        ..._teamUsers.map(
                          (user) => Card(
                            margin: AppSpacing.gapMd,
                            child: ListTile(
                              title:
                                  Text(user.name ?? user.email ?? loc.unknown),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (user.email != null) Text(user.email!),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    loc.roleWithValue(
                                      user.roleName ??
                                          loc.legacyRoleName(user.legacyRole),
                                    ),
                                  ),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.sm,
                                      vertical: AppSpacing.xs,
                                    ),
                                    decoration: BoxDecoration(
                                      color: user.isPending
                                          ? Colors.orange
                                              .withValues(alpha: 0.15)
                                          : AppTheme.successColor
                                              .withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(100),
                                    ),
                                    child: Text(
                                      user.isPending
                                          ? loc.pending
                                          : loc.active,
                                      style: TextStyle(
                                        color: user.isPending
                                            ? Colors.orange.shade800
                                            : AppTheme.successColor,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  if (!user.isPending &&
                                      user.membershipId != null &&
                                      _roles.isNotEmpty)
                                    PopupMenuButton<String>(
                                      onSelected: (value) {
                                        if (value == 'change_role') {
                                          _openChangeRoleSheet(user);
                                        }
                                      },
                                      itemBuilder: (context) => [
                                        PopupMenuItem(
                                          value: 'change_role',
                                          child: Text(loc.changeRole),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.roleCount,
    required this.teamCount,
    required this.pendingCount,
  });

  final int roleCount;
  final int teamCount;
  final int pendingCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final loc = AppLocalizations.of(context)!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            _SummaryCell(label: loc.roles, value: roleCount.toString()),
            _divider(theme),
            _SummaryCell(label: loc.team, value: teamCount.toString()),
            _divider(theme),
            _SummaryCell(label: loc.pending, value: pendingCount.toString()),
          ],
        ),
      ),
    );
  }

  Widget _divider(ThemeData theme) {
    return Container(
      width: 1,
      height: 28,
      color: theme.colorScheme.outlineVariant,
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
    );
  }
}

class _SummaryCell extends StatelessWidget {
  const _SummaryCell({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptySection extends StatelessWidget {
  const _EmptySection({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: theme.colorScheme.surfaceContainerHighest,
      ),
      child: Text(message),
    );
  }
}

class _CreateRolePayload {
  const _CreateRolePayload({
    required this.name,
    required this.permissions,
  });

  final String name;
  final Map<String, String> permissions;
}

class _CreateRoleSheet extends StatefulWidget {
  const _CreateRoleSheet();

  @override
  State<_CreateRoleSheet> createState() => _CreateRoleSheetState();
}

class _CreateRoleSheetState extends State<_CreateRoleSheet> {
  static const List<String> _resources = [
    'customers',
    'suppliers',
    'invoices',
    'stock',
    'cash',
    'expenses',
    'reports',
    'purchase_price',
    'team',
  ];
  static const List<String> _actions = ['none', 'view', 'edit', 'manage'];

  static String _resourceLabel(AppLocalizations loc, String resource) =>
      switch (resource) {
        'customers' => loc.customers,
        'suppliers' => loc.suppliers,
        'invoices' => loc.invoices,
        'stock' => loc.stock,
        'cash' => loc.cash,
        'expenses' => loc.expenses,
        'reports' => loc.reports,
        'purchase_price' => loc.purchasePrice,
        'team' => loc.team,
        _ => resource,
      };

  static String _actionLabel(AppLocalizations loc, String action) =>
      switch (action) {
        'view' => loc.accessView,
        'edit' => loc.accessEdit,
        'manage' => loc.accessManage,
        _ => loc.accessNone,
      };

  final _nameController = TextEditingController();
  final Map<String, String> _resourceActions = {
    for (final resource in _resources) resource: 'none',
  };

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _save() {
    final loc = AppLocalizations.of(context)!;
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(loc.roleNameRequired)),
      );
      return;
    }
    final permissions = <String, String>{};
    for (final entry in _resourceActions.entries) {
      if (entry.value != 'none') {
        permissions[entry.key] = entry.value;
      }
    }
    Navigator.of(context).pop(
      _CreateRolePayload(
        name: name,
        permissions: permissions,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final loc = AppLocalizations.of(context)!;
    return SafeArea(
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          start: AppSpacing.lg,
          end: AppSpacing.lg,
          top: AppSpacing.md,
          bottom: media.viewInsets.bottom + AppSpacing.lg,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: media.size.height * 0.9),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: loc.roleName,
                  hintText: loc.roleNameHint,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Expanded(
                child: ListView.builder(
                  itemCount: _resources.length,
                  itemBuilder: (context, index) {
                    final resource = _resources[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(_resourceLabel(loc, resource)),
                      trailing: DropdownButton<String>(
                        value: _resourceActions[resource],
                        items: _actions
                            .map(
                              (action) => DropdownMenuItem(
                                value: action,
                                child: Text(_actionLabel(loc, action)),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() => _resourceActions[resource] = value);
                        },
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                onPressed: _save,
                label: loc.createRole,
                icon: Icons.check,
                isFullWidth: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CreateTeamUserPayload {
  const _CreateTeamUserPayload({
    required this.name,
    required this.email,
    required this.roleId,
  });

  final String name;
  final String email;
  final String roleId;
}

class _CreateTeamUserSheet extends StatefulWidget {
  const _CreateTeamUserSheet({required this.roles});

  final List<RoleModel> roles;

  @override
  State<_CreateTeamUserSheet> createState() => _CreateTeamUserSheetState();
}

class _CreateTeamUserSheetState extends State<_CreateTeamUserSheet> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  String? _roleId;

  @override
  void initState() {
    super.initState();
    _roleId = widget.roles.isNotEmpty ? widget.roles.first.id : null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _save() {
    final loc = AppLocalizations.of(context)!;
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    if (name.isEmpty || email.isEmpty || _roleId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(loc.nameEmailRoleRequired)),
      );
      return;
    }
    Navigator.of(context).pop(
      _CreateTeamUserPayload(
        name: name,
        email: email,
        roleId: _roleId!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final loc = AppLocalizations.of(context)!;
    return SafeArea(
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          start: AppSpacing.lg,
          end: AppSpacing.lg,
          top: AppSpacing.md,
          bottom: media.viewInsets.bottom + AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: loc.name,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _emailController,
              decoration: InputDecoration(
                labelText: loc.email,
                hintText: loc.emailHint,
              ),
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: _roleId,
              decoration: InputDecoration(
                labelText: loc.role,
              ),
              items: widget.roles
                  .map(
                    (role) => DropdownMenuItem(
                      value: role.id,
                      child: Text(role.name),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _roleId = value),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              onPressed: _save,
              label: loc.addTeamUser,
              icon: Icons.check,
              isFullWidth: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _ChangeRolePayload {
  const _ChangeRolePayload({
    required this.roleId,
    required this.isActive,
  });

  final String roleId;
  final bool isActive;
}

class _ChangeRoleSheet extends StatefulWidget {
  const _ChangeRoleSheet({
    required this.roles,
    required this.selectedRoleId,
    required this.initialActive,
  });

  final List<RoleModel> roles;
  final String? selectedRoleId;
  final bool initialActive;

  @override
  State<_ChangeRoleSheet> createState() => _ChangeRoleSheetState();
}

class _ChangeRoleSheetState extends State<_ChangeRoleSheet> {
  late String _selectedRoleId;
  late bool _isActive;

  @override
  void initState() {
    super.initState();
    _selectedRoleId = widget.selectedRoleId ??
        (widget.roles.isNotEmpty ? widget.roles.first.id : '');
    _isActive = widget.initialActive;
  }

  void _save() {
    final loc = AppLocalizations.of(context)!;
    if (_selectedRoleId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(loc.selectRole)),
      );
      return;
    }
    Navigator.of(context).pop(
      _ChangeRolePayload(
        roleId: _selectedRoleId,
        isActive: _isActive,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final loc = AppLocalizations.of(context)!;
    return SafeArea(
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          start: AppSpacing.lg,
          end: AppSpacing.lg,
          top: AppSpacing.md,
          bottom: media.viewInsets.bottom + AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _selectedRoleId.isEmpty ? null : _selectedRoleId,
              decoration: InputDecoration(
                labelText: loc.role,
              ),
              items: widget.roles
                  .map(
                    (role) => DropdownMenuItem(
                      value: role.id,
                      child: Text(role.name),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value == null) return;
                setState(() => _selectedRoleId = value);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            SwitchListTile(
              value: _isActive,
              title: Text(loc.active),
              onChanged: (value) => setState(() => _isActive = value),
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              onPressed: _save,
              label: loc.update,
              icon: Icons.check,
              isFullWidth: true,
            ),
          ],
        ),
      ),
    );
  }
}
