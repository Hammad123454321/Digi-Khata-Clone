import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../di/injection.dart';
import '../security/app_lock_service.dart';
import '../../features/auth/screens/app_lock_screen.dart';
import '../../features/business/bloc/business_bloc.dart';
import '../../features/business/bloc/business_state.dart';
import '../../features/home/screens/main_shell.dart';

class AppLockWrapper extends StatefulWidget {
  const AppLockWrapper({super.key});

  @override
  State<AppLockWrapper> createState() => _AppLockWrapperState();
}

class _AppLockWrapperState extends State<AppLockWrapper>
    with WidgetsBindingObserver {
  /// How long the app may sit in the background before it asks for the PIN
  /// again. Short trips (a share sheet, a phone call) stay unlocked.
  static const Duration _relockAfter = Duration(minutes: 1);

  final AppLockService _lockService = getIt<AppLockService>();

  bool _checking = true;
  bool _locked = false;
  bool _lockRouteShown = false;
  DateTime? _backgroundedAt;
  String? _businessId;
  int _shellGeneration = 0;

  @override
  void initState() {
    super.initState();
    final businessState = context.read<BusinessBloc>().state;
    if (businessState is BusinessLoaded) {
      _businessId = businessState.currentBusinessId;
    }
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _backgroundedAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final backgroundedAt = _backgroundedAt;
      _backgroundedAt = null;
      if (backgroundedAt != null &&
          DateTime.now().difference(backgroundedAt) >= _relockAfter) {
        _relock();
      }
    }
  }

  /// Covers whatever screen is open, so the user comes back to it after
  /// unlocking.
  Future<void> _relock() async {
    if (_checking || _locked || _lockRouteShown) return;
    if (!await _lockService.isLockEnabled() || !mounted) return;
    _lockRouteShown = true;
    await Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<bool>(
        fullscreenDialog: true,
        builder: (_) => const AppLockScreen(),
      ),
    );
    _lockRouteShown = false;
  }

  void _onBusinessState(BuildContext context, BusinessState state) {
    final id = (state as BusinessLoaded).currentBusinessId;
    if (id == _businessId) return;
    final switched = _businessId != null;
    _businessId = id;
    // The per-business blocs live under MainShell: recreate it on a switch
    // so no screen keeps showing the previous business's data.
    if (switched) setState(() => _shellGeneration++);
  }

  Future<void> _init() async {
    final enabled = await _lockService.isLockEnabled();
    if (mounted) {
      setState(() {
        _locked = enabled;
        _checking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_locked) {
      return AppLockScreen(
        onUnlocked: () => setState(() => _locked = false),
      );
    }

    return BlocListener<BusinessBloc, BusinessState>(
      listenWhen: (_, current) => current is BusinessLoaded,
      listener: _onBusinessState,
      child: MainShell(key: ValueKey(_shellGeneration)),
    );
  }
}
