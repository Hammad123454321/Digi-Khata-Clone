import 'package:flutter/widgets.dart';

import '../../core/localization/app_localizations.dart';

/// Re-runs locale-dependent setup (e.g. attaching localized form validators)
/// exactly once per locale change.
///
/// Usage:
/// ```dart
/// class _MyScreenState extends State<MyScreen> with LocaleAwareFormMixin {
///   @override
///   Widget build(BuildContext context) {
///     final loc = AppLocalizations.of(context)!;
///     relocalizeIfNeeded(loc, () {
///       _form.control('amount').setValidators([
///         ReactiveValidators.amount(loc.amount, loc),
///       ]);
///       _form.control('amount').updateValueAndValidity();
///     });
///     ...
///   }
/// }
/// ```
mixin LocaleAwareFormMixin<T extends StatefulWidget> on State<T> {
  String? _lastLocaleCode;

  /// Invokes [relocalize] when the active locale differs from the last time
  /// this ran. Returns `true` if [relocalize] was called.
  bool relocalizeIfNeeded(AppLocalizations loc, VoidCallback relocalize) {
    final code = loc.locale.languageCode;
    if (_lastLocaleCode == code) return false;
    relocalize();
    _lastLocaleCode = code;
    return true;
  }
}
