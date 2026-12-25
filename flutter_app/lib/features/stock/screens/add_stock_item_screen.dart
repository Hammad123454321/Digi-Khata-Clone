import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:reactive_forms/reactive_forms.dart';
import '../../../shared/mixins/locale_aware_form_mixin.dart';
import '../../../shared/theme/app_spacing.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/utils/validators.dart' show ReactiveValidators;
import '../../../core/utils/currency_utils.dart';
import '../../../core/localization/app_localizations.dart';
import '../bloc/stock_bloc.dart';
import '../bloc/stock_event.dart';
import '../bloc/stock_state.dart';

class AddStockItemScreen extends StatefulWidget {
  const AddStockItemScreen({super.key});

  @override
  State<AddStockItemScreen> createState() => _AddStockItemScreenState();
}

class _AddStockItemScreenState extends State<AddStockItemScreen>
    with LocaleAwareFormMixin {
  final FormGroup _form = FormGroup({
    'name': FormControl<String>(
      validators: [Validators.required],
    ),
    'purchasePrice': FormControl<String>(
      validators: [Validators.required, ReactiveValidators.amount()],
    ),
    'salePrice': FormControl<String>(
      validators: [Validators.required, ReactiveValidators.amount()],
    ),
    'unit': FormControl<String>(
      value: 'pcs',
      validators: [Validators.required],
    ),
    // Empty by default (field shows a "0" hint) so typing isn't prepended to a
    // literal "0" → "050". Empty is treated as 0 downstream.
    'openingStock': FormControl<String>(
      value: '',
      validators: [ReactiveValidators.amountOptional()],
    ),
    // Optional: the server raises a low-stock alert at or below it.
    'minStockThreshold': FormControl<String>(
      value: '',
      validators: [ReactiveValidators.amountOptional()],
    ),
    'description': FormControl<String>(),
  });

  bool _isLoading = false;

  /// Treat a blank numeric field as "0" for the API payload.
  String _normalizedNumber(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? '0' : trimmed;
  }

  String? _optionalNumber(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  void _handleSubmit() {
    if (_isLoading) return;
    if (_form.valid) {
      setState(() => _isLoading = true);
      context.read<StockBloc>().add(
            CreateStockItemEvent(
              name: _form.control('name').value as String,
              purchasePrice: _form.control('purchasePrice').value as String,
              salePrice: _form.control('salePrice').value as String,
              unit: _form.control('unit').value as String,
              openingStock: _normalizedNumber(
                _form.control('openingStock').value as String?,
              ),
              minStockThreshold: _optionalNumber(
                _form.control('minStockThreshold').value as String?,
              ),
              description: _form.control('description').value as String?,
            ),
          );
    } else {
      _form.markAllAsTouched();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final loc = AppLocalizations.of(context)!;
    relocalizeIfNeeded(loc, () {
      _form.control('purchasePrice').setValidators([
        Validators.required,
        ReactiveValidators.amount(loc.purchasePrice, loc),
      ]);
      _form.control('salePrice').setValidators([
        Validators.required,
        ReactiveValidators.amount(loc.salePrice, loc),
      ]);
      _form.control('openingStock').setValidators([
        ReactiveValidators.amountOptional(loc.openingStock, loc),
      ]);
      _form.control('purchasePrice').updateValueAndValidity();
      _form.control('salePrice').updateValueAndValidity();
      _form.control('minStockThreshold').setValidators([
        ReactiveValidators.amountOptional(loc.minStockThresholdOptional, loc),
      ]);
      _form.control('openingStock').updateValueAndValidity();
      _form.control('minStockThreshold').updateValueAndValidity();
    });

    return Scaffold(
      appBar: AppBar(
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          loc.addStockItem,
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
      body: BlocConsumer<StockBloc, StockState>(
        listener: (context, state) {
          if (state is StockItemCreated) {
            setState(() => _isLoading = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(loc.stockItemCreatedSuccessfully),
                backgroundColor: AppTheme.successColor,
              ),
            );
            Navigator.of(context).pop(true);
          } else if (state is StockError) {
            setState(() => _isLoading = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: theme.colorScheme.error,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is StockLoading) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                setState(() => _isLoading = true);
              }
            });
          }
          return SingleChildScrollView(
            padding: AppSpacing.screen,
            child: ReactiveForm(
              formGroup: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ReactiveTextField(
                    formControlName: 'name',
                    decoration: InputDecoration(
                      labelText: loc.itemName,
                      hintText: loc.enterItemName,
                      prefixIcon: const Icon(Icons.inventory),
                    ),
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ReactiveTextField(
                          formControlName: 'purchasePrice',
                          decoration: InputDecoration(
                            labelText: loc.purchasePrice,
                            hintText: '0.00',
                            prefixIcon: const Icon(Icons.shopping_cart),
                          ),
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ReactiveTextField(
                          formControlName: 'salePrice',
                          decoration: InputDecoration(
                            labelText: loc.salePrice,
                            hintText: '0.00',
                            prefixIcon: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 12),
                              child: Text(
                                CurrencyUtils.getCurrentCurrency().symbol,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ),
                          ),
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ReactiveDropdownField<String>(
                          formControlName: 'unit',
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: loc.unit,
                            prefixIcon: const Icon(Icons.scale),
                          ),
                          items: [
                            DropdownMenuItem(
                                value: 'pcs', child: Text(loc.pieces)),
                            DropdownMenuItem(
                                value: 'kg', child: Text(loc.kilogram)),
                            DropdownMenuItem(
                                value: 'liter', child: Text(loc.liter)),
                            DropdownMenuItem(
                                value: 'meter', child: Text(loc.meter)),
                            DropdownMenuItem(
                                value: 'box', child: Text(loc.box)),
                            DropdownMenuItem(
                                value: 'pack', child: Text(loc.pack)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ReactiveTextField(
                          formControlName: 'openingStock',
                          decoration: InputDecoration(
                            labelText: loc.openingStock,
                            hintText: '0',
                            prefixIcon: const Icon(Icons.inventory_2),
                          ),
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ReactiveTextField(
                    formControlName: 'minStockThreshold',
                    decoration: InputDecoration(
                      labelText: loc.minStockThresholdOptional,
                      hintText: '0',
                      prefixIcon: const Icon(Icons.notifications_active),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 16),
                  ReactiveTextField(
                    formControlName: 'description',
                    decoration: InputDecoration(
                      labelText: loc.descriptionOptional,
                      hintText: loc.itemDescription,
                      prefixIcon: const Icon(Icons.description),
                    ),
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                  ),
                  const SizedBox(height: 24),
                  AppButton(
                    onPressed: _isLoading ? null : _handleSubmit,
                    label: loc.createItem,
                    icon: Icons.check,
                    isLoading: _isLoading,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
