import 'package:flutter/material.dart';

import '../../../core/di/injection.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../data/repositories/business_repository.dart';
import '../../../shared/models/business_model.dart';
import '../../../shared/theme/app_spacing.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/utils/validators.dart';
import '../../../shared/widgets/app_button.dart';

/// Time zones offered first; the business's own is added when it is not one
/// of them. The server accepts any IANA name.
const commonTimezones = <String>[
  'Asia/Karachi',
  'Asia/Dubai',
  'Asia/Riyadh',
  'Asia/Qatar',
  'Asia/Kuwait',
  'Asia/Bahrain',
  'Asia/Muscat',
  'Asia/Kolkata',
  'Asia/Dhaka',
  'Asia/Kabul',
  'Asia/Tehran',
  'Europe/Istanbul',
  'Europe/London',
  'Europe/Berlin',
  'America/New_York',
  'America/Chicago',
  'America/Los_Angeles',
  'America/Toronto',
  'Australia/Sydney',
];

const _defaultTimezone = 'Asia/Karachi';

/// Edit the selected business's name, contact details and time zone.
///
/// Pops with the saved [BusinessModel], or null when nothing was saved.
class BusinessDetailsScreen extends StatefulWidget {
  const BusinessDetailsScreen({super.key, required this.business});

  final BusinessModel business;

  @override
  State<BusinessDetailsScreen> createState() => _BusinessDetailsScreenState();
}

class _BusinessDetailsScreenState extends State<BusinessDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.business.name);
  late final _email = TextEditingController(text: widget.business.email);
  late final _address = TextEditingController(text: widget.business.address);
  late final _area = TextEditingController(text: widget.business.area);
  late final _city = TextEditingController(text: widget.business.city);
  late String _timezone = widget.business.timezone ?? _defaultTimezone;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _email, _address, _area, _city]) {
      c.dispose();
    }
    super.dispose();
  }

  /// The trimmed text when it differs from [initial], else null.
  String? _changed(TextEditingController controller, String? initial) {
    final value = controller.text.trim();
    return value == (initial?.trim() ?? '') ? null : value;
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final loc = AppLocalizations.of(context)!;
    final business = widget.business;
    final timezone =
        _timezone == (business.timezone ?? _defaultTimezone) ? null : _timezone;
    final name = _changed(_name, business.name);
    final email = _changed(_email, business.email);
    final address = _changed(_address, business.address);
    final area = _changed(_area, business.area);
    final city = _changed(_city, business.city);
    if ([name, email, address, area, city, timezone].every((v) => v == null)) {
      Navigator.of(context).pop();
      return;
    }

    setState(() => _saving = true);
    final result = await getIt<BusinessRepository>().updateBusiness(
      businessId: business.id,
      name: name,
      email: email,
      address: address,
      area: area,
      city: city,
      timezone: timezone,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    final saved = result.dataOrNull;
    final messenger = ScaffoldMessenger.of(context);
    if (saved == null) {
      messenger.showSnackBar(
        SnackBar(
          content:
              Text(result.failureOrNull?.message ?? loc.somethingWentWrong),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(loc.businessDetailsSaved),
        backgroundColor: AppTheme.successColor,
      ),
    );
    Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final zones = [
      ...commonTimezones,
      if (!commonTimezones.contains(_timezone)) _timezone,
    ];

    return Scaffold(
      appBar: AppBar(
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          loc.businessDetails,
          style: theme.textTheme.titleLarge?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppTheme.primaryGradient),
        ),
      ),
      body: SingleChildScrollView(
        padding: AppSpacing.screen,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _name,
                decoration: InputDecoration(
                  labelText: loc.businessName,
                  prefixIcon: const Icon(Icons.storefront_outlined),
                ),
                textCapitalization: TextCapitalization.words,
                validator: (value) => AppValidators.required(
                  value?.trim(),
                  loc.businessName,
                  loc,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                initialValue: widget.business.phone,
                enabled: false,
                decoration: InputDecoration(
                  labelText: loc.phone,
                  helperText: loc.businessPhoneFixed,
                  prefixIcon: const Icon(Icons.phone_outlined),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: loc.emailOptional,
                  prefixIcon: const Icon(Icons.email_outlined),
                ),
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  return trimmed.isEmpty
                      ? null
                      : AppValidators.email(trimmed, loc);
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _address,
                decoration: InputDecoration(
                  labelText: loc.businessAddress,
                  hintText: loc.addressLineHint,
                  prefixIcon: const Icon(Icons.location_on_outlined),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _area,
                      decoration: InputDecoration(labelText: loc.areaHint),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _city,
                      decoration: InputDecoration(labelText: loc.cityHint),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _timezone,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: loc.timeZone,
                  helperText: loc.timeZoneHelp,
                  helperMaxLines: 2,
                  prefixIcon: const Icon(Icons.schedule),
                ),
                items: [
                  for (final zone in zones)
                    DropdownMenuItem(
                      value: zone,
                      child: Text(zone.replaceAll('_', ' ')),
                    ),
                ],
                onChanged: (zone) {
                  if (zone != null) setState(() => _timezone = zone);
                },
              ),
              const SizedBox(height: 24),
              AppButton(
                onPressed: _saving ? null : _save,
                label: loc.save,
                icon: Icons.check,
                isLoading: _saving,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
