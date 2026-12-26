import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:reactive_forms/reactive_forms.dart';
import '../../../shared/mixins/locale_aware_form_mixin.dart';
import '../../../shared/theme/app_spacing.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/utils/validators.dart' show ReactiveValidators;
import '../../../core/security/permission_service.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/localization/app_localizations.dart';
import '../bloc/stock_bloc.dart';
import '../bloc/stock_event.dart';
import '../bloc/stock_state.dart';
import '../../../shared/models/stock_item_model.dart';

/// Creates a stock item, or edits [item] when one is given.
class AddStockItemScreen extends StatefulWidget {
  const AddStockItemScreen({super.key, this.item});

  final StockItemModel? item;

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

  static const _units = ['pcs', 'kg', 'liter', 'meter', 'box', 'pack'];

  bool get _isEditing => widget.item != null;

  /// Whether this member sees real purchase prices. The server masks them
  /// as 0.00 otherwise, so an edit must not send that masked value back.
  bool _canSeeCost = true;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item != null) {
      _form.control('name').value = item.name;
      _form.control('purchasePrice').value = item.purchasePrice;
      _form.control('salePrice').value = item.salePrice;
      _form.control('unit').value =
          _units.contains(item.unit) ? item.unit : 'pcs';
      _form.control('minStockThreshold').value = item.minStockThreshold ?? '';
      _form.control('description').value = item.description;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final canSeeCost = PermissionService.canAccess(
      context,
      resource: 'purchase_price',
      action: 'view',
    );
    if (_isEditing && !canSeeCost && _canSeeCost) {
      _form.control('purchasePrice')
        ..clearValidators()
        ..updateValueAndValidity();
    }
    _canSeeCost = canSeeCost;
  }

  /// The trimmed value of [name] when it differs from [initial], else null.
  String? _changed(String name, String? initial) {
    final value = (_form.control(name).value as String?)?.trim() ?? '';
    return value == (initial?.trim() ?? '') ? null : value;
  }

  void _submitEdit(StockItemModel item) {
    final threshold = _changed('minStockThreshold', item.minStockThreshold);
    context.read<StockBloc>().add(
          UpdateStockItemEvent(
            itemId: item.id,
            name: _changed('name', item.name),
            purchasePrice: !_canSeeCost
                ? null
                : _changed('purchasePrice', item.purchasePrice),
            salePrice: _changed('salePrice', item.salePrice),
            unit: _changed('unit', item.unit),
            description: _changed('description', item.description),
            minStockThreshold:
                threshold == null || threshold.isEmpty ? null : threshold,
            clearMinStockThreshold: threshold != null && threshold.isEmpty,
          ),
        );
  }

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
      final item = widget.item;
      if (item != null) {
        _submitEdit(item);
        return;
      }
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
    final showCost = !_isEditing || _canSeeCost;
    relocalizeIfNeeded(loc, () {
      _form.control('purchasePrice').setValidators([
        if (showCost) ...[
          Validators.required,
          ReactiveValidators.amount(loc.purchasePrice, loc),
        ],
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
          _isEditing ? loc.editStockItem : loc.addStockItem,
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
          if (state is StockItemCreated || state is StockItemUpdated) {
            setState(() => _isLoading = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  state is StockItemUpdated
                      ? loc.stockItemUpdated
                      : loc.stockItemCreatedSuccessfully,
                ),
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
                      if (showCost) ...[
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
                      ],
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
                              value: _units[0],
                              child: Text(loc.pieces),
                            ),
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
                      // Quantity changes go through stock in and out so
                      // they stay in the item's history.
                      if (!_isEditing) ...[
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
                    ],
                  ),
                  if (_isEditing) ...[
                    const SizedBox(height: 8),
                    Text(
                      loc.stockQuantityEditHint,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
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
                    label: _isEditing ? loc.save : loc.createItem,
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
