import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../di/injection.dart';
import '../localization/app_localizations.dart';
import '../storage/local_storage_service.dart';
import 'app_update_service.dart';
import 'web_shell.dart';

/// Keeps installs current.
///
/// Android: offers a newer build from the server, and blocks the app while
/// the running build is below the admin's minimum. Web: offers a reload when
/// a new release is live. Safari on iPhone: explains how to install.
class AppUpdateWatcher extends StatefulWidget {
  const AppUpdateWatcher({
    super.key,
    required this.navigatorKey,
    required this.child,
    this.service,
    this.recheckAfter = const Duration(minutes: 30),
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;
  final AppUpdateService? service;

  /// How long after a check coming back to the app checks again.
  final Duration recheckAfter;

  @override
  State<AppUpdateWatcher> createState() => _AppUpdateWatcherState();
}

class _AppUpdateWatcherState extends State<AppUpdateWatcher>
    with WidgetsBindingObserver {
  late final AppUpdateService _service = widget.service ?? AppUpdateService();
  DateTime? _lastCheck;
  bool _dialogOpen = false;
  int? _postponedBuild;
  String? _webStamp;
  String? _offeredWebStamp;
  bool _showIosHint = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _showIosHint = isIosBrowserNotInstalled &&
        !getIt<LocalStorageService>().isIosInstallHintDismissed();
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final last = _lastCheck;
    if (last == null ||
        DateTime.now().difference(last) >= widget.recheckAfter) {
      _check();
    }
  }

  Future<void> _check() async {
    if (_dialogOpen) return;
    _lastCheck = DateTime.now();
    try {
      if (kIsWeb) {
        await _checkWeb();
      } else if (AppUpdateService.isSupported) {
        await _checkAndroid();
      }
    } catch (_) {
      // Offline or the server is unreachable: try again on the next resume.
      _lastCheck = null;
    }
  }

  Future<void> _checkAndroid() async {
    final update = await _service.check();
    if (update == null || !mounted) return;
    if (update.urgency == UpdateUrgency.optional &&
        _postponedBuild == update.buildNumber) {
      return;
    }
    final navigatorContext = widget.navigatorKey.currentContext;
    if (navigatorContext == null || !navigatorContext.mounted) return;
    _dialogOpen = true;
    final postponed = await showDialog<bool>(
      context: navigatorContext,
      barrierDismissible: false,
      builder: (_) => _UpdateDialog(update: update, service: _service),
    );
    _dialogOpen = false;
    if (postponed == true) _postponedBuild = update.buildNumber;
  }

  Future<void> _checkWeb() async {
    final stamp = await _service.webBuildStamp();
    if (stamp == null) return;
    final loaded = _webStamp ??= stamp;
    if (stamp == loaded || stamp == _offeredWebStamp || !mounted) return;
    _offeredWebStamp = stamp;
    final navigatorContext = widget.navigatorKey.currentContext;
    if (navigatorContext == null || !navigatorContext.mounted) return;
    final loc = AppLocalizations.of(navigatorContext)!;
    _dialogOpen = true;
    final reload = await showDialog<bool>(
      context: navigatorContext,
      builder: (context) => AlertDialog(
        title: Text(loc.webUpdateTitle),
        content: Text(loc.webUpdateBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(loc.updateLater),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(loc.reload),
          ),
        ],
      ),
    );
    _dialogOpen = false;
    if (reload == true) reloadPage();
  }

  Future<void> _dismissIosHint() async {
    setState(() => _showIosHint = false);
    await getIt<LocalStorageService>().setIosInstallHintDismissed();
  }

  @override
  Widget build(BuildContext context) {
    if (!_showIosHint) return widget.child;
    return Stack(
      children: [
        widget.child,
        // At the top: the bottom of the screen holds the main buttons.
        PositionedDirectional(
          start: 12,
          end: 12,
          top: 12,
          child: SafeArea(
            child: _IosInstallHint(onDismiss: _dismissIosHint),
          ),
        ),
      ],
    );
  }
}

class _UpdateDialog extends StatefulWidget {
  const _UpdateDialog({required this.update, required this.service});

  final AppUpdate update;
  final AppUpdateService service;

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  double? _progress;
  bool _failed = false;

  bool get _required => widget.update.urgency == UpdateUrgency.required;

  Future<void> _install() async {
    setState(() {
      _progress = 0;
      _failed = false;
    });
    try {
      await widget.service.downloadAndInstall(
        widget.update,
        onProgress: (value) {
          if (mounted) setState(() => _progress = value);
        },
      );
      if (!mounted) return;
      // An optional update leaves the app usable while Android installs it.
      // A required one stays up in case the user cancels the installer.
      if (_required) {
        setState(() => _progress = null);
      } else {
        Navigator.of(context).pop(false);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _progress = null;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final version = widget.update.versionName;
    final downloading = _progress != null;

    return PopScope(
      canPop: !_required && !downloading,
      child: AlertDialog(
        title: Text(
          _required ? loc.updateRequiredTitle : loc.updateAvailableTitle,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              (_required ? loc.updateRequiredBody : loc.updateAvailableBody)
                  .replaceAll('{version}', version),
            ),
            const SizedBox(height: 12),
            if (downloading) ...[
              LinearProgressIndicator(value: _progress),
              const SizedBox(height: 8),
              Text(
                loc.updateDownloading.replaceAll(
                  '{percent}',
                  '${((_progress ?? 0) * 100).round()}',
                ),
                style: theme.textTheme.bodySmall,
              ),
            ] else if (_failed)
              Text(
                loc.updateFailed,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.error),
              )
            else
              Text(
                loc.updateInstallHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        actions: [
          if (!_required)
            TextButton(
              onPressed:
                  downloading ? null : () => Navigator.of(context).pop(true),
              child: Text(loc.updateLater),
            ),
          FilledButton(
            onPressed: downloading ? null : _install,
            child: Text(_failed ? loc.retry : loc.update),
          ),
        ],
      ),
    );
  }
}

class _IosInstallHint extends StatelessWidget {
  const _IosInstallHint({required this.onDismiss});

  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Material(
          elevation: 6,
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 8, 12),
            child: Row(
              children: [
                Icon(Icons.ios_share, color: theme.colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        loc.iosInstallTitle,
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        loc.iosInstallBody,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                TextButton(onPressed: onDismiss, child: Text(loc.gotIt)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
