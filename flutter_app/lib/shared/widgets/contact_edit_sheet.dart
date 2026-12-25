import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/utils/result.dart';
import '../utils/validators.dart' show AppValidators;
import 'app_button.dart';
import 'app_text_field.dart';

/// The details a customer or supplier can have edited.
class ContactDetails {
  const ContactDetails({
    required this.name,
    this.phone,
    this.email,
    this.address,
  });

  final String name;
  final String? phone;
  final String? email;
  final String? address;
}

/// Bottom sheet to edit a contact's name, phone, email and address.
///
/// [onSave] sends the edit and returns the result; the sheet closes with the
/// saved value on success and shows the error otherwise.
Future<T?> showContactEditSheet<T>(
  BuildContext context, {
  required String title,
  required ContactDetails initial,
  required Future<Result<T>> Function(ContactDetails details) onSave,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ContactEditSheet<T>(
      title: title,
      initial: initial,
      onSave: onSave,
    ),
  );
}

class _ContactEditSheet<T> extends StatefulWidget {
  const _ContactEditSheet({
    required this.title,
    required this.initial,
    required this.onSave,
  });

  final String title;
  final ContactDetails initial;
  final Future<Result<T>> Function(ContactDetails details) onSave;

  @override
  State<_ContactEditSheet<T>> createState() => _ContactEditSheetState<T>();
}

class _ContactEditSheetState<T> extends State<_ContactEditSheet<T>> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial.name);
  late final _phone = TextEditingController(text: widget.initial.phone);
  late final _email = TextEditingController(text: widget.initial.email);
  late final _address = TextEditingController(text: widget.initial.address);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _address.dispose();
    super.dispose();
  }

  String? _valueOf(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : text;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final loc = AppLocalizations.of(context)!;
    setState(() {
      _saving = true;
      _error = null;
    });
    final result = await widget.onSave(
      ContactDetails(
        name: _name.text.trim(),
        phone: _valueOf(_phone),
        email: _valueOf(_email),
        address: _valueOf(_address),
      ),
    );
    if (!mounted) return;
    if (result.isSuccess) {
      Navigator.of(context).pop(result.dataOrNull);
      return;
    }
    final message = result.failureOrNull?.message;
    setState(() {
      _saving = false;
      _error = message == 'sync_before_edit'
          ? loc.syncBeforeEdit
          : message ?? loc.somethingWentWrong;
    });
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          start: 16,
          end: 16,
          top: 12,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.title,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      tooltip: loc.cancel,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                AppTextField(
                  controller: _name,
                  label: loc.name,
                  prefixIcon: const Icon(Icons.person),
                  textInputAction: TextInputAction.next,
                  validator: (value) =>
                      AppValidators.required(value, loc.name, loc),
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _phone,
                  label: loc.phoneOptional,
                  prefixIcon: const Icon(Icons.phone),
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (value) => value == null || value.isEmpty
                      ? null
                      : AppValidators.phone(value, loc),
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _email,
                  label: loc.emailOptional,
                  prefixIcon: const Icon(Icons.email),
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: (value) => value == null || value.isEmpty
                      ? null
                      : AppValidators.email(value, loc),
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _address,
                  label: loc.addressOptional,
                  prefixIcon: const Icon(Icons.location_on),
                  maxLines: 2,
                  textInputAction: TextInputAction.done,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: theme.colorScheme.error),
                  ),
                ],
                const SizedBox(height: 20),
                AppButton(
                  onPressed: _saving ? null : _save,
                  label: loc.save,
                  icon: Icons.check,
                  isFullWidth: true,
                  isLoading: _saving,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
