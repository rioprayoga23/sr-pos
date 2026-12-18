import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:sr_pos/core/design_system/design_system.dart';
import 'package:sr_pos/features/sale/domain/models/catalog_ingredient.dart';
import 'package:sr_pos/features/sale/domain/models/sale_product.dart';
import 'package:sr_pos/features/sale/domain/services/catalog_ingredient_image_picker.dart';
import 'package:sr_pos/features/sale/presentation/view_models/sale_cubit.dart';
import 'package:sr_pos/features/sale/presentation/view_models/sale_ui_state.dart';
import 'package:sr_pos/features/sale/presentation/widgets/catalog_action_popup.dart';
import 'package:sr_pos/features/sale/presentation/widgets/catalog_ingredient_image_crop_dialog.dart';
import 'package:sr_pos/features/sale/presentation/widgets/sale_form_column.dart';

const _addCatalogProductDialogMaxWidth = SrSizing.size40 * 12;
const _addCatalogCategoryDialogMaxWidth = _addCatalogProductDialogMaxWidth;
// assumption: the period filter follows the intrinsic width of the category
// filter badge instead of reserving a fixed field width.
// assumption: the range picker is capped to a mobile-sized surface when the
// form is rendered on a wider screen.
const _salesDatePickerMaxWidth = SrSizing.size80 * 5;
const _salesDatePickerMaxHeight = SrSizing.size80 * 8;
// assumption: the menu needs one compact control width plus enough room for
// the longest Indonesian period label without truncating it.
const _salesPeriodMenuWidth = SrSizing.size80 * 2 + SrSpacing.space16;

enum _CatalogProductDialogOutcome { saved, deleted }

Future<void> showAddCatalogProductDialog({
  required BuildContext context,
  required SaleCubit cubit,
  required TextEditingController searchController,
  required List<CatalogIngredient> ingredients,
  required CatalogIngredientImagePicker? imagePicker,
  required VoidCallback onCreateIngredient,
}) => _showCatalogProductDialog(
  context: context,
  cubit: cubit,
  searchController: searchController,
  ingredients: ingredients,
  imagePicker: imagePicker,
  onCreateIngredient: onCreateIngredient,
);

Future<void> showEditCatalogProductDialog({
  required BuildContext context,
  required SaleCubit cubit,
  required TextEditingController searchController,
  required SaleProductViewData product,
  required CatalogIngredientImagePicker? imagePicker,
  required VoidCallback onCreateIngredient,
}) => _showCatalogProductDialog(
  context: context,
  cubit: cubit,
  searchController: searchController,
  ingredients: cubit.catalogIngredients,
  imagePicker: imagePicker,
  onCreateIngredient: onCreateIngredient,
  initialProduct: SaleProduct(
    id: product.id,
    name: product.name,
    category: product.category,
    priceInRupiah: product.priceInRupiah,
    isPopular: product.isPopular,
    monthlyOperationalServingTarget: product.monthlyOperationalServingTarget,
    recipe: product.recipe,
    operationalCosts: product.operationalCosts,
  ),
);

Future<void> _showCatalogProductDialog({
  required BuildContext context,
  required SaleCubit cubit,
  required TextEditingController searchController,
  required List<CatalogIngredient> ingredients,
  required CatalogIngredientImagePicker? imagePicker,
  required VoidCallback onCreateIngredient,
  SaleProduct? initialProduct,
}) async {
  final isEditing = initialProduct != null;
  final formKey = GlobalKey<_CatalogProductFormState>();
  final outcome = await showSrDialog<_CatalogProductDialogOutcome>(
    context: context,
    barrierDismissible: true,
    barrierLabel: isEditing ? 'Tutup form edit menu' : 'Tutup form tambah menu',
    dialog: SrDialog(
      title: isEditing ? 'Informasi Menu' : 'Tambah menu',
      semanticLabel: isEditing ? 'Informasi menu' : 'Form tambah menu',
      compact: true,
      maxWidth: _addCatalogProductDialogMaxWidth,
      onClose: () => closeSrDialog<void>(context),
      actions: [
        SrDialogAction(
          label: 'Simpan',
          onPressed: () {
            final product = formKey.currentState?.validateAndRead();
            if (product == null) return;
            final didSave = initialProduct == null
                ? cubit.addCatalogProduct(product)
                : cubit.updateCatalogProduct(initialProduct.id, product);
            if (!didSave) return;
            closeSrDialog<_CatalogProductDialogOutcome>(
              context,
              _CatalogProductDialogOutcome.saved,
            );
          },
        ),
      ],
      children: [
        _CatalogProductForm(
          key: formKey,
          cubit: cubit,
          searchController: searchController,
          imagePicker: imagePicker,
          ingredients: ingredients,
          onCreateIngredient: onCreateIngredient,
          initialProduct: initialProduct,
        ),
      ],
    ),
  );

  if (!context.mounted) return;
  if (outcome == _CatalogProductDialogOutcome.deleted) {
    showSrToast(
      context: context,
      message: '${initialProduct!.name} berhasil dihapus.',
      tone: SrFeedbackTone.success,
      leading: const SrIcon(Icons.check_circle_outline_rounded),
    );
    return;
  }
  if (outcome != _CatalogProductDialogOutcome.saved) return;

  searchController.clear();
  cubit.updateQuery('');
  cubit.selectCategory(SaleCategoryFilter.all);
  cubit.setRecommendedOnly(false);
  showSrToast(
    context: context,
    message: isEditing
        ? 'Menu berhasil diperbarui.'
        : 'Menu berhasil ditambahkan.',
    tone: SrFeedbackTone.success,
    leading: const SrIcon(Icons.check_circle_outline_rounded),
  );
}

class _CatalogProductForm extends StatefulWidget {
  const _CatalogProductForm({
    required this.cubit,
    required this.searchController,
    required this.imagePicker,
    required this.ingredients,
    required this.onCreateIngredient,
    this.initialProduct,
    super.key,
  });

  final SaleCubit cubit;
  final TextEditingController searchController;
  final CatalogIngredientImagePicker? imagePicker;
  final List<CatalogIngredient> ingredients;
  final VoidCallback onCreateIngredient;
  final SaleProduct? initialProduct;

  @override
  State<_CatalogProductForm> createState() => _CatalogProductFormState();
}

class _CatalogProductFormState extends State<_CatalogProductForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _sellingPriceController = TextEditingController();
  final _monthlyServingTargetController = TextEditingController();
  final _categories = <String>['Kopi', 'Non-Kopi', 'Tea'];
  String? _selectedCategory;
  final _recipeIngredients = <_CatalogRecipeIngredient>[];
  final _operationalCosts = <SaleProductOperationalCost>[];
  Uint8List? _thumbnailBytes;
  var _isImageFlowActive = false;
  var _isPreparingImage = false;
  var _imageSelectionRequest = 0;
  var _hasValidated = false;
  var _isRecipeExpanded = true;
  var _isOperationalExpanded = true;
  var _includeOperationalCost = false;
  var _isRecommended = false;

  @override
  void initState() {
    super.initState();
    final product = widget.initialProduct;
    if (product == null) return;

    _nameController.text = product.name;
    _isRecommended = product.isPopular;
    _sellingPriceController.text =
        SrThousandsSeparatorInputFormatter.formatValue(
          product.priceInRupiah,
          allowDecimal: false,
        );
    _operationalCosts.addAll(product.operationalCosts);
    _includeOperationalCost = _operationalCosts.isNotEmpty;
    if (product.monthlyOperationalServingTarget > 0) {
      _monthlyServingTargetController.text =
          SrThousandsSeparatorInputFormatter.formatValue(
            product.monthlyOperationalServingTarget,
            allowDecimal: false,
          );
    }
    _selectedCategory = switch (product.category) {
      SaleProductCategory.coffee => 'Kopi',
      SaleProductCategory.nonCoffee => 'Non-Kopi',
      SaleProductCategory.snack => 'Tea',
    };
    for (final recipeIngredient in product.recipe) {
      CatalogIngredient? ingredient;
      for (final candidate in widget.ingredients) {
        if (candidate.name.trim().toLowerCase() ==
            recipeIngredient.ingredientName.trim().toLowerCase()) {
          ingredient = candidate;
          break;
        }
      }
      if (ingredient == null) continue;
      _recipeIngredients.add(
        _CatalogRecipeIngredient(
          ingredient: ingredient,
          quantity: recipeIngredient.quantity,
        ),
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _sellingPriceController.dispose();
    _monthlyServingTargetController.dispose();
    super.dispose();
  }

  Future<void> _confirmDeleteProduct() async {
    final product = widget.initialProduct;
    if (product == null) return;

    final confirmed = await showSrDeleteConfirmationDialog(
      context: context,
      barrierLabel: 'Tutup konfirmasi hapus menu',
      title: 'Hapus menu?',
      message: 'Hapus ${product.name} dari daftar menu?',
      semanticLabel: 'Konfirmasi hapus menu ${product.name}',
    );
    if (confirmed != true || !mounted) return;

    final didDelete = widget.cubit.deleteCatalogProduct(product.id);
    if (!didDelete) return;

    closeSrDialog<_CatalogProductDialogOutcome>(
      context,
      _CatalogProductDialogOutcome.deleted,
    );
  }

  SaleProduct? validateAndRead() {
    setState(() => _hasValidated = true);
    final fieldsAreValid = _formKey.currentState?.validate() ?? false;
    if (_selectedCategory == null) {
      return null;
    }
    if (!fieldsAreValid) return null;

    final sellingPrice = SrThousandsSeparatorInputFormatter.parseDecimal(
      _sellingPriceController.text,
    );
    if (sellingPrice == null || !sellingPrice.isFinite || sellingPrice <= 0) {
      return null;
    }

    if (_includeOperationalCost && _operationalCosts.isEmpty) {
      showSrToast(
        context: context,
        message: 'Tambahkan setidaknya satu biaya operasional.',
        tone: SrFeedbackTone.error,
        leading: const SrIcon(Icons.error_outline_rounded),
      );
      return null;
    }

    if (_includeOperationalCost && _monthlyOperationalServingTarget <= 0) {
      showSrToast(
        context: context,
        message: 'Masukkan estimasi porsi terjual per bulan.',
        tone: SrFeedbackTone.error,
        leading: const SrIcon(Icons.error_outline_rounded),
      );
      return null;
    }

    final name = _nameController.text.trim();
    if (widget.cubit.hasCatalogProduct(
      name,
      excludingId: widget.initialProduct?.id,
    )) {
      showSrToast(
        context: context,
        message: 'Menu ini sudah terdaftar.',
        tone: SrFeedbackTone.error,
        leading: const SrIcon(Icons.error_outline_rounded),
      );
      return null;
    }

    return SaleProduct(
      id:
          widget.initialProduct?.id ??
          name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-'),
      name: name,
      category: switch (_selectedCategory) {
        'Non-Kopi' => SaleProductCategory.nonCoffee,
        'Tea' => SaleProductCategory.nonCoffee,
        _ => SaleProductCategory.coffee,
      },
      priceInRupiah: sellingPrice.round(),
      isPopular: _isRecommended,
      recipe: [
        for (final entry in _recipeIngredients)
          SaleProductRecipeIngredient(
            ingredientName: entry.ingredient.name,
            quantity: entry.quantity,
            unit: entry.ingredient.unit,
            packagePurchasePriceInRupiah:
                entry.ingredient.packagePurchasePriceInRupiah,
            packageSizeLabel: entry.ingredient.packageSizeLabel,
            costInRupiah: entry.costInRupiah,
          ),
      ],
      monthlyOperationalServingTarget: _includeOperationalCost
          ? _monthlyOperationalServingTarget
          : 0,
      operationalCosts: _includeOperationalCost ? _operationalCosts : const [],
    );
  }

  Future<void> _pickThumbnail() async {
    final imagePicker = widget.imagePicker;
    if (imagePicker == null || _isImageFlowActive) return;

    final request = ++_imageSelectionRequest;
    _isImageFlowActive = true;
    try {
      final imageBytes = await imagePicker.pickImage();
      if (!mounted || request != _imageSelectionRequest || imageBytes == null) {
        return;
      }
      setState(() => _isPreparingImage = true);
      await WidgetsBinding.instance.endOfFrame;
      await Future<void>.delayed(Duration.zero);
      if (!mounted || request != _imageSelectionRequest) return;

      final croppedImageBytes = await showCatalogIngredientImageCropDialog(
        context: context,
        imageBytes: imageBytes,
        itemLabel: 'menu',
      );
      if (!mounted ||
          request != _imageSelectionRequest ||
          croppedImageBytes == null) {
        return;
      }
      setState(() => _thumbnailBytes = croppedImageBytes);
    } on Exception {
      if (!mounted || request != _imageSelectionRequest) return;
      showSrToast(
        context: context,
        message: 'Thumbnail tidak dapat dibuka. Coba pilih gambar lain.',
        tone: SrFeedbackTone.error,
        leading: const SrIcon(Icons.error_outline_rounded),
      );
    } finally {
      if (mounted && request == _imageSelectionRequest) {
        setState(() {
          _isImageFlowActive = false;
          _isPreparingImage = false;
        });
      }
    }
  }

  Future<void> _addCategory() async {
    final category = await _showAddCatalogCategoryDialog(
      context: context,
      existingCategories: _categories,
    );
    if (!mounted || category == null) return;

    setState(() {
      _categories.add(category);
      _selectedCategory = category;
    });
  }

  Future<void> _addRecipeIngredient() async {
    final selectedIngredientNames = _recipeIngredients
        .map((entry) => entry.ingredient.name)
        .toSet();
    final recipeIngredient = await _showAddRecipeIngredientDialog(
      context: context,
      ingredients: widget.cubit.catalogIngredients,
      selectedIngredientNames: selectedIngredientNames,
      onAddNewIngredient: () async {
        widget.onCreateIngredient();
        closeAllSrDialogs(context);
        return widget.cubit.catalogIngredients;
      },
    );
    if (!mounted || recipeIngredient == null) return;

    setState(() => _recipeIngredients.add(recipeIngredient));
  }

  Future<void> _editRecipeIngredient(int index) async {
    final entry = _recipeIngredients[index];
    final selectedIngredientNames = _recipeIngredients
        .asMap()
        .entries
        .where((item) => item.key != index)
        .map((item) => item.value.ingredient.name)
        .toSet();
    final updatedEntry = await _showAddRecipeIngredientDialog(
      context: context,
      ingredients: widget.cubit.catalogIngredients,
      selectedIngredientNames: selectedIngredientNames,
      initialIngredient: entry.ingredient,
      initialQuantity: entry.quantity,
      title: 'Edit takaran resep',
      onAddNewIngredient: () async {
        widget.onCreateIngredient();
        closeAllSrDialogs(context);
        return widget.cubit.catalogIngredients;
      },
    );
    if (!mounted || updatedEntry == null) return;
    setState(() => _recipeIngredients[index] = updatedEntry);
  }

  void _removeRecipeIngredient(int index) {
    setState(() => _recipeIngredients.removeAt(index));
  }

  Future<void> _addOperationalCost() async {
    final cost = await _showOperationalCostDialog(context: context);
    if (!mounted || cost == null) return;
    setState(() => _operationalCosts.add(cost));
  }

  Future<void> _editOperationalCost(int index) async {
    final updatedCost = await _showOperationalCostDialog(
      context: context,
      initialCost: _operationalCosts[index],
      title: 'Edit biaya operasional',
    );
    if (!mounted || updatedCost == null) return;
    setState(() => _operationalCosts[index] = updatedCost);
  }

  void _removeOperationalCost(int index) {
    setState(() => _operationalCosts.removeAt(index));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final availableServingCount = _availableServingCount;
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SaleFormColumn(
            includeLeadingGap: true,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(SrRadii.medium),
                child: Stack(
                  children: [
                    SrFilePicker(
                      key: const ValueKey('catalog-product-thumbnail-upload'),
                      onPressed:
                          widget.imagePicker == null || _isImageFlowActive
                          ? null
                          : _pickThumbnail,
                      image: switch (_thumbnailBytes) {
                        final imageBytes? => MemoryImage(imageBytes),
                        null => null,
                      },
                      title: 'Thumbnail',
                      supportingText: 'Pilih gambar dari galeri',
                      replacementText: 'Ketuk untuk mengganti thumbnail',
                      icon: Icons.photo_camera_rounded,
                      semanticLabel: _thumbnailBytes == null
                          ? 'Pilih thumbnail menu'
                          : 'Ganti thumbnail menu',
                    ),
                    if (_isPreparingImage)
                      Positioned.fill(
                        child: ColoredBox(
                          color: Theme.of(context).colorScheme.surface,
                          child: Center(
                            child: Semantics(
                              liveRegion: true,
                              child: Text(
                                'Loading...',
                                style: SrTypography.bodySmall.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SrTextField(
                key: const ValueKey('catalog-product-name'),
                controller: _nameController,
                labelText: 'Nama',
                isRequired: true,
                hintText: 'Contoh: Kopi Susu Gula Aren',
                semanticLabel: 'Nama menu',
                size: SrComponentSize.small,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                validator: (value) => value?.trim().isNotEmpty == true
                    ? null
                    : 'Nama menu wajib diisi.',
              ),
            ],
          ),
          // Category has a plain label and chips, so compact spacing keeps its
          // visual field boundaries aligned with the core input fields.
          SaleFormColumn(
            gap: SrSpacing.space8,
            includeLeadingGap: true,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Kategori',
                    style: SrTypography.actionMedium.copyWith(
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: SrSpacing.space8),
                  Wrap(
                    spacing: SrSpacing.space8,
                    runSpacing: SrSpacing.none,
                    children: [
                      for (final category in _categories)
                        SrFilter(
                          label: category,
                          selected: _selectedCategory == category,
                          semanticLabel: 'Pilih kategori $category',
                          onSelected: (_) {
                            setState(() => _selectedCategory = category);
                          },
                        ),
                      SrFilter(
                        label: '+ Tambah',
                        selected: false,
                        semanticLabel: 'Tambah kategori',
                        onSelected: (_) => unawaited(_addCategory()),
                      ),
                    ],
                  ),
                  if (_hasValidated && _selectedCategory == null) ...[
                    const SizedBox(height: SrSpacing.space4),
                    Text(
                      'Pilih setidaknya satu kategori.',
                      style: SrTypography.bodyExtraSmall.copyWith(
                        color: colors.error,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          SaleFormColumn(
            gap: SrSpacing.space8,
            includeLeadingGap: true,
            children: [
              if (_recipeIngredients.isNotEmpty) ...[
                SrAccordion(
                  title: 'Resep',
                  subtitleWidget: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${_recipeIngredients.length}',
                          style: SrTypography.actionMedium.copyWith(
                            color: colors.primary,
                          ),
                        ),
                        const TextSpan(text: ' bahan'),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SrTypography.bodySmall.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  leading: const SrIcon(
                    Icons.receipt_long_outlined,
                    size: SrIconSize.small,
                  ),
                  size: SrComponentSize.small,
                  expanded: _isRecipeExpanded,
                  onExpansionChanged: (expanded) =>
                      setState(() => _isRecipeExpanded = expanded),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (index, entry)
                          in _recipeIngredients.indexed) ...[
                        _CatalogRecipeIngredientActionRow(
                          entry: entry,
                          onEdit: () => unawaited(_editRecipeIngredient(index)),
                          onDelete: () => _removeRecipeIngredient(index),
                        ),
                        if (index < _recipeIngredients.length - 1)
                          const SrDivider(),
                      ],
                      const SrDivider(),
                      SaleFormColumn(
                        children: [
                          Column(
                            children: [
                              SrListItem(
                                title: 'Total harga bahan',
                                leading: SrIcon(
                                  Icons.account_balance_wallet_outlined,
                                  size: SrIconSize.small,
                                  color: colors.primary,
                                ),
                                trailing: Text(
                                  SaleCubit.formatRupiah(
                                    _recipeTotalCostInRupiah,
                                  ),
                                  style: SrTypography.actionMedium.copyWith(
                                    color: colors.primary,
                                  ),
                                ),
                                size: SrComponentSize.small,
                                density: SrListItemDensity.compact,
                                semanticLabel:
                                    'Total harga bahan per porsi '
                                    '${SaleCubit.formatRupiah(_recipeTotalCostInRupiah)}',
                              ),
                              const SrDivider(),
                              SrListItem(
                                title: 'Bahan cukup untuk',
                                leading: SrIcon(
                                  Icons.inventory_2_outlined,
                                  size: SrIconSize.small,
                                  color: colors.primary,
                                ),
                                trailing: Text(
                                  '$availableServingCount porsi',
                                  style: SrTypography.actionMedium.copyWith(
                                    color: colors.primary,
                                  ),
                                ),
                                size: SrComponentSize.small,
                                density: SrListItemDensity.compact,
                                semanticLabel:
                                    'Bahan cukup untuk '
                                    '$availableServingCount porsi',
                              ),
                            ],
                          ),
                          SrButton(
                            label: 'Tambah bahan baku',
                            leadingIcon: const SrIcon(Icons.add_rounded),
                            variant: SrButtonVariant.secondary,
                            size: SrComponentSize.small,
                            expand: true,
                            semanticLabel: 'Tambah bahan baku ke resep',
                            onPressed: () => unawaited(_addRecipeIngredient()),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ] else
                SrButton(
                  label: 'Tambah Resep',
                  leadingIcon: const SrIcon(Icons.add_rounded),
                  variant: SrButtonVariant.secondary,
                  size: SrComponentSize.small,
                  expand: true,
                  semanticLabel: 'Tambah resep menu',
                  onPressed: () => unawaited(_addRecipeIngredient()),
                ),
            ],
          ),
          SaleFormColumn(
            includeLeadingGap: true,
            children: [
              SrTextField(
                key: const ValueKey('catalog-product-selling-price'),
                controller: _sellingPriceController,
                labelText: 'Harga Jual (Rp)',
                isRequired: true,
                hintText: 'Masukkan Harga Jual Menu',
                semanticLabel: 'Harga Jual',
                size: SrComponentSize.small,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() {}),
                inputFormatters: const [
                  SrThousandsSeparatorInputFormatter(allowDecimal: false),
                ],
                validator: (value) {
                  final price = SrThousandsSeparatorInputFormatter.parseDecimal(
                    value ?? '',
                  );
                  return price == null || !price.isFinite || price <= 0
                      ? 'Harga Jual Wajib Lebih Dari Nol.'
                      : null;
                },
              ),
              SaleFormColumn(
                gap: SrSpacing.space8,
                children: [
                  SrToggle(
                    value: _isRecommended,
                    label: 'Rekomendasi',
                    semanticLabel: 'Tandai menu sebagai rekomendasi',
                    onChanged: (value) => setState(() {
                      _isRecommended = value;
                    }),
                  ),
                  SrToggle(
                    value: _includeOperationalCost,
                    label: 'Gunakan HPP operasional',
                    semanticLabel: 'Aktifkan HPP operasional menu',
                    onChanged: (value) => setState(() {
                      _includeOperationalCost = value;
                      if (value) _isOperationalExpanded = true;
                    }),
                  ),
                  if (_includeOperationalCost)
                    _CatalogOperationalCostAccordion(
                      costs: _operationalCosts,
                      monthlyServingTargetController:
                          _monthlyServingTargetController,
                      monthlyServingTarget: _monthlyOperationalServingTarget,
                      operationalCostInRupiah: _operationalCostInRupiah,
                      totalMonthlyCostInRupiah: _totalMonthlyOperationalCost,
                      expanded: _isOperationalExpanded,
                      hasValidated: _hasValidated,
                      onExpansionChanged: (expanded) =>
                          setState(() => _isOperationalExpanded = expanded),
                      onMonthlyServingTargetChanged: () => setState(() {}),
                      onAdd: () => unawaited(_addOperationalCost()),
                      onEdit: (index) => unawaited(_editOperationalCost(index)),
                      onDelete: _removeOperationalCost,
                    ),
                ],
              ),
              _CatalogProductSummary(
                ingredientCostInRupiah: _recipeTotalCostInRupiah,
                operationalCostInRupiah: _operationalCostInRupiah,
                sellingPriceInRupiah: _sellingPriceInRupiah,
              ),
              StreamBuilder<SaleUiState>(
                stream: widget.cubit.stream,
                initialData: widget.cubit.state,
                builder: (context, snapshot) {
                  final saleState = snapshot.data ?? widget.cubit.state;
                  final productId = widget.initialProduct?.id;
                  return _CatalogProductSalesSummary(
                    isProductSaved: productId != null,
                    period: saleState.salesPeriod,
                    rangeStartDate: saleState.salesRangeStartDate,
                    rangeEndDate: saleState.salesRangeEndDate,
                    customStartDate: saleState.customSalesStartDate,
                    customEndDate: saleState.customSalesEndDate,
                    summary: productId == null
                        ? null
                        : saleState.productSalesSummaries[productId],
                    onPeriodChanged: widget.cubit.selectSalesPeriod,
                    onDateRangeChanged: widget.cubit.setCustomSalesDateRange,
                  );
                },
              ),
            ],
          ),
          if (widget.initialProduct != null)
            SaleFormColumn(
              includeLeadingGap: true,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SrIconButton(
                  icon: Icons.delete_outline_rounded,
                  semanticLabel: 'Hapus menu ${widget.initialProduct!.name}',
                  variant: SrIconButtonVariant.destructive,
                  onPressed: () => unawaited(_confirmDeleteProduct()),
                ),
              ],
            ),
        ],
      ),
    );
  }

  int get _recipeTotalCostInRupiah =>
      _recipeIngredients.fold(0, (total, entry) => total + entry.costInRupiah);

  int get _availableServingCount {
    if (_recipeIngredients.isEmpty) return 0;

    var availableServingCount = _recipeIngredients.first.availableServingCount;
    for (final entry in _recipeIngredients.skip(1)) {
      if (entry.availableServingCount < availableServingCount) {
        availableServingCount = entry.availableServingCount;
      }
    }
    return availableServingCount;
  }

  int get _sellingPriceInRupiah =>
      SrThousandsSeparatorInputFormatter.parseInteger(
        _sellingPriceController.text,
      ) ??
      0;

  int get _operationalCostInRupiah => _includeOperationalCost
      ? calculateOperationalCostPerServing(
          monthlyCostInRupiah: _totalMonthlyOperationalCost,
          monthlyServingTarget: _monthlyOperationalServingTarget,
        )
      : 0;

  int get _totalMonthlyOperationalCost => _operationalCosts.fold(
    0,
    (total, cost) => total + cost.monthlyCostInRupiah,
  );

  int get _monthlyOperationalServingTarget =>
      SrThousandsSeparatorInputFormatter.parseInteger(
        _monthlyServingTargetController.text,
      ) ??
      0;
}

class _CatalogProductSalesSummary extends StatelessWidget {
  const _CatalogProductSalesSummary({
    required this.isProductSaved,
    required this.period,
    required this.rangeStartDate,
    required this.rangeEndDate,
    required this.customStartDate,
    required this.customEndDate,
    required this.summary,
    required this.onPeriodChanged,
    required this.onDateRangeChanged,
  });

  final bool isProductSaved;
  final SaleSalesPeriod period;
  final DateTime rangeStartDate;
  final DateTime rangeEndDate;
  final DateTime customStartDate;
  final DateTime customEndDate;
  final SaleProductSalesSummaryViewData? summary;
  final ValueChanged<SaleSalesPeriod?> onPeriodChanged;
  final void Function({required DateTime startDate, required DateTime endDate})
  onDateRangeChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final statusColors = context.srStatusColors;
    final sales =
        summary ??
        const SaleProductSalesSummaryViewData(
          transactionCount: 0,
          itemCount: 0,
          grossRevenueInRupiah: 0,
          discountInRupiah: 0,
          netSalesInRupiah: 0,
          costOfGoodsInRupiah: 0,
          taxInRupiah: 0,
        );
    final noSalesForPeriod = switch (summary) {
      null => true,
      final productSummary => productSummary.itemCount == 0,
    };
    final profitColor = sales.grossProfitInRupiah < 0
        ? colors.error
        : statusColors.success;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SrCard(
          title: '',
          semanticLabel: 'Ringkasan penjualan menu',
          metadata: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            SrIcon(
                              Icons.bar_chart_rounded,
                              size: SrIconSize.small,
                              color: colors.primary,
                            ),
                            const SizedBox(width: SrSpacing.space8),
                            Text(
                              'Penjualan',
                              style: SrTypography.actionMedium.copyWith(
                                color: colors.onSurface,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${_formatSalesDate(rangeStartDate)} – '
                          '${_formatSalesDate(rangeEndDate)}',
                          style: SrTypography.bodySmall.copyWith(
                            color: colors.onSurfaceVariant,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: SrSpacing.space12),
                  IntrinsicWidth(
                    child: SrDropdown<SaleSalesPeriod>(
                      items: [
                        for (final option in SaleSalesPeriod.values)
                          SrDropdownItem(value: option, label: option.label),
                      ],
                      value: period,
                      semanticLabel: 'Filter periode penjualan',
                      prefixIcon: const SrIcon(
                        Icons.calendar_month_outlined,
                        size: SrIconSize.small,
                      ),
                      size: SrComponentSize.small,
                      compact: true,
                      menuWidth: _salesPeriodMenuWidth,
                      onChanged: (selectedPeriod) =>
                          _handlePeriodChanged(context, selectedPeriod),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: SrSpacing.space16),
              if (noSalesForPeriod)
                _SalesEmptyState(
                  message: 'Belum ada penjualan',
                  supportingMessage: isProductSaved
                      ? 'Belum ada transaksi menu ini pada periode terpilih.'
                      : 'Simpan menu untuk melihat penjualan dari kasir.',
                  semanticLabel: isProductSaved
                      ? 'Belum ada penjualan menu ini pada periode terpilih'
                      : 'Simpan menu untuk melihat penjualan dari kasir',
                )
              else ...[
                SaleFormColumn(
                  gap: SrSpacing.space8,
                  children: [
                    _SaleSummaryMetricRow(
                      label: 'Pendapatan',
                      value: SaleCubit.formatRupiah(sales.grossRevenueInRupiah),
                    ),
                    _SaleSummaryMetricRow(
                      label: 'Diskon',
                      value:
                          '− ${SaleCubit.formatRupiah(sales.discountInRupiah)}',
                    ),
                    _SaleSummaryMetricRow(
                      label: 'Penjualan bersih',
                      value: SaleCubit.formatRupiah(sales.netSalesInRupiah),
                    ),
                    _SaleSummaryMetricRow(
                      label: 'HPP',
                      value:
                          '− ${SaleCubit.formatRupiah(sales.costOfGoodsInRupiah)}',
                    ),
                  ],
                ),
                const SizedBox(height: SrSpacing.space12),
                const SrDivider(),
                const SizedBox(height: SrSpacing.space12),
                _SaleSummaryMetricRow(
                  label: 'Laba kotor',
                  value:
                      '${SaleCubit.formatRupiah(sales.grossProfitInRupiah)} · '
                      '${sales.grossMarginPercentage}%',
                  color: profitColor,
                  emphasized: true,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _handlePeriodChanged(
    BuildContext context,
    SaleSalesPeriod? selectedPeriod,
  ) async {
    if (selectedPeriod == null) return;
    if (selectedPeriod != SaleSalesPeriod.custom) {
      onPeriodChanged(selectedPeriod);
      return;
    }

    final firstDate = DateTime(2020);
    final today = DateUtils.dateOnly(DateTime.now());
    final initialStart = customStartDate.isBefore(firstDate)
        ? firstDate
        : customStartDate.isAfter(today)
        ? today
        : customStartDate;
    final initialEnd = customEndDate.isBefore(initialStart)
        ? initialStart
        : customEndDate.isBefore(firstDate)
        ? firstDate
        : customEndDate.isAfter(today)
        ? today
        : customEndDate;
    final mediaQuery = MediaQuery.of(context);
    final availableWidth = math.max(
      0.0,
      mediaQuery.size.width - (SrSpacing.space16 * 2),
    );
    final availableHeight = math.max(
      0.0,
      mediaQuery.size.height - (SrSpacing.space24 * 2),
    );
    final pickerWidth = math.min(_salesDatePickerMaxWidth, availableWidth);
    final pickerHeight = math.min(_salesDatePickerMaxHeight, availableHeight);
    final selectedRange = await showDialog<DateTimeRange>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        final dialogMediaQuery = MediaQuery.of(dialogContext);
        final theme = Theme.of(dialogContext);
        return MediaQuery(
          data: dialogMediaQuery.copyWith(
            size: Size(pickerWidth, pickerHeight),
          ),
          child: Theme(
            data: theme.copyWith(
              datePickerTheme: theme.datePickerTheme.copyWith(
                headerHeadlineStyle: SrTypography.heading2.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
            child: DateRangePickerDialog(
              firstDate: firstDate,
              lastDate: today,
              initialDateRange: DateTimeRange(
                start: initialStart,
                end: initialEnd,
              ),
              initialEntryMode: DatePickerEntryMode.calendar,
              helpText: 'Pilih rentang tanggal',
              cancelText: 'Batal',
              confirmText: 'Pilih',
            ),
          ),
        );
      },
    );
    if (!context.mounted || selectedRange == null) return;
    onDateRangeChanged(
      startDate: selectedRange.start,
      endDate: selectedRange.end,
    );
  }
}

class _SalesEmptyState extends StatelessWidget {
  const _SalesEmptyState({
    required this.message,
    required this.supportingMessage,
    required this.semanticLabel,
  });

  final String message;
  final String supportingMessage;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      label: semanticLabel,
      container: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: SrSpacing.space8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SrIcon(
              Icons.receipt_long_outlined,
              size: SrIconSize.large,
              color: colors.primary,
            ),
            const SizedBox(height: SrSpacing.space8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: SrTypography.actionMedium.copyWith(
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: SrSpacing.space4),
            Text(
              supportingMessage,
              textAlign: TextAlign.center,
              style: SrTypography.bodySmall.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SaleSummaryMetricRow extends StatelessWidget {
  const _SaleSummaryMetricRow({
    required this.label,
    required this.value,
    this.color,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final Color? color;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: double.infinity,
      child: Row(
        mainAxisSize: MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  (emphasized
                          ? SrTypography.actionMedium
                          : SrTypography.bodySmall)
                      .copyWith(color: color ?? colors.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: SrSpacing.space8),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: SrTypography.actionMedium.copyWith(
                color: color ?? colors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _formatSalesDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

class _CatalogProductSummary extends StatelessWidget {
  const _CatalogProductSummary({
    required this.ingredientCostInRupiah,
    required this.operationalCostInRupiah,
    required this.sellingPriceInRupiah,
  });

  final int ingredientCostInRupiah;
  final int operationalCostInRupiah;
  final int sellingPriceInRupiah;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final statusColors = context.srStatusColors;
    final totalCostInRupiah = ingredientCostInRupiah + operationalCostInRupiah;
    final marginInRupiah = sellingPriceInRupiah - totalCostInRupiah;
    final marginColor = marginInRupiah >= 0
        ? statusColors.success
        : colors.error;
    final marginPercentage = sellingPriceInRupiah <= 0
        ? 0
        : (marginInRupiah / sellingPriceInRupiah * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Ringkasan',
          style: SrTypography.actionMedium.copyWith(color: colors.onSurface),
        ),
        const SizedBox(height: SrSpacing.space4),
        SrSummaryRow(
          label: 'HPP bahan',
          value: SaleCubit.formatRupiah(ingredientCostInRupiah),
        ),
        if (operationalCostInRupiah > 0) ...[
          const SrDivider(),
          SrSummaryRow(
            label: 'HPP operasional',
            value: SaleCubit.formatRupiah(operationalCostInRupiah),
          ),
        ],
        const SrDivider(),
        SrSummaryRow(
          label: 'Total HPP',
          value: SaleCubit.formatRupiah(totalCostInRupiah),
          valueColor: colors.primary,
        ),
        const SrDivider(),
        SrSummaryRow(
          label: 'Harga jual',
          value: SaleCubit.formatRupiah(sellingPriceInRupiah),
        ),
        const SrDivider(),
        SrSummaryRow(
          label: 'Margin',
          value: SaleCubit.formatRupiah(marginInRupiah),
          valueColor: marginColor,
        ),
        const SrDivider(),
        SrSummaryRow(
          label: 'Persentase margin',
          value: '$marginPercentage%',
          valueColor: marginColor,
        ),
        const SrDivider(),
        const SizedBox(height: SrSpacing.space16),
        _CatalogProductMarginDonut(
          costInRupiah: totalCostInRupiah,
          marginInRupiah: marginInRupiah,
          marginPercentage: marginPercentage,
          marginColor: marginColor,
        ),
      ],
    );
  }
}

class _CatalogOperationalCostAccordion extends StatelessWidget {
  const _CatalogOperationalCostAccordion({
    required this.costs,
    required this.monthlyServingTargetController,
    required this.monthlyServingTarget,
    required this.operationalCostInRupiah,
    required this.totalMonthlyCostInRupiah,
    required this.expanded,
    required this.hasValidated,
    required this.onExpansionChanged,
    required this.onMonthlyServingTargetChanged,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  final List<SaleProductOperationalCost> costs;
  final TextEditingController monthlyServingTargetController;
  final int monthlyServingTarget;
  final int operationalCostInRupiah;
  final int totalMonthlyCostInRupiah;
  final bool expanded;
  final bool hasValidated;
  final ValueChanged<bool> onExpansionChanged;
  final VoidCallback onMonthlyServingTargetChanged;
  final VoidCallback onAdd;
  final ValueChanged<int> onEdit;
  final ValueChanged<int> onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SrAccordion(
      title: 'HPP operasional',
      subtitleWidget: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '${costs.length}',
              style: SrTypography.actionMedium.copyWith(color: colors.primary),
            ),
            const TextSpan(text: ' biaya'),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: SrTypography.bodySmall.copyWith(color: colors.onSurfaceVariant),
      ),
      leading: const SrIcon(
        Icons.account_balance_wallet_outlined,
        size: SrIconSize.small,
      ),
      size: SrComponentSize.small,
      expanded: expanded,
      onExpansionChanged: onExpansionChanged,
      child: SaleFormColumn(
        includeLeadingGap: true,
        children: [
          SrTextField(
            controller: monthlyServingTargetController,
            labelText: 'Target cup per bulan',
            hintText: 'Contoh: 600',
            semanticLabel: 'Target penjualan cup per bulan',
            isRequired: true,
            size: SrComponentSize.small,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            inputFormatters: const [
              SrThousandsSeparatorInputFormatter(allowDecimal: false),
            ],
            onChanged: (_) => onMonthlyServingTargetChanged(),
            validator: (value) {
              final target = SrThousandsSeparatorInputFormatter.parseInteger(
                value ?? '',
              );
              return target == null || target <= 0
                  ? 'Target cup wajib lebih dari nol.'
                  : null;
            },
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SrDivider(),
              if (costs.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: SrSpacing.space8,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SrIcon(
                          Icons.account_balance_wallet_outlined,
                          size: SrIconSize.large,
                          color: colors.onSurfaceVariant,
                        ),
                        const SizedBox(height: SrSpacing.space8),
                        Text(
                          'Belum ada biaya operasional',
                          textAlign: TextAlign.center,
                          style: SrTypography.actionMedium.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: SrSpacing.space4),
                        Text(
                          'Tambahkan biaya bulanan untuk menghitung HPP operasional.',
                          textAlign: TextAlign.center,
                          style: SrTypography.bodySmall.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              for (final (index, cost) in costs.indexed) ...[
                _CatalogOperationalCostActionRow(
                  cost: cost,
                  onEdit: () => onEdit(index),
                  onDelete: () => onDelete(index),
                ),
                if (index < costs.length - 1) const SrDivider(),
              ],

              if (costs.isNotEmpty) ...[
                const SrDivider(),
                SrListItem(
                  title: 'Total biaya per bulan',
                  leading: SrIcon(
                    Icons.account_balance_wallet_outlined,
                    size: SrIconSize.small,
                    color: colors.primary,
                  ),
                  trailing: Text(
                    SaleCubit.formatRupiah(totalMonthlyCostInRupiah),
                    style: SrTypography.actionMedium.copyWith(
                      color: colors.primary,
                    ),
                  ),
                  size: SrComponentSize.small,
                  density: SrListItemDensity.compact,
                  semanticLabel:
                      'Total biaya operasional per bulan '
                      '${SaleCubit.formatRupiah(totalMonthlyCostInRupiah)}',
                ),
              ],
              if (costs.isNotEmpty && operationalCostInRupiah > 0)
                const SrDivider(),
              if (operationalCostInRupiah > 0)
                SrListItem(
                  title: 'HPP operasional per porsi',
                  subtitle:
                      '${SaleCubit.formatRupiah(totalMonthlyCostInRupiah)} ÷ '
                      '$monthlyServingTarget cup',
                  leading: SrIcon(
                    Icons.calculate_outlined,
                    size: SrIconSize.small,
                    color: colors.primary,
                  ),
                  trailing: Text(
                    SaleCubit.formatRupiah(operationalCostInRupiah),
                    style: SrTypography.actionMedium.copyWith(
                      color: colors.primary,
                    ),
                  ),
                  size: SrComponentSize.small,
                  density: SrListItemDensity.compact,
                  semanticLabel:
                      'HPP operasional per porsi ${SaleCubit.formatRupiah(operationalCostInRupiah)}, '
                      '${SaleCubit.formatRupiah(totalMonthlyCostInRupiah)} dibagi '
                      '$monthlyServingTarget cup',
                ),
              if (hasValidated && costs.isEmpty)
                Text(
                  'Tambahkan setidaknya satu biaya operasional.',
                  style: SrTypography.bodyExtraSmall.copyWith(
                    color: colors.error,
                  ),
                ),
              SaleFormColumn(
                includeLeadingGap: true,
                children: [
                  SrButton(
                    label: 'Tambah biaya operasional',
                    leadingIcon: const SrIcon(Icons.add_rounded),
                    variant: SrButtonVariant.secondary,
                    size: SrComponentSize.small,
                    expand: true,
                    semanticLabel: 'Tambah biaya operasional',
                    onPressed: onAdd,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CatalogOperationalCostActionRow extends StatefulWidget {
  const _CatalogOperationalCostActionRow({
    required this.cost,
    required this.onEdit,
    required this.onDelete,
  });

  final SaleProductOperationalCost cost;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  State<_CatalogOperationalCostActionRow> createState() =>
      _CatalogOperationalCostActionRowState();
}

class _CatalogOperationalCostActionRowState
    extends State<_CatalogOperationalCostActionRow> {
  final OverlayPortalController _popupController = OverlayPortalController();
  final LayerLink _layerLink = LayerLink();
  final Object _tapRegionGroup = Object();

  void _togglePopup() {
    if (_popupController.isShowing) {
      _popupController.hide();
    } else {
      _popupController.show();
    }
  }

  void _hidePopup() => _popupController.hide();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return TapRegion(
      groupId: _tapRegionGroup,
      onTapOutside: (_) => _hidePopup(),
      child: OverlayPortal(
        controller: _popupController,
        overlayChildBuilder: (context) => CompositedTransformFollower(
          link: _layerLink,
          targetAnchor: Alignment.bottomLeft,
          followerAnchor: Alignment.topLeft,
          offset: const Offset(0, SrSpacing.space4),
          showWhenUnlinked: false,
          child: Align(
            alignment: Alignment.topLeft,
            child: TapRegion(
              groupId: _tapRegionGroup,
              child: SizedBox(
                width: SrSizing.size80 * 2,
                child: CatalogActionPopup(
                  editLabel: 'Edit Biaya',
                  deleteLabel: 'Hapus Biaya',
                  onEdit: () {
                    _hidePopup();
                    widget.onEdit();
                  },
                  onDelete: () {
                    _hidePopup();
                    widget.onDelete();
                  },
                ),
              ),
            ),
          ),
        ),
        child: CompositedTransformTarget(
          link: _layerLink,
          child: SrListItem(
            title: widget.cost.name,
            subtitle:
                '${SaleCubit.formatRupiah(widget.cost.monthlyCostInRupiah)} / bulan',
            leading: const SrIcon(
              Icons.receipt_long_outlined,
              size: SrIconSize.small,
            ),
            trailing: Text(
              SaleCubit.formatRupiah(widget.cost.monthlyCostInRupiah),
              textAlign: TextAlign.end,
              style: SrTypography.actionMedium.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            size: SrComponentSize.small,
            density: SrListItemDensity.compact,
            semanticLabel:
                '${widget.cost.name}, ${SaleCubit.formatRupiah(widget.cost.monthlyCostInRupiah)} per bulan, ketuk untuk membuka aksi',
            onTap: _togglePopup,
          ),
        ),
      ),
    );
  }
}

Future<SaleProductOperationalCost?> _showOperationalCostDialog({
  required BuildContext context,
  SaleProductOperationalCost? initialCost,
  String title = 'Tambah biaya operasional',
}) {
  final formKey = GlobalKey<_CatalogOperationalCostFormState>();
  return showSrDialog<SaleProductOperationalCost>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup form $title',
    dialog: SrDialog(
      title: title,
      semanticLabel: title,
      compact: true,
      maxWidth: _addCatalogProductDialogMaxWidth,
      onClose: () => closeSrDialog<void>(context),
      actions: [
        SrDialogAction(
          label: 'Batal',
          variant: SrButtonVariant.secondary,
          onPressed: () => closeSrDialog<void>(context),
        ),
        SrDialogAction(
          label: 'Simpan',
          onPressed: () {
            final cost = formKey.currentState?.validateAndRead();
            if (cost == null) return;
            closeSrDialog<SaleProductOperationalCost>(context, cost);
          },
        ),
      ],
      children: [
        _CatalogOperationalCostForm(key: formKey, initialCost: initialCost),
      ],
    ),
  );
}

class _CatalogOperationalCostForm extends StatefulWidget {
  const _CatalogOperationalCostForm({this.initialCost, super.key});

  final SaleProductOperationalCost? initialCost;

  @override
  State<_CatalogOperationalCostForm> createState() =>
      _CatalogOperationalCostFormState();
}

class _CatalogOperationalCostFormState
    extends State<_CatalogOperationalCostForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _monthlyCostController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialCost?.name);
    _monthlyCostController = TextEditingController(
      text: widget.initialCost == null
          ? ''
          : SrThousandsSeparatorInputFormatter.formatValue(
              widget.initialCost!.monthlyCostInRupiah,
              allowDecimal: false,
            ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _monthlyCostController.dispose();
    super.dispose();
  }

  SaleProductOperationalCost? validateAndRead() {
    if (!(_formKey.currentState?.validate() ?? false)) return null;
    final name = _nameController.text.trim();
    final monthlyCost = SrThousandsSeparatorInputFormatter.parseInteger(
      _monthlyCostController.text,
    );
    if (name.isEmpty || monthlyCost == null || monthlyCost <= 0) return null;
    return SaleProductOperationalCost(
      name: name,
      monthlyCostInRupiah: monthlyCost,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: SaleFormColumn(
        includeLeadingGap: true,
        children: [
          SrTextField(
            controller: _nameController,
            labelText: 'Nama biaya',
            hintText: 'Contoh: Listrik, sewa, atau gaji',
            semanticLabel: 'Nama biaya operasional',
            isRequired: true,
            size: SrComponentSize.small,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            validator: (value) => value?.trim().isNotEmpty == true
                ? null
                : 'Nama biaya wajib diisi.',
          ),
          SrTextField(
            controller: _monthlyCostController,
            labelText: 'Pengeluaran per bulan (Rp)',
            hintText: 'Contoh: 500.000',
            semanticLabel: 'Pengeluaran biaya operasional per bulan',
            isRequired: true,
            size: SrComponentSize.small,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            inputFormatters: const [
              SrThousandsSeparatorInputFormatter(allowDecimal: false),
            ],
            validator: (value) {
              final amount = SrThousandsSeparatorInputFormatter.parseInteger(
                value ?? '',
              );
              return amount == null || amount <= 0
                  ? 'Pengeluaran wajib lebih dari nol.'
                  : null;
            },
          ),
        ],
      ),
    );
  }
}

class _CatalogProductMarginDonut extends StatefulWidget {
  const _CatalogProductMarginDonut({
    required this.costInRupiah,
    required this.marginInRupiah,
    required this.marginPercentage,
    required this.marginColor,
  });

  final int costInRupiah;
  final int marginInRupiah;
  final int marginPercentage;
  final Color marginColor;

  @override
  State<_CatalogProductMarginDonut> createState() =>
      _CatalogProductMarginDonutState();
}

class _CatalogProductMarginDonutState
    extends State<_CatalogProductMarginDonut> {
  var _selectedSectionIndex = -1;
  var _hoveredSectionIndex = -1;

  int get _focusedSectionIndex =>
      _hoveredSectionIndex >= 0 ? _hoveredSectionIndex : _selectedSectionIndex;

  void _handlePieTouch(FlTouchEvent event, PieTouchResponse? response) {
    if (!mounted) return;
    final touchedIndex = response?.touchedSection?.touchedSectionIndex ?? -1;

    if (event is FlPointerHoverEvent) {
      if (_hoveredSectionIndex != touchedIndex) {
        setState(() => _hoveredSectionIndex = touchedIndex);
      }
      return;
    }

    if (event is FlPointerExitEvent) {
      if (_hoveredSectionIndex != -1) {
        setState(() => _hoveredSectionIndex = -1);
      }
      return;
    }

    // Keep a selection after the pointer/finger is released so the center
    // value stays focused on the segment the user tapped.
    if (event is FlTapUpEvent && touchedIndex >= 0) {
      setState(
        () => _selectedSectionIndex = _selectedSectionIndex == touchedIndex
            ? -1
            : touchedIndex,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final marginMagnitude = widget.marginInRupiah.abs();
    final chartTotal = widget.costInRupiah + marginMagnitude;
    final costPercentage = chartTotal == 0
        ? 0
        : (widget.costInRupiah / chartTotal * 100).round();
    final marginSharePercentage = chartTotal == 0
        ? 0
        : (marginMagnitude / chartTotal * 100).round();
    final sections = <PieChartSectionData>[];
    final sectionLabels = <String>[];
    final sectionPercentages = <int>[];
    final sectionColors = <Color>[];

    void addSection({
      required String label,
      required double value,
      required int percentage,
      required Color color,
    }) {
      sections.add(
        PieChartSectionData(
          value: value,
          color: color,
          // In fl_chart, radius is the ring thickness. This in-between weight
          // keeps the donut clear without making the ring feel heavy.
          radius: SrSizing.size20,
          cornerRadius: SrRadii.small,
          showTitle: false,
        ),
      );
      sectionLabels.add(label);
      sectionPercentages.add(percentage);
      sectionColors.add(color);
    }

    if (widget.costInRupiah > 0) {
      addSection(
        label: 'HPP',
        value: widget.costInRupiah.toDouble(),
        percentage: costPercentage,
        color: colors.primary,
      );
    }
    if (marginMagnitude > 0) {
      addSection(
        label: widget.marginInRupiah >= 0 ? 'Untung' : 'Rugi',
        value: marginMagnitude.toDouble(),
        percentage: marginSharePercentage,
        color: widget.marginColor,
      );
    }
    if (sections.isEmpty) {
      addSection(label: 'HPP', value: 1, percentage: 0, color: colors.primary);
    }

    final focusedIndex = _focusedSectionIndex;
    final isFocusedIndexValid =
        focusedIndex >= 0 && focusedIndex < sectionPercentages.length;
    final focusedPercentage = isFocusedIndexValid
        ? '${sectionPercentages[focusedIndex]}%'
        : '${widget.marginPercentage}%';
    final focusedColor = isFocusedIndexValid
        ? sectionColors[focusedIndex]
        : widget.marginColor;
    final focusedLabel = isFocusedIndexValid
        ? sectionLabels[focusedIndex]
        : 'Margin';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          label: 'Diagram HPP dan margin',
          value: isFocusedIndexValid
              ? '$focusedLabel $focusedPercentage'
              : 'HPP $costPercentage persen, '
                    '${widget.marginInRupiah >= 0 ? 'untung' : 'rugi'} '
                    '$marginSharePercentage persen',
          child: Center(
            child: SizedBox.square(
              dimension: SrSizing.size96 + SrSizing.size64,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PieChart(
                    PieChartData(
                      sections: sections,
                      centerSpaceRadius: SrSizing.size56 + SrSizing.size4,
                      centerSpaceColor: colors.surfaceContainerLow,
                      sectionsSpace: SrSpacing.space2,
                      startDegreeOffset: -90,
                      pieTouchData: PieTouchData(
                        touchCallback: _handlePieTouch,
                        mouseCursorResolver: (_, response) =>
                            response?.touchedSection == null
                            ? MouseCursor.defer
                            : SystemMouseCursors.click,
                      ),
                    ),
                    duration: SrMotion.fast,
                    curve: SrMotion.standardCurve,
                  ),
                  Center(
                    child: Text(
                      focusedPercentage,
                      style: SrTypography.heading3.copyWith(
                        color: focusedColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: SrSpacing.space20),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: SrSpacing.space24,
          runSpacing: SrSpacing.space8,
          children: [
            _CatalogProductDonutLegendRow(
              label: widget.marginInRupiah >= 0 ? 'Untung' : 'Rugi',
              value: '$marginSharePercentage%',
              tone: widget.marginInRupiah >= 0
                  ? SrFeedbackTone.success
                  : SrFeedbackTone.error,
            ),
            _CatalogProductDonutLegendRow(
              label: 'HPP',
              value: '$costPercentage%',
              tone: SrFeedbackTone.info,
            ),
          ],
        ),
      ],
    );
  }
}

class _CatalogProductDonutLegendRow extends StatelessWidget {
  const _CatalogProductDonutLegendRow({
    required this.label,
    required this.value,
    required this.tone,
  });

  final String label;
  final String value;
  final SrFeedbackTone tone;

  @override
  Widget build(BuildContext context) {
    final palette = tone.resolve(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SrBadge.dot(tone: tone, semanticLabel: label),
        const SizedBox(width: SrSpacing.space8),
        Text(
          label,
          style: SrTypography.bodySmall.copyWith(color: palette.foreground),
        ),
        const SizedBox(width: SrSpacing.space4),
        Text(
          value,
          style: SrTypography.actionMedium.copyWith(color: palette.foreground),
        ),
      ],
    );
  }
}

final class _CatalogRecipeIngredient {
  const _CatalogRecipeIngredient({
    required this.ingredient,
    required this.quantity,
  });

  final CatalogIngredient ingredient;
  final double quantity;

  int get costInRupiah =>
      (quantity *
              (ingredient.unitCostInRupiah ??
                  ingredient.averageUnitCostInRupiah.toDouble()))
          .round();

  int get availableServingCount =>
      ingredient.availableServingCountFor(quantity);

  String get unitPriceLabel => SaleCubit.formatRupiah(costInRupiah);
}

class _CatalogRecipeIngredientActionRow extends StatefulWidget {
  const _CatalogRecipeIngredientActionRow({
    required this.entry,
    required this.onEdit,
    required this.onDelete,
  });

  final _CatalogRecipeIngredient entry;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  State<_CatalogRecipeIngredientActionRow> createState() =>
      _CatalogRecipeIngredientActionRowState();
}

class _CatalogRecipeIngredientActionRowState
    extends State<_CatalogRecipeIngredientActionRow> {
  final OverlayPortalController _popupController = OverlayPortalController();
  final LayerLink _layerLink = LayerLink();
  final Object _tapRegionGroup = Object();

  void _togglePopup() {
    if (_popupController.isShowing) {
      _popupController.hide();
    } else {
      _popupController.show();
    }
  }

  void _hidePopup() => _popupController.hide();

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final colors = Theme.of(context).colorScheme;
    final stockBadgeLabel = entry.ingredient.currentStock <= 0
        ? 'Habis'
        : entry.ingredient.isStockLow
        ? 'Menipis'
        : null;
    final stockBadgeTone = entry.ingredient.currentStock <= 0
        ? SrFeedbackTone.error
        : SrFeedbackTone.warning;
    final stockDetail =
        'Stok ${_formatQuantity(entry.ingredient.currentStock)} '
        '${entry.ingredient.unit} ÷ ${_formatQuantity(entry.quantity)} '
        '${entry.ingredient.unit} per porsi = ${entry.availableServingCount} porsi. '
        'Stok alert: ${_formatQuantity(entry.ingredient.stockAlert)} '
        '${entry.ingredient.unit}.';
    return TapRegion(
      groupId: _tapRegionGroup,
      onTapOutside: (_) => _hidePopup(),
      child: OverlayPortal(
        controller: _popupController,
        overlayChildBuilder: (context) => CompositedTransformFollower(
          link: _layerLink,
          targetAnchor: Alignment.bottomLeft,
          followerAnchor: Alignment.topLeft,
          offset: const Offset(0, SrSpacing.space4),
          showWhenUnlinked: false,
          child: Align(
            alignment: Alignment.topLeft,
            child: TapRegion(
              groupId: _tapRegionGroup,
              child: SizedBox(
                width: SrSizing.size80 * 2,
                child: CatalogActionPopup(
                  editLabel: 'Edit Bahan',
                  deleteLabel: 'Hapus Bahan',
                  onEdit: () {
                    _hidePopup();
                    widget.onEdit();
                  },
                  onDelete: () {
                    _hidePopup();
                    widget.onDelete();
                  },
                ),
              ),
            ),
          ),
        ),
        child: CompositedTransformTarget(
          link: _layerLink,
          child: SrListItem(
            title: entry.ingredient.name,
            subtitle:
                '${_formatQuantity(entry.quantity)} ${entry.ingredient.unit} / porsi',
            leading: const SrIcon(
              Icons.inventory_2_outlined,
              size: SrIconSize.small,
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (stockBadgeLabel != null) ...[
                  SrTooltip(
                    message: stockDetail,
                    child: SrBadge(
                      label: stockBadgeLabel,
                      tone: stockBadgeTone,
                      semanticLabel: '$stockBadgeLabel. $stockDetail',
                    ),
                  ),
                  const SizedBox(width: SrSpacing.space8),
                ],
                Text(
                  entry.unitPriceLabel,
                  textAlign: TextAlign.end,
                  style: SrTypography.actionMedium.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            size: SrComponentSize.small,
            density: SrListItemDensity.compact,
            semanticLabel:
                '${entry.ingredient.name}, '
                '${_formatQuantity(entry.quantity)} ${entry.ingredient.unit} per porsi, '
                '${entry.unitPriceLabel}, '
                '${stockBadgeLabel == null ? '' : '$stockBadgeLabel, $stockDetail '}'
                'ketuk untuk membuka aksi',
            onTap: _togglePopup,
          ),
        ),
      ),
    );
  }
}

Future<_CatalogRecipeIngredient?> _showAddRecipeIngredientDialog({
  required BuildContext context,
  required List<CatalogIngredient> ingredients,
  required Set<String> selectedIngredientNames,
  required Future<List<CatalogIngredient>> Function() onAddNewIngredient,
  CatalogIngredient? initialIngredient,
  double? initialQuantity,
  String title = 'Tambah bahan baku',
}) {
  final pickerKey = GlobalKey<_CatalogRecipeIngredientPickerState>();
  return showSrDialog<_CatalogRecipeIngredient>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup form $title',
    dialog: SrDialog(
      title: title,
      semanticLabel: title,
      compact: true,
      maxWidth: _addCatalogProductDialogMaxWidth,
      onClose: () => closeSrDialog<void>(context),
      actions: [
        SrDialogAction(
          label: 'Batal',
          variant: SrButtonVariant.secondary,
          onPressed: () => closeSrDialog<void>(context),
        ),
        SrDialogAction(
          label: 'Simpan',
          onPressed: () {
            final recipeIngredient = pickerKey.currentState?.validateAndRead();
            if (recipeIngredient == null) return;
            closeSrDialog<_CatalogRecipeIngredient>(context, recipeIngredient);
          },
        ),
      ],
      children: [
        _CatalogRecipeIngredientPicker(
          key: pickerKey,
          ingredients: ingredients,
          selectedIngredientNames: selectedIngredientNames,
          onAddNewIngredient: onAddNewIngredient,
          initialIngredient: initialIngredient,
          initialQuantity: initialQuantity,
        ),
      ],
    ),
  );
}

class _CatalogRecipeIngredientPicker extends StatefulWidget {
  const _CatalogRecipeIngredientPicker({
    required this.ingredients,
    required this.selectedIngredientNames,
    required this.onAddNewIngredient,
    this.initialIngredient,
    this.initialQuantity,
    super.key,
  });

  final List<CatalogIngredient> ingredients;
  final Set<String> selectedIngredientNames;
  final Future<List<CatalogIngredient>> Function() onAddNewIngredient;
  final CatalogIngredient? initialIngredient;
  final double? initialQuantity;

  @override
  State<_CatalogRecipeIngredientPicker> createState() =>
      _CatalogRecipeIngredientPickerState();
}

class _CatalogRecipeIngredientPickerState
    extends State<_CatalogRecipeIngredientPicker> {
  final _quantityController = TextEditingController(text: '0');
  late List<CatalogIngredient> _availableIngredients;
  String? _selectedName;
  String? _selectionError;
  String? _quantityError;
  var _isAddingNewIngredient = false;

  @override
  void initState() {
    super.initState();
    _availableIngredients = List<CatalogIngredient>.of(widget.ingredients);
    _selectedName = widget.initialIngredient?.name;
    _quantityController.text = widget.initialQuantity == null
        ? '0'
        : _formatQuantity(widget.initialQuantity!);
  }

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  _CatalogRecipeIngredient? validateAndRead() {
    final selectedName = _selectedName;
    CatalogIngredient? selectedIngredient;
    for (final ingredient in _availableIngredients) {
      if (ingredient.name == selectedName) {
        selectedIngredient = ingredient;
        break;
      }
    }
    final quantity = SrThousandsSeparatorInputFormatter.parseDecimal(
      _quantityController.text,
    );

    if (selectedIngredient == null) {
      setState(() => _selectionError = 'Pilih bahan baku terlebih dahulu.');
      return null;
    }
    if (quantity == null || quantity <= 0) {
      setState(() => _quantityError = 'Masukkan jumlah yang lebih dari 0.');
      return null;
    }

    return _CatalogRecipeIngredient(
      ingredient: selectedIngredient,
      quantity: quantity,
    );
  }

  void _selectIngredient(String name) {
    setState(() {
      _selectedName = name;
      _selectionError = null;
      _quantityError = null;
    });
  }

  Future<void> _addNewIngredient() async {
    if (_isAddingNewIngredient) return;
    setState(() => _isAddingNewIngredient = true);
    try {
      final ingredients = await widget.onAddNewIngredient();
      if (!mounted) return;
      setState(
        () => _availableIngredients = List<CatalogIngredient>.of(ingredients),
      );
    } finally {
      if (mounted) setState(() => _isAddingNewIngredient = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final availableIngredients = switch (widget.initialIngredient) {
      final initialIngredient? => [initialIngredient],
      null =>
        _availableIngredients
            .where(
              (ingredient) =>
                  !widget.selectedIngredientNames.contains(ingredient.name),
            )
            .toList(growable: false),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.initialIngredient == null ? 'Pilih bahan baku' : 'Bahan baku',
          style: SrTypography.actionMedium.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: SrSpacing.space8),
        if (availableIngredients.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: SrSpacing.space8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SrIcon(
                  Icons.check_circle_outline_rounded,
                  size: SrIconSize.large,
                  color: colors.primary,
                  semanticLabel: 'Semua bahan baku sudah ditambahkan',
                ),
                const SizedBox(height: SrSpacing.space4),
                Text(
                  'Semua bahan baku yang tersedia sudah ditambahkan ke resep.',
                  textAlign: TextAlign.center,
                  style: SrTypography.bodySmall.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          )
        else
          for (final (index, ingredient) in availableIngredients.indexed) ...[
            SrCard(
              key: ValueKey('recipe-ingredient-${ingredient.name}'),
              layout: SrCardLayout.horizontal,
              title: ingredient.name,
              subtitle:
                  'Sisa ${_formatQuantity(ingredient.currentStock)} ${ingredient.unit} · '
                  '${SaleCubit.formatRupiah(ingredient.averageUnitCostInRupiah)} / ${ingredient.unit}',
              visualKind: SrCardVisualKind.iconOnly,
              visual: SrRadio<String>(
                value: ingredient.name,
                groupValue: _selectedName,
                onChanged: widget.initialIngredient == null
                    ? _selectIngredient
                    : null,
                size: SrComponentSize.small,
                semanticLabel: 'Pilih ${ingredient.name}',
              ),
              horizontalMediaWidth: SrSizing.size48,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: SrSpacing.space12,
                vertical: SrSpacing.space8,
              ),
              onTap: widget.initialIngredient == null
                  ? () => _selectIngredient(ingredient.name)
                  : null,
              semanticLabel: '${ingredient.name}, pilih bahan baku',
            ),
            if (index < availableIngredients.length - 1)
              const SizedBox(height: SrSpacing.space8),
          ],
        if (widget.initialIngredient == null) ...[
          const SizedBox(height: SrSpacing.space8),
          SrButton(
            label: 'Bahan baku baru',
            leadingIcon: const SrIcon(Icons.add_rounded),
            variant: SrButtonVariant.secondary,
            size: SrComponentSize.small,
            expand: true,
            isLoading: _isAddingNewIngredient,
            semanticLabel: 'Tambah bahan baku baru',
            onPressed: _addNewIngredient,
          ),
        ],
        if (_selectionError case final selectionError?) ...[
          const SizedBox(height: SrSpacing.space4),
          Text(
            selectionError,
            style: SrTypography.bodyExtraSmall.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ],
        if (_selectedName != null)
          SaleFormColumn(
            includeLeadingGap: true,
            children: [
              SrTextField(
                controller: _quantityController,
                labelText: _selectedIngredientUnitLabel(availableIngredients),
                isRequired: true,
                semanticLabel: 'Jumlah bahan baku per porsi',
                size: SrComponentSize.small,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.done,
                inputFormatters: const [SrThousandsSeparatorInputFormatter()],
                errorText: _quantityError,
                onChanged: (_) {
                  if (_quantityError != null) {
                    setState(() => _quantityError = null);
                  }
                },
              ),
            ],
          ),
      ],
    );
  }

  String _selectedIngredientUnitLabel(
    List<CatalogIngredient> availableIngredients,
  ) {
    CatalogIngredient? selectedIngredient;
    for (final ingredient in availableIngredients) {
      if (ingredient.name == _selectedName) {
        selectedIngredient = ingredient;
        break;
      }
    }
    return selectedIngredient == null
        ? 'Jumlah per porsi'
        : 'Jumlah per porsi (${selectedIngredient.unit})';
  }
}

String _formatQuantity(double value) {
  if (value == value.roundToDouble()) return value.toInt().toString();
  return value.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
}

Future<String?> _showAddCatalogCategoryDialog({
  required BuildContext context,
  required List<String> existingCategories,
}) async {
  final formKey = GlobalKey<_CatalogCategoryFormState>();
  return showSrDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup form tambah kategori',
    dialog: SrDialog(
      title: 'Tambah kategori',
      semanticLabel: 'Form tambah kategori',
      compact: true,
      maxWidth: _addCatalogCategoryDialogMaxWidth,
      onClose: () => closeSrDialog<void>(context),
      actions: [
        SrDialogAction(
          label: 'Simpan',
          onPressed: () {
            final category = formKey.currentState?.validateAndRead();
            if (category == null) return;
            closeSrDialog<String>(context, category);
          },
        ),
      ],
      children: [
        _CatalogCategoryForm(
          key: formKey,
          existingCategories: existingCategories,
        ),
      ],
    ),
  );
}

class _CatalogCategoryForm extends StatefulWidget {
  const _CatalogCategoryForm({required this.existingCategories, super.key});

  final List<String> existingCategories;

  @override
  State<_CatalogCategoryForm> createState() => _CatalogCategoryFormState();
}

class _CatalogCategoryFormState extends State<_CatalogCategoryForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String? validateAndRead() {
    if (!(_formKey.currentState?.validate() ?? false)) return null;
    return _nameController.text.trim();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: SaleFormColumn(
        includeLeadingGap: true,
        children: [
          SrTextField(
            controller: _nameController,
            labelText: 'Nama',
            isRequired: true,
            hintText: 'Contoh: Teh',
            semanticLabel: 'Nama kategori',
            size: SrComponentSize.small,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            validator: (value) {
              final name = value?.trim() ?? '';
              if (name.isEmpty) return 'Nama kategori wajib diisi.';
              final normalizedName = name.toLowerCase();
              final alreadyExists = widget.existingCategories.any(
                (category) => category.toLowerCase() == normalizedName,
              );
              return alreadyExists ? 'Kategori ini sudah terdaftar.' : null;
            },
          ),
        ],
      ),
    );
  }
}
