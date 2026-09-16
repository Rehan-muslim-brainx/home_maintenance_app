import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/ui_constants.dart';
import '../../core/utils/currency_utils.dart';
import '../../models/asset.dart';
import '../../models/asset_category.dart';
import '../../models/asset_status.dart';
import '../../providers/assets_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../services/asset_photo_service.dart';
import '../../storage/storage_exception.dart';
import '../../widgets/common/app_snack_bar.dart';
import '../../widgets/common/form_sticky_actions.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/forms/app_date_field.dart';
import '../../widgets/forms/app_dropdown_field.dart';
import '../../widgets/forms/app_text_field.dart';
import '../../widgets/forms/asset_photo_field.dart';

/// Form screen to create or edit a home asset.
class AddAssetScreen extends StatefulWidget {
  const AddAssetScreen({super.key, this.asset});

  /// When non-null, the form runs in edit mode.
  final Asset? asset;

  bool get isEditing => asset != null;

  @override
  State<AddAssetScreen> createState() => _AddAssetScreenState();
}

class _AddAssetScreenState extends State<AddAssetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  final _serialController = TextEditingController();
  final _locationController = TextEditingController();
  final _priceController = TextEditingController();
  final _lifespanController = TextEditingController();
  final _notesController = TextEditingController();
  final _photoService = AssetPhotoService();

  String? _category;
  AssetStatus _status = AssetStatus.active;
  DateTime? _purchaseDate;
  DateTime? _warrantyStartDate;
  DateTime? _warrantyExpiryDate;
  String? _imagePath;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.asset;
    if (existing != null) {
      _nameController.text = existing.name;
      _brandController.text = existing.brand ?? '';
      _modelController.text = existing.model ?? '';
      _serialController.text = existing.serialNumber ?? '';
      _locationController.text = existing.location ?? '';
      _notesController.text = existing.notes ?? '';
      if (existing.purchasePrice != null) {
        _priceController.text = existing.purchasePrice!.toStringAsFixed(
          existing.purchasePrice! % 1 == 0 ? 0 : 2,
        );
      }
      if (existing.expectedLifespanYears != null) {
        _lifespanController.text = '${existing.expectedLifespanYears}';
      }
      _category = AssetCategory.normalize(existing.category);
      _status = existing.status;
      _purchaseDate = existing.purchaseDate;
      _warrantyStartDate = existing.warrantyStartDate;
      _warrantyExpiryDate = existing.warrantyExpiryDate;
      _imagePath = existing.imagePath;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _modelController.dispose();
    _serialController.dispose();
    _locationController.dispose();
    _priceController.dispose();
    _lifespanController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _submitted = true);

    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;

    FocusScope.of(context).unfocus();

    final assetsProvider = context.read<AssetsProvider>();
    final dashboard = context.read<DashboardProvider>();
    final navigator = Navigator.of(context);

    try {
      String? persistedPhoto = _imagePath;
      if (_imagePath != null) {
        persistedPhoto = await _photoService.persistPhoto(_imagePath!);
      }

      final purchasePrice = CurrencyUtils.parse(_priceController.text);
      final lifespanYears = int.tryParse(_lifespanController.text.trim());

      final Asset? asset;
      if (widget.isEditing) {
        asset = await assetsProvider.updateAsset(
          Asset(
            id: widget.asset!.id,
            name: _nameController.text.trim(),
            category: _category!,
            brand: _optionalText(_brandController),
            model: _optionalText(_modelController),
            serialNumber: _optionalText(_serialController),
            location: _optionalText(_locationController),
            purchaseDate: _purchaseDate,
            purchasePrice: purchasePrice,
            warrantyStartDate: _warrantyStartDate,
            warrantyExpiryDate: _warrantyExpiryDate,
            warrantyProvider: widget.asset!.warrantyProvider,
            warrantyNotes: widget.asset!.warrantyNotes,
            expectedLifespanYears: lifespanYears,
            imagePath: persistedPhoto,
            notes: _optionalText(_notesController),
            status: _status,
            createdAt: widget.asset!.createdAt,
          ),
        );
      } else {
        asset = await assetsProvider.addAsset(
          name: _nameController.text,
          category: _category!,
          brand: _optionalText(_brandController),
          model: _optionalText(_modelController),
          serialNumber: _optionalText(_serialController),
          location: _optionalText(_locationController),
          purchaseDate: _purchaseDate,
          purchasePrice: purchasePrice,
          warrantyStartDate: _warrantyStartDate,
          warrantyExpiryDate: _warrantyExpiryDate,
          expectedLifespanYears: lifespanYears,
          imagePath: persistedPhoto,
          notes: _optionalText(_notesController),
          status: _status,
        );
      }

      if (!mounted) return;

      if (asset == null) {
        AppSnackBar.show(
          context,
          assetsProvider.errorMessage ??
              (widget.isEditing
                  ? 'Could not update asset. Try again.'
                  : 'Could not save asset. Try again.'),
          isError: true,
        );
        return;
      }

      await dashboard.load(showLoading: false);
      if (!mounted) return;
      navigator.pop(asset);
    } on StorageException catch (error) {
      if (!mounted) return;
      AppSnackBar.show(context, error.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.show(context, 'Could not save asset photo.', isError: true);
    }
  }

  String? _optionalText(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : text;
  }

  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Asset name cannot be empty';
    }
    return null;
  }

  String? _validateCategory(String? value) {
    if (value == null || value.isEmpty) {
      return 'Category must be selected';
    }
    return null;
  }

  String? _validateStatus(String? value) {
    if (value == null || value.isEmpty) {
      return 'Status must be selected';
    }
    return null;
  }

  String? _validatePrice(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final parsed = CurrencyUtils.parse(value);
    if (parsed == null) return 'Enter a valid price';
    if (parsed < 0) return 'Price cannot be negative';
    return null;
  }

  String? _validateLifespan(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final years = int.tryParse(value.trim());
    if (years == null) return 'Enter whole years';
    if (years < 1 || years > 100) return 'Use a value between 1 and 100';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = context.watch<AssetsProvider>().isSaving;
    final title = widget.isEditing ? 'Edit asset' : 'Add asset';
    final actionLabel = widget.isEditing ? 'Save changes' : 'Add asset';

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: Text(title),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          autovalidateMode: _submitted
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => FocusScope.of(context).unfocus(),
                  behavior: HitTestBehavior.translucent,
                  child: ListView(
                    padding: const EdgeInsets.all(UiConstants.screenPadding),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    children: [
                      AssetPhotoField(
                        imagePath: _imagePath,
                        onChanged: (path) => setState(() => _imagePath = path),
                      ),
                      const SizedBox(height: UiConstants.sectionGap),
                      const SectionHeader(title: 'Required'),
                      const SizedBox(height: UiConstants.itemGap),
                      AppTextField(
                        controller: _nameController,
                        label: 'Asset Name *',
                        hint: 'e.g. Refrigerator, Living Room AC',
                        prefixIcon: Icons.label_outline,
                        maxLength: AppConstants.maxNameLength,
                        textInputAction: TextInputAction.next,
                        validator: _validateName,
                        autofocus: !widget.isEditing,
                      ),
                      const SizedBox(height: UiConstants.itemGap),
                      AppDropdownField<String>(
                        label: 'Category *',
                        hint: 'Select a category',
                        prefixIcon: Icons.category_outlined,
                        value: _category,
                        items: AssetCategory.labels
                            .map(
                              (label) => DropdownMenuItem(
                                value: label,
                                child: Text(label),
                              ),
                            )
                            .toList(),
                        onChanged: (value) => setState(() => _category = value),
                        validator: _validateCategory,
                      ),
                      const SizedBox(height: UiConstants.itemGap),
                      AppDropdownField<String>(
                        label: 'Status *',
                        hint: 'Select status',
                        prefixIcon: Icons.flag_outlined,
                        value: _status.label,
                        items: AssetStatusX.labels
                            .map(
                              (label) => DropdownMenuItem(
                                value: label,
                                child: Text(label),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          final parsed = AssetStatusX.fromLabel(value ?? '');
                          if (parsed == null) return;
                          setState(() => _status = parsed);
                        },
                        validator: _validateStatus,
                      ),
                      const SizedBox(height: UiConstants.sectionGap),
                      const SectionHeader(title: 'Details'),
                      const SizedBox(height: UiConstants.itemGap),
                      AppTextField(
                        controller: _brandController,
                        label: 'Brand',
                        hint: 'e.g. Samsung, Carrier',
                        prefixIcon: Icons.business_outlined,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: UiConstants.itemGap),
                      AppTextField(
                        controller: _modelController,
                        label: 'Model',
                        hint: 'Model number',
                        prefixIcon: Icons.memory_outlined,
                        textCapitalization: TextCapitalization.characters,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: UiConstants.itemGap),
                      AppTextField(
                        controller: _serialController,
                        label: 'Serial Number',
                        hint: 'Manufacturer serial',
                        prefixIcon: Icons.qr_code_2_outlined,
                        textCapitalization: TextCapitalization.characters,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: UiConstants.itemGap),
                      AppTextField(
                        controller: _locationController,
                        label: 'Location',
                        hint: 'e.g. Kitchen, Living Room',
                        prefixIcon: Icons.place_outlined,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: UiConstants.sectionGap),
                      const SectionHeader(title: 'Purchase & Warranty'),
                      const SizedBox(height: UiConstants.itemGap),
                      AppDateField(
                        label: 'Purchase Date',
                        value: _purchaseDate,
                        lastDate: DateTime.now(),
                        onChanged: (date) =>
                            setState(() => _purchaseDate = date),
                      ),
                      const SizedBox(height: UiConstants.itemGap),
                      AppTextField(
                        controller: _priceController,
                        label: 'Purchase Price',
                        hint: '0.00',
                        prefixIcon: Icons.attach_money_rounded,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[0-9.]'),
                          ),
                        ],
                        textInputAction: TextInputAction.next,
                        validator: _validatePrice,
                      ),
                      const SizedBox(height: UiConstants.itemGap),
                      AppDateField(
                        label: 'Warranty Start / Purchase',
                        value: _warrantyStartDate,
                        lastDate: DateTime.now(),
                        onChanged: (date) =>
                            setState(() => _warrantyStartDate = date),
                      ),
                      const SizedBox(height: UiConstants.itemGap),
                      AppDateField(
                        label: 'Warranty Expiry',
                        value: _warrantyExpiryDate,
                        onChanged: (date) =>
                            setState(() => _warrantyExpiryDate = date),
                      ),
                      const SizedBox(height: UiConstants.itemGap),
                      AppTextField(
                        controller: _lifespanController,
                        label: 'Expected Lifespan (years)',
                        hint: 'e.g. 10',
                        prefixIcon: Icons.hourglass_bottom_outlined,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        textInputAction: TextInputAction.next,
                        validator: _validateLifespan,
                      ),
                      const SizedBox(height: UiConstants.sectionGap),
                      const SectionHeader(title: 'Notes'),
                      const SizedBox(height: UiConstants.itemGap),
                      AppTextField(
                        controller: _notesController,
                        label: 'Notes',
                        hint: 'Anything worth remembering',
                        prefixIcon: Icons.notes_outlined,
                        maxLines: 4,
                        maxLength: AppConstants.maxNotesLength,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) {
                          if (!isSaving) _save();
                        },
                      ),
                      SizedBox(
                        height: MediaQuery.viewInsetsOf(context).bottom + 24,
                      ),
                    ],
                  ),
                ),
              ),
              FormStickyActions(
                label: actionLabel,
                onPressed: _save,
                isBusy: isSaving,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
