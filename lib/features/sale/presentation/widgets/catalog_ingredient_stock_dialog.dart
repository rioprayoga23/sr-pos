import 'dart:async';
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:sr_pos/core/design_system/design_system.dart';
import 'package:sr_pos/features/sale/domain/models/catalog_ingredient.dart';
import 'package:sr_pos/features/sale/presentation/view_models/sale_cubit.dart';
import 'package:sr_pos/features/sale/presentation/view_models/sale_ui_state.dart';
import 'package:sr_pos/features/sale/presentation/widgets/catalog_ingredient_history_item.dart';
import 'package:sr_pos/features/sale/presentation/widgets/sale_form_column.dart';

const _stockOverviewDialogMaxWidth = SrSizing.size40 * 14;
const _stockActionDialogMaxWidth = SrSizing.size40 * 12;
const _stockOverviewContentHeightFactor = 0.56;

enum _StockAction { add, stocktake, discard }

enum _DiscardReason { expired, damaged, meltedOrSpilled, other }

extension on _DiscardReason {
  String get label => switch (this) {
    _DiscardReason.expired => 'Kedaluwarsa',
    _DiscardReason.damaged => 'Rusak',
    _DiscardReason.meltedOrSpilled => 'Mencair/Tumpah',
    _DiscardReason.other => 'Lainnya',
  };
}

enum _ExpenseEditOutcome { saved, expenseDeleted, stockMovementDeleted }

enum _ExpenseDeleteChoice { expenseOnly, stockMovement }

enum _StockMovementEditOutcome { saved, deleted }

extension on _StockAction {
  String get label => switch (this) {
    _StockAction.add => 'Tambah stok',
    _StockAction.stocktake => 'Stock Opname',
    _StockAction.discard => 'Buang stok',
  };

  String get compactLabel => switch (this) {
    _StockAction.add => 'Tambah',
    _StockAction.stocktake => 'Stock Opname',
    _StockAction.discard => 'Buang',
  };

  String get successMessage => switch (this) {
    _StockAction.add => 'Stok berhasil ditambahkan.',
    _StockAction.stocktake => 'Stock opname berhasil disimpan.',
    _StockAction.discard => 'Stok berhasil dibuang.',
  };
}

Future<void> showCatalogIngredientStockDialog({
  required BuildContext context,
  required SaleCubit cubit,
  required CatalogIngredient ingredient,
}) async {
  final showActionIcons =
      MediaQuery.sizeOf(context).width >= _stockActionDialogMaxWidth;
  final stackActions =
      !showActionIcons &&
      MediaQuery.textScalerOf(context)
              .scale(SrTypography.actionMedium.fontSize!) >
          SrTypography.bodyMedium.fontSize!;
  await showSrDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup pengelolaan stok ${ingredient.name}',
    dialog: SrDialog(
      title: 'Kelola stok',
      semanticLabel: 'Kelola stok ${ingredient.name}',
      compact: true,
      actionLayout: stackActions
          ? SrDialogActionLayout.vertical
          : SrDialogActionLayout.horizontal,
      maxWidth: _stockOverviewDialogMaxWidth,
      onClose: () => closeSrDialog<void>(context),
      actions: [
        SrDialogAction(
          label: _StockAction.add.compactLabel,
          semanticLabel: 'Tambah stok',
          leadingIcon: showActionIcons
              ? const SrIcon(Icons.add_rounded, size: SrIconSize.small)
              : null,
          size: SrComponentSize.small,
          onPressed: () => unawaited(
            _showStockActionOverOverview(
              context: context,
              cubit: cubit,
              ingredient: ingredient,
              action: _StockAction.add,
            ),
          ),
        ),
        SrDialogAction(
          label: showActionIcons
              ? _StockAction.stocktake.compactLabel
              : 'Opname',
          semanticLabel: 'Stock Opname',
          variant: SrButtonVariant.secondary,
          leadingIcon: showActionIcons
              ? const SrIcon(Icons.fact_check_outlined, size: SrIconSize.small)
              : null,
          size: SrComponentSize.small,
          onPressed: () => unawaited(
            _showStockActionOverOverview(
              context: context,
              cubit: cubit,
              ingredient: ingredient,
              action: _StockAction.stocktake,
            ),
          ),
        ),
        SrDialogAction(
          label: _StockAction.discard.compactLabel,
          semanticLabel: 'Buang stok',
          variant: SrButtonVariant.destructiveFilled,
          leadingIcon: showActionIcons
              ? const SrIcon(
                  Icons.delete_outline_rounded,
                  size: SrIconSize.small,
                )
              : null,
          size: SrComponentSize.small,
          onPressed: () => unawaited(
            _showStockActionOverOverview(
              context: context,
              cubit: cubit,
              ingredient: ingredient,
              action: _StockAction.discard,
            ),
          ),
        ),
      ],
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight:
                MediaQuery.sizeOf(context).height *
                _stockOverviewContentHeightFactor,
          ),
          child: StreamBuilder<SaleUiState>(
            stream: cubit.stream,
            initialData: cubit.state,
            builder: (context, snapshot) {
              final currentIngredients =
                  snapshot.data?.catalogIngredients ?? const [];
              final currentIngredient = currentIngredients.firstWhere(
                (candidate) => candidate.name == ingredient.name,
                orElse: () => ingredient,
              );

              return _StockOverview(
                ingredient: currentIngredient,
                cubit: cubit,
              );
            },
          ),
        ),
      ],
    ),
  );
}

Future<void> _showStockActionOverOverview({
  required BuildContext context,
  required SaleCubit cubit,
  required CatalogIngredient ingredient,
  required _StockAction action,
}) async {
  final didSave = await _showStockActionDialog(
    context: context,
    cubit: cubit,
    ingredient: ingredient,
    action: action,
  );
  if (didSave != true || !context.mounted) return;

  showSrToast(
    context: context,
    message: action.successMessage,
    tone: SrFeedbackTone.success,
    leading: const SrIcon(Icons.check_circle_outline_rounded),
  );
}

Future<bool?> _showStockActionDialog({
  required BuildContext context,
  required SaleCubit cubit,
  required CatalogIngredient ingredient,
  required _StockAction action,
}) {
  final formKey = GlobalKey<_CatalogIngredientStockActionFormState>();
  return showSrDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup form ${action.label.toLowerCase()}',
    dialog: SrDialog(
      title: action.label,
      titleTrailing: switch (action) {
        _StockAction.add => null,
        _StockAction.stocktake ||
        _StockAction.discard => _stockActionInfo(action),
      },
      semanticLabel: '${action.label} untuk ${ingredient.name}',
      compact: true,
      maxWidth: _stockActionDialogMaxWidth,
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
            if (formKey.currentState?.validateAndApply() != true) return;
            closeSrDialog<bool>(context, true);
          },
        ),
      ],
      children: [
        _CatalogIngredientStockActionForm(
          key: formKey,
          ingredient: ingredient,
          cubit: cubit,
          action: action,
        ),
      ],
    ),
  );
}

Widget _stockActionInfo(_StockAction action) {
  final message = switch (action) {
    _StockAction.add => '',
    _StockAction.stocktake => 'Cocokkan stok sistem dengan hasil hitung fisik. Selisih akan menyesuaikan stok dan nilai inventori. Untuk stok yang diketahui rusak atau kedaluwarsa, gunakan Buang stok.',
    _StockAction.discard => 'Catat bahan yang basi, kedaluwarsa, rusak, atau terbuang. Stok dan nilai inventori berkurang sesuai biaya rata-rata per satuan.',
  };

  return SrIconButton(
    icon: Icons.info_outline_rounded,
    semanticLabel: 'Informasi ${action.label}',
    tooltipMessage: message,
    tooltipTriggerMode: TooltipTriggerMode.tap,
    size: SrComponentSize.small,
    compact: true,
    onPressed: () {},
  );
}

Future<void> _showExpenseEditDialog({
  required BuildContext context,
  required SaleCubit cubit,
  required CatalogIngredient ingredient,
  required CatalogStockMovement movement,
}) async {
  final formKey = GlobalKey<_CatalogIngredientExpenseEditFormState>();
  final outcome = await showSrDialog<_ExpenseEditOutcome>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup edit pengeluaran',
    dialog: SrDialog(
      title: 'Edit Pengeluaran',
      semanticLabel: 'Edit pengeluaran stok ${ingredient.name}',
      compact: true,
      maxWidth: _stockActionDialogMaxWidth,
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
            if (formKey.currentState?.validateAndSave() != true) return;
            closeSrDialog<_ExpenseEditOutcome>(
              context,
              _ExpenseEditOutcome.saved,
            );
          },
        ),
      ],
      children: [
        _CatalogIngredientExpenseEditForm(
          key: formKey,
          cubit: cubit,
          ingredient: ingredient,
          movement: movement,
          onDeletePressed: () => unawaited(
            _confirmExpenseDeleteChoice(
              context: context,
              cubit: cubit,
              ingredient: ingredient,
              movement: movement,
            ),
          ),
        ),
      ],
    ),
  );

  if (outcome == null || !context.mounted) return;
  showSrToast(
    context: context,
    message: switch (outcome) {
      _ExpenseEditOutcome.saved => 'Pengeluaran berhasil diperbarui.',
      _ExpenseEditOutcome.expenseDeleted =>
        'Pengeluaran dihapus. Riwayat stok tetap tersimpan.',
      _ExpenseEditOutcome.stockMovementDeleted =>
        'Riwayat stok berhasil dihapus.',
    },
    tone: SrFeedbackTone.success,
    leading: const SrIcon(Icons.check_circle_outline_rounded),
  );
}

Future<void> _confirmExpenseDeleteChoice({
  required BuildContext context,
  required SaleCubit cubit,
  required CatalogIngredient ingredient,
  required CatalogStockMovement movement,
}) async {
  final choice = await showSrDialog<_ExpenseDeleteChoice>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup konfirmasi hapus pengeluaran',
    dialog: SrDialog(
      title: 'Hapus riwayat?',
      message: 'Pilih apakah hanya pengeluaran yang dihapus atau seluruh riwayat stok.',
      semanticLabel: 'Konfirmasi hapus pengeluaran stok ${ingredient.name}',
      compact: true,
      maxWidth: _stockActionDialogMaxWidth,
      onClose: () => closeSrDialog<void>(context),
      actions: [
        SrDialogAction(
          label: 'Batal',
          variant: SrButtonVariant.secondary,
          onPressed: () => closeSrDialog<void>(context),
        ),
        SrDialogAction(
          label: 'Hapus pengeluaran',
          variant: SrButtonVariant.destructiveFilled,
          onPressed: () => closeSrDialog<_ExpenseDeleteChoice>(
            context,
            _ExpenseDeleteChoice.expenseOnly,
          ),
        ),
        SrDialogAction(
          label: 'Hapus riwayat stok',
          variant: SrButtonVariant.destructiveFilled,
          onPressed: () => closeSrDialog<_ExpenseDeleteChoice>(
            context,
            _ExpenseDeleteChoice.stockMovement,
          ),
        ),
      ],
      actionLayout: SrDialogActionLayout.vertical,
    ),
  );
  if (choice == null || !context.mounted) return;

  final didDelete = switch (choice) {
    _ExpenseDeleteChoice.expenseOnly => cubit.deleteCatalogIngredientExpense(
      ingredientName: ingredient.name,
      refillDate: movement.createdAt,
    ),
    _ExpenseDeleteChoice.stockMovement =>
      cubit.deleteCatalogIngredientStockMovement(
        ingredientName: ingredient.name,
        source: movement.source,
        movementDate: movement.createdAt,
      ),
  };
  if (didDelete) {
    closeSrDialog<_ExpenseEditOutcome>(
      context,
      choice == _ExpenseDeleteChoice.expenseOnly
          ? _ExpenseEditOutcome.expenseDeleted
          : _ExpenseEditOutcome.stockMovementDeleted,
    );
    return;
  }

  showSrToast(
    context: context,
    message: choice == _ExpenseDeleteChoice.expenseOnly
        ? 'Pengeluaran tidak dapat dihapus. Coba lagi.'
        : 'Riwayat tidak dapat dihapus karena stok atau nilai inventori akan negatif.',
    tone: SrFeedbackTone.error,
    leading: const SrIcon(Icons.error_outline_rounded),
  );
}

Future<void> _showStockMovementEditDialog({
  required BuildContext context,
  required SaleCubit cubit,
  required CatalogIngredient ingredient,
  required CatalogStockMovement movement,
}) async {
  final title = switch (movement.source) {
    CatalogStockMovementSource.refill => 'Edit tambah stok',
    CatalogStockMovementSource.stocktake => 'Edit Stock Opname',
    CatalogStockMovementSource.discard => 'Edit buang stok',
  };
  final formKey = GlobalKey<_StockMovementEditFormState>();

  final outcome = await showSrDialog<_StockMovementEditOutcome>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup $title',
    dialog: SrDialog(
      title: title,
      semanticLabel: '$title ${ingredient.name}',
      compact: true,
      maxWidth: _stockActionDialogMaxWidth,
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
            if (formKey.currentState?.validateAndSave() != true) return;
            closeSrDialog<_StockMovementEditOutcome>(
              context,
              _StockMovementEditOutcome.saved,
            );
          },
        ),
      ],
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.55,
          ),
          child: SingleChildScrollView(
            child: _StockMovementEditForm(
              key: formKey,
              ingredient: ingredient,
              movement: movement,
              cubit: cubit,
              onDeletePressed: () => unawaited(
                _confirmDeleteStockMovement(
                  context: context,
                  cubit: cubit,
                  ingredient: ingredient,
                  movement: movement,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  if (outcome == null || !context.mounted) return;
  showSrToast(
    context: context,
    message: outcome == _StockMovementEditOutcome.saved
        ? 'Riwayat stok berhasil diperbarui.'
        : 'Riwayat stok berhasil dihapus.',
    tone: SrFeedbackTone.success,
    leading: const SrIcon(Icons.check_circle_outline_rounded),
  );
}

Future<void> _confirmDeleteStockMovement({
  required BuildContext context,
  required SaleCubit cubit,
  required CatalogIngredient ingredient,
  required CatalogStockMovement movement,
}) async {
  final shouldDelete = await showSrDeleteConfirmationDialog(
    context: context,
    barrierLabel: 'Tutup konfirmasi hapus riwayat stok',
    title: 'Hapus riwayat stok?',
    message: 'Jumlah stok dan nilai inventori akan disesuaikan dengan menghapus transaksi ini.',
    semanticLabel: 'Konfirmasi hapus riwayat stok ${ingredient.name}',
  );
  if (shouldDelete != true || !context.mounted) return;

  final didDelete = cubit.deleteCatalogIngredientStockMovement(
    ingredientName: ingredient.name,
    source: movement.source,
    movementDate: movement.createdAt,
  );
  if (didDelete) {
    closeSrDialog<_StockMovementEditOutcome>(
      context,
      _StockMovementEditOutcome.deleted,
    );
    return;
  }

  showSrToast(
    context: context,
    message: 'Riwayat tidak dapat dihapus karena stok atau nilai inventori akan negatif.',
    tone: SrFeedbackTone.error,
    leading: const SrIcon(Icons.error_outline_rounded),
  );
}

class _StockMovementEditForm extends StatefulWidget {
  const _StockMovementEditForm({
    required this.ingredient,
    required this.movement,
    required this.cubit,
    required this.onDeletePressed,
    super.key,
  });

  final CatalogIngredient ingredient;
  final CatalogStockMovement movement;
  final SaleCubit cubit;
  final VoidCallback onDeletePressed;

  @override
  State<_StockMovementEditForm> createState() => _StockMovementEditFormState();
}

class _StockMovementEditFormState extends State<_StockMovementEditForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _noteController;
  late final TextEditingController _amountController;

  bool get _noteIsRequired =>
      widget.movement.source != CatalogStockMovementSource.refill;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(text: widget.movement.reason ?? '');
    _amountController = TextEditingController(
      text: SrThousandsSeparatorInputFormatter.formatValue(
        widget.movement.valueInRupiah,
        allowDecimal: false,
      ),
    );
  }

  @override
  void dispose() {
    _noteController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  bool validateAndSave() {
    if (!(_formKey.currentState?.validate() ?? false)) return false;
    if (widget.movement.source == CatalogStockMovementSource.refill) {
      final amount = _parseRupiah(_amountController.text);
      if (amount == null || amount <= 0) return false;
      final didUpdate = widget.cubit.updateCatalogIngredientRefill(
        ingredientName: widget.ingredient.name,
        refillDate: widget.movement.createdAt,
        amountInRupiah: amount,
        note: _noteController.text,
      );
      if (!didUpdate) {
        showSrToast(
          context: context,
          message: 'Biaya tidak dapat disimpan karena nilai inventori tersisa tidak cukup.',
          tone: SrFeedbackTone.error,
          leading: const SrIcon(Icons.error_outline_rounded),
        );
      }
      return didUpdate;
    }

    return widget.cubit.updateCatalogIngredientStockMovementNote(
      ingredientName: widget.ingredient.name,
      source: widget.movement.source,
      movementDate: widget.movement.createdAt,
      note: _noteController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final movement = widget.movement;
    final ingredient = widget.ingredient;
    final typeLabel = switch (movement.source) {
      CatalogStockMovementSource.refill => 'Tambah stok',
      CatalogStockMovementSource.stocktake => 'Stock Opname',
      CatalogStockMovementSource.discard => 'Buang stok',
    };
    final changeLabel = switch (movement.direction) {
      CatalogStockMovementDirection.increase =>
        '+${_formatQuantity(movement.quantity)} ${ingredient.unit}',
      CatalogStockMovementDirection.decrease =>
        '−${_formatQuantity(movement.quantity)} ${ingredient.unit}',
      CatalogStockMovementDirection.unchanged => 'Stok tetap',
    };
    final rows = <(String, String, bool)>[
      ('Jenis transaksi', typeLabel, false),
      if (movement.source == CatalogStockMovementSource.stocktake &&
          movement.previousStock != null)
        (
          'Stok sebelum',
          '${_formatQuantity(movement.previousStock!)} ${ingredient.unit}',
          false,
        ),
      if (movement.source == CatalogStockMovementSource.stocktake &&
          movement.actualStock != null)
        (
          'Stok setelah',
          '${_formatQuantity(movement.actualStock!)} ${ingredient.unit}',
          false,
        ),
      if (movement.source != CatalogStockMovementSource.stocktake)
        ('Jumlah', changeLabel, false),
      if (movement.source == CatalogStockMovementSource.stocktake)
        ('Selisih stok', changeLabel, false),
      if (movement.source != CatalogStockMovementSource.refill)
        (
          movement.source == CatalogStockMovementSource.stocktake
              ? 'Nilai penyesuaian'
              : 'Nilai stok dibuang',
          SaleCubit.formatRupiah(movement.valueInRupiah),
          true,
        ),
      if (movement.recordAsExpense)
        (
          'Dompet',
          switch (movement.fundingSource) {
            CatalogStockFundingSource.businessCash => 'Kas Bisnis',
            CatalogStockFundingSource.businessBank => 'Bank Bisnis',
            null => '—',
          },
          false,
        ),
      ('Tanggal', _formatDate(movement.createdAt), false),
    ];
    return Form(
      key: _formKey,
      child: SaleFormColumn(
        includeLeadingGap: true,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, row) in rows.indexed) ...[
                SrListItem(
                  title: row.$1,
                  trailing: Text(
                    row.$2,
                    textAlign: TextAlign.end,
                    style:
                        (row.$3
                                ? SrTypography.actionMedium
                                : SrTypography.bodySmall)
                            .copyWith(color: colors.onSurface),
                  ),
                  size: SrComponentSize.small,
                ),
                if (index < rows.length - 1) const SrDivider(),
              ],
            ],
          ),
          if (movement.source == CatalogStockMovementSource.refill)
            SrTextField(
              controller: _amountController,
              labelText: 'Total biaya (Rp)',
              hintText: 'Masukkan total biaya pembelian',
              semanticLabel: 'Total biaya pembelian dalam rupiah',
              isRequired: true,
              size: SrComponentSize.small,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              inputFormatters: const [
                SrThousandsSeparatorInputFormatter(allowDecimal: false),
              ],
              validator: (value) {
                final amount = _parseRupiah(value ?? '');
                return amount == null || amount <= 0
                    ? 'Total biaya wajib lebih dari nol.'
                    : null;
              },
            ),
          SrTextArea(
            controller: _noteController,
            labelText: _noteIsRequired ? 'Catatan' : 'Catatan (opsional)',
            semanticLabel: _noteIsRequired
                ? 'Catatan wajib diisi'
                : 'Catatan opsional',
            isRequired: _noteIsRequired,
            hintText: 'Tambahkan catatan riwayat stok',
            size: SrComponentSize.small,
            minLines: 2,
            maxLines: 3,
            textInputAction: TextInputAction.done,
            validator: _noteIsRequired
                ? (value) => value == null || value.trim().isEmpty
                      ? 'Catatan wajib diisi.'
                      : null
                : null,
          ),
          Center(
            child: SrIconButton(
              icon: Icons.delete_outline_rounded,
              semanticLabel: 'Hapus riwayat stok',
              variant: SrIconButtonVariant.destructive,
              size: SrComponentSize.small,
              onPressed: widget.onDeletePressed,
            ),
          ),
        ],
      ),
    );
  }
}

// assumption: this chart height keeps the trend and date labels readable in a
// compact stock-management dialog.
const _priceHistoryChartHeight = SrSizing.size96 * 2;
const _priceHistoryTooltipMaxWidth = SrSizing.size96 * 2;
const _initialPriceHistoryCount = 6;

class _StockOverview extends StatefulWidget {
  const _StockOverview({required this.ingredient, required this.cubit});

  final CatalogIngredient ingredient;
  final SaleCubit cubit;

  @override
  State<_StockOverview> createState() => _StockOverviewState();
}

class _StockOverviewState extends State<_StockOverview> {
  var _selectedTabIndex = 0;
  var _showAllPriceHistory = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: SrSpacing.space12),
        SrTabs(
          items: const [
            SrTabItem(label: 'Ringkasan'),
            SrTabItem(label: 'Riwayat stok'),
            SrTabItem(label: 'Riwayat harga'),
          ],
          selectedIndex: _selectedTabIndex,
          semanticLabel: 'Tab pengelolaan stok ${widget.ingredient.name}',
          onChanged: (index) => setState(() => _selectedTabIndex = index),
        ),
        const SizedBox(height: SrSpacing.space12),
        Flexible(
          fit: FlexFit.loose,
          child: SingleChildScrollView(
            key: ValueKey(_selectedTabIndex),
            child: switch (_selectedTabIndex) {
              0 => _StockSummary(ingredient: widget.ingredient),
              1 => _StockMovementHistory(
                ingredient: widget.ingredient,
                cubit: widget.cubit,
              ),
              _ => _StockPriceHistory(
                ingredient: widget.ingredient,
                cubit: widget.cubit,
                showAll: _showAllPriceHistory,
                onToggleShowAll: () => setState(
                  () => _showAllPriceHistory = !_showAllPriceHistory,
                ),
              ),
            },
          ),
        ),
      ],
    );
  }
}

class _StockSummary extends StatelessWidget {
  const _StockSummary({required this.ingredient});

  final CatalogIngredient ingredient;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final statusColors = context.srStatusColors;
    final stockIsLow = ingredient.currentStock <= ingredient.stockAlert;
    final stockIsNearAlert =
        ingredient.stockAlert > 0 &&
        ingredient.currentStock <= ingredient.stockAlert * 2;
    final stockColor = stockIsLow
        ? colors.error
        : stockIsNearAlert
        ? statusColors.warning
        : statusColors.success;
    final stockProgress = ingredient.stockAlert == 0
        ? (ingredient.currentStock > 0 ? 1.0 : 0.0)
        : ingredient.currentStock /
              (ingredient.currentStock + ingredient.stockAlert);
    final cards = [
      SrCard(
        title: 'Stok saat ini',
        subtitle:
            '${_formatQuantity(ingredient.currentStock)} ${ingredient.unit} • '
            '${SaleCubit.formatRupiah(ingredient.averageUnitCostInRupiah)}/${ingredient.unit}',
        layout: SrCardLayout.vertical,
        contentAlignment: SrCardContentAlignment.center,
        visualKind: SrCardVisualKind.iconOnly,
        visual: SrIcon(
          Icons.inventory_2_outlined,
          size: SrIconSize.small,
          color: colors.primary,
        ),
        contentPadding: const EdgeInsets.all(SrSpacing.space8),
        titleStyle: SrTypography.captionMedium.copyWith(
          color: colors.onSurfaceVariant,
        ),
        subtitleStyle: SrTypography.actionMedium.copyWith(
          color: colors.onSurface,
        ),
        semanticLabel:
            'Stok saat ini ${_formatQuantity(ingredient.currentStock)} ${ingredient.unit}, '
            'biaya rata-rata ${SaleCubit.formatRupiah(ingredient.averageUnitCostInRupiah)} per ${ingredient.unit}',
      ),
      SrCard(
        title: 'Nilai inventori',
        subtitle: SaleCubit.formatRupiah(ingredient.inventoryValueInRupiah),
        layout: SrCardLayout.vertical,
        contentAlignment: SrCardContentAlignment.center,
        visualKind: SrCardVisualKind.iconOnly,
        visual: SrIcon(
          Icons.account_balance_wallet_outlined,
          size: SrIconSize.small,
          color: colors.primary,
        ),
        contentPadding: const EdgeInsets.all(SrSpacing.space8),
        titleStyle: SrTypography.captionMedium.copyWith(
          color: colors.onSurfaceVariant,
        ),
        subtitleStyle: SrTypography.actionMedium.copyWith(
          color: colors.onSurface,
        ),
        semanticLabel:
            'Nilai inventori ${SaleCubit.formatRupiah(ingredient.inventoryValueInRupiah)}',
      ),
      SrCard(
        title: 'Nilai terpakai',
        subtitle:
            '${_formatQuantity(ingredient.usedQuantity)} ${ingredient.unit}',
        layout: SrCardLayout.vertical,
        contentAlignment: SrCardContentAlignment.center,
        visualKind: SrCardVisualKind.iconOnly,
        visual: SrIcon(
          Icons.remove_shopping_cart_outlined,
          size: SrIconSize.small,
          color: colors.primary,
        ),
        contentPadding: const EdgeInsets.all(SrSpacing.space8),
        titleStyle: SrTypography.captionMedium.copyWith(
          color: colors.onSurfaceVariant,
        ),
        subtitleStyle: SrTypography.actionMedium.copyWith(
          color: colors.onSurface,
        ),
        semanticLabel:
            'Nilai terpakai ${_formatQuantity(ingredient.usedQuantity)} ${ingredient.unit}',
      ),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var index = 0; index < cards.length; index++) ...[
                if (index > 0) const SizedBox(width: SrSpacing.space8),
                Expanded(child: cards[index]),
              ],
            ],
          ),
        ),
        const SizedBox(height: SrSpacing.space12),
        Semantics(
          label: 'Visualisasi stok ${ingredient.name}',
          value:
              '${_formatQuantity(ingredient.currentStock)} ${ingredient.unit}, '
              'peringatan pada ${_formatQuantity(ingredient.stockAlert)} ${ingredient.unit}',
          child: SizedBox(
            height: SrSizing.size12,
            child: BarChart(
              BarChartData(
                rotationQuarterTurns: 1,
                alignment: BarChartAlignment.center,
                minY: 0,
                maxY: 1,
                barGroups: [
                  BarChartGroupData(
                    x: 0,
                    barRods: [
                      BarChartRodData(
                        toY: stockProgress.clamp(0.0, 1.0).toDouble(),
                        width: SrSizing.size12,
                        color: stockColor,
                        borderRadius: BorderRadius.circular(SrRadii.pill),
                        backDrawRodData: BackgroundBarChartRodData(
                          show: true,
                          toY: 1,
                          color: colors.surfaceContainerHighest,
                        ),
                      ),
                    ],
                  ),
                ],
                titlesData: const FlTitlesData(show: false),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(enabled: false),
              ),
              duration: SrMotion.fast,
              curve: SrMotion.standardCurve,
            ),
          ),
        ),
        const SizedBox(height: SrSpacing.space4),
        Row(
          children: [
            Expanded(
              child: Text(
                'Peringatan saat stok ≤ ${_formatQuantity(ingredient.stockAlert)} ${ingredient.unit}',
                style: SrTypography.bodyExtraSmall.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            Text(
              stockIsLow
                  ? 'Stok menipis'
                  : stockIsNearAlert
                  ? 'Segera isi ulang'
                  : 'Stok aman',
              style: SrTypography.captionMedium.copyWith(color: stockColor),
            ),
          ],
        ),
        const SizedBox(height: SrSpacing.space12),
        Text(
          'Digunakan dalam (${ingredient.usedInMenuItems.length})',
          style: SrTypography.heading5.copyWith(color: colors.onSurface),
        ),
        const SizedBox(height: SrSpacing.space4),
        if (ingredient.usedInMenuItems.isEmpty)
          Text(
            'Belum digunakan dalam resep menu.',
            style: SrTypography.bodySmall.copyWith(
              color: colors.onSurfaceVariant,
            ),
          )
        else
          ...ingredient.usedInMenuItems.indexed.map((entry) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SrListItem(
                  title: entry.$2,
                  leading: const SrIcon(Icons.restaurant_menu_outlined),
                  size: SrComponentSize.small,
                ),
                if (entry.$1 < ingredient.usedInMenuItems.length - 1)
                  const SrDivider(),
              ],
            );
          }),
      ],
    );
  }
}

class _StockMovementHistory extends StatelessWidget {
  const _StockMovementHistory({required this.ingredient, required this.cubit});

  final CatalogIngredient ingredient;
  final SaleCubit cubit;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final history = ingredient.stockHistory;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Riwayat stok (${history.length})',
          style: SrTypography.heading5.copyWith(color: colors.onSurface),
        ),
        const SizedBox(height: SrSpacing.space4),
        if (history.isEmpty)
          Text(
            'Belum ada riwayat stok.',
            style: SrTypography.bodySmall.copyWith(
              color: colors.onSurfaceVariant,
            ),
          )
        else
          ...history.indexed.map((entry) {
            final movement = entry.$2;
            final isIncrease =
                movement.direction == CatalogStockMovementDirection.increase;
            final isDecrease =
                movement.direction == CatalogStockMovementDirection.decrease;
            final quantity = _formatQuantity(movement.quantity);
            final movementTitle = switch (movement.source) {
              CatalogStockMovementSource.refill =>
                '+$quantity ${ingredient.unit}',
              CatalogStockMovementSource.discard =>
                '−$quantity ${ingredient.unit}',
              CatalogStockMovementSource.stocktake =>
                switch (movement.direction) {
                  CatalogStockMovementDirection.increase =>
                    'Stock Opname · +$quantity ${ingredient.unit}',
                  CatalogStockMovementDirection.decrease =>
                    'Stock Opname · −$quantity ${ingredient.unit}',
                  CatalogStockMovementDirection.unchanged =>
                    'Stock Opname · Stok tetap',
                },
            };
            final movementDetails = _formatDate(movement.createdAt);
            final valueSign = isIncrease
                ? '+'
                : isDecrease
                ? '−'
                : '';
            final opensExpenseEditor =
                movement.source == CatalogStockMovementSource.refill &&
                movement.recordAsExpense;
            return CatalogIngredientHistoryItem(
              title: movementTitle,
              subtitle: movementDetails,
              valueLabel:
                  '$valueSign${SaleCubit.formatRupiah(movement.valueInRupiah)}',
              direction: movement.direction,
              semanticLabel: opensExpenseEditor
                  ? 'Edit pengeluaran $movementTitle'
                  : movement.source == CatalogStockMovementSource.refill
                  ? 'Edit pembelian $movementTitle'
                  : 'Edit catatan dan riwayat $movementTitle',
              showDivider: entry.$1 < history.length - 1,
              onTap: () => unawaited(
                opensExpenseEditor
                    ? _showExpenseEditDialog(
                        context: context,
                        cubit: cubit,
                        ingredient: ingredient,
                        movement: movement,
                      )
                    : _showStockMovementEditDialog(
                        context: context,
                        cubit: cubit,
                        ingredient: ingredient,
                        movement: movement,
                      ),
              ),
            );
          }),
      ],
    );
  }
}

class _StockPriceHistory extends StatelessWidget {
  const _StockPriceHistory({
    required this.ingredient,
    required this.cubit,
    required this.showAll,
    required this.onToggleShowAll,
  });

  final CatalogIngredient ingredient;
  final SaleCubit cubit;
  final bool showAll;
  final VoidCallback onToggleShowAll;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final chronologicalEntries = _buildPriceHistoryEntries(
      ingredient.refillHistory,
    );

    if (chronologicalEntries.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: SrSpacing.space32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SrIcon(
              Icons.price_change_outlined,
              size: SrIconSize.extraLarge,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(height: SrSpacing.space12),
            Text(
              'Belum ada riwayat harga',
              textAlign: TextAlign.center,
              style: SrTypography.heading5.copyWith(color: colors.onSurface),
            ),
            const SizedBox(height: SrSpacing.space4),
            Text(
              'Tambahkan stok untuk mulai merekam perubahan harga.',
              textAlign: TextAlign.center,
              style: SrTypography.bodySmall.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    final latest = chronologicalEntries.last;
    final visibleEntries =
        showAll || chronologicalEntries.length <= _initialPriceHistoryCount
        ? chronologicalEntries
        : chronologicalEntries
              .skip(chronologicalEntries.length - _initialPriceHistoryCount)
              .toList(growable: false);
    final currentAverageUnitCost = ingredient.currentStock > 0
        ? ingredient.inventoryValueInRupiah / ingredient.currentStock
        : ingredient.averageUnitCostInRupiah.toDouble();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SrListItem(
          title: 'Harga beli terakhir',
          subtitle:
              '${_formatPurchaseQuantity(latest.refill.quantity)} ${ingredient.unit} · '
              '${_formatUnitPrice(latest.unitPrice)}/${ingredient.unit}',
          trailing: Text(
            SaleCubit.formatRupiah(latest.refill.totalCostInRupiah),
            textAlign: TextAlign.end,
            style: SrTypography.actionMedium.copyWith(color: colors.primary),
          ),
          semanticLabel:
              'Harga beli terakhir ${SaleCubit.formatRupiah(latest.refill.totalCostInRupiah)}, '
              '${_formatPurchaseQuantity(latest.refill.quantity)} ${ingredient.unit}, '
              '${_formatUnitPrice(latest.unitPrice)} per ${ingredient.unit}',
          size: SrComponentSize.small,
        ),
        const SrDivider(),
        SrListItem(
          title: 'HPP rata-rata stok',
          trailing: Text(
            '${_formatUnitPrice(currentAverageUnitCost)}/${ingredient.unit}',
            textAlign: TextAlign.end,
            style: SrTypography.actionMedium.copyWith(color: colors.primary),
          ),
          semanticLabel:
              'HPP rata-rata stok ${_formatUnitPrice(currentAverageUnitCost)} per ${ingredient.unit}',
          size: SrComponentSize.small,
        ),
        const SrDivider(),
        const SizedBox(height: SrSpacing.space16),
        Text(
          'Tren harga per satuan',
          style: SrTypography.heading5.copyWith(color: colors.onSurface),
        ),
        const SizedBox(height: SrSpacing.space16),
        SizedBox(
          height: _priceHistoryChartHeight,
          child: _PriceHistoryChart(
            entries: visibleEntries,
            averageUnitCost: currentAverageUnitCost,
            unit: ingredient.unit,
          ),
        ),
        const SizedBox(height: SrSpacing.space12),
        const Wrap(
          alignment: WrapAlignment.center,
          spacing: SrSpacing.space12,
          runSpacing: SrSpacing.space8,
          children: [
            _PriceHistoryLegendItem(
              label: 'Harga beli / satuan',
              tone: SrFeedbackTone.info,
            ),
            _PriceHistoryLegendItem(
              label: 'HPP rata-rata stok',
              tone: SrFeedbackTone.success,
            ),
          ],
        ),
        const SizedBox(height: SrSpacing.space16),
        const SrDivider(),
        const SizedBox(height: SrSpacing.space12),
        Text(
          'Riwayat pembelian (${chronologicalEntries.length})',
          style: SrTypography.heading5.copyWith(color: colors.onSurface),
        ),
        const SizedBox(height: SrSpacing.space4),
        ...visibleEntries.reversed.indexed.map((entry) {
          final purchase = entry.$2;
          final movement = CatalogStockMovement(
            source: CatalogStockMovementSource.refill,
            direction: CatalogStockMovementDirection.increase,
            quantity: purchase.refill.quantity,
            valueInRupiah: purchase.refill.totalCostInRupiah,
            createdAt: purchase.refill.createdAt,
            reason: purchase.refill.reason,
            recordAsExpense: purchase.refill.recordAsExpense,
            fundingSource: purchase.refill.fundingSource,
          );
          final quantityLabel =
              '${_formatPurchaseQuantity(purchase.refill.quantity)} ${ingredient.unit}';
          final unitPriceLabel =
              '${_formatUnitPrice(purchase.unitPrice)}/${ingredient.unit}';
          return CatalogIngredientHistoryItem(
            title: '+$quantityLabel',
            subtitle:
                '${_formatDate(purchase.refill.createdAt)} · $unitPriceLabel',
            valueLabel:
                '+${SaleCubit.formatRupiah(purchase.refill.totalCostInRupiah)}',
            direction: CatalogStockMovementDirection.increase,
            semanticLabel: [
              _formatDate(purchase.refill.createdAt),
              '+${SaleCubit.formatRupiah(purchase.refill.totalCostInRupiah)}',
              quantityLabel,
              'Harga per satuan $unitPriceLabel',
            ].join(', '),
            showDivider: entry.$1 < visibleEntries.length - 1,
            onTap: () => unawaited(
              purchase.refill.recordAsExpense
                  ? _showExpenseEditDialog(
                      context: context,
                      cubit: cubit,
                      ingredient: ingredient,
                      movement: movement,
                    )
                  : _showStockMovementEditDialog(
                      context: context,
                      cubit: cubit,
                      ingredient: ingredient,
                      movement: movement,
                    ),
            ),
          );
        }),
        if (chronologicalEntries.length > _initialPriceHistoryCount) ...[
          const SizedBox(height: SrSpacing.space8),
          Center(
            child: SrButton(
              label: showAll ? 'Tampilkan 6 terakhir' : 'Lihat semua',
              size: SrComponentSize.small,
              variant: SrButtonVariant.tertiary,
              onPressed: onToggleShowAll,
            ),
          ),
        ],
      ],
    );
  }
}

class _PriceHistoryChart extends StatelessWidget {
  const _PriceHistoryChart({
    required this.entries,
    required this.averageUnitCost,
    required this.unit,
  });

  final List<_PriceHistoryEntry> entries;
  final double averageUnitCost;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final averageColor = context.srStatusColors.success;
    // Inset end points so their strokes stay within the chart bounds.
    final minX = entries.length == 1 ? -0.5 : -0.1;
    final maxX = entries.length == 1 ? 0.5 : entries.length - 0.9;
    final purchaseSpots = [
      for (final entry in entries.indexed)
        FlSpot(entry.$1.toDouble(), entry.$2.unitPrice),
    ];
    final values = [
      averageUnitCost,
      ...entries.map((entry) => entry.unitPrice),
    ];
    final lowestValue = values.reduce(
      (first, next) => first < next ? first : next,
    );
    final highestValue = values.reduce(
      (first, next) => first > next ? first : next,
    );
    final valueRange = math.max(
      highestValue - lowestValue,
      math.max(highestValue * 0.1, 1.0),
    );
    final rawInterval = valueRange / 3;
    final magnitude = math.pow(10, (math.log(rawInterval) / math.ln10).floor());
    final normalizedInterval = rawInterval / magnitude;
    final yInterval =
        (normalizedInterval <= 1
            ? 1
            : normalizedInterval <= 2
            ? 2
            : normalizedInterval <= 5
            ? 5
            : 10) *
        magnitude.toDouble();
    final minY = math.max(
      0.0,
      ((lowestValue - yInterval * 0.1) / yInterval).floor() * yInterval,
    );
    final maxY =
        ((highestValue + yInterval * 0.1) / yInterval).ceil() * yInterval;
    final middleIndex = (entries.length - 1) ~/ 2;

    return Semantics(
      label: 'Grafik riwayat harga ${unit.toLowerCase()}',
      value:
          '${entries.length} pembelian, HPP rata-rata ${_formatUnitPrice(averageUnitCost)} per $unit',
      child: LineChart(
        LineChartData(
          minX: minX,
          maxX: maxX,
          minY: minY,
          maxY: maxY,
          lineBarsData: [
            LineChartBarData(
              spots: purchaseSpots,
              color: colors.primary,
              barWidth: SrSpacing.space2,
              isCurved: true,
              curveSmoothness: 0.28,
              preventCurveOverShooting: true,
              preventCurveOvershootingThreshold: 0,
              isStrokeCapRound: true,
              isStrokeJoinRound: true,
              belowBarData: BarAreaData(
                show: true,
                color: colors.primary.withValues(alpha: 0.12),
              ),
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, percent, barData, index) =>
                    FlDotCirclePainter(
                      radius: SrSizing.size4,
                      color: colors.primary,
                      strokeWidth: SrSpacing.space2,
                      strokeColor: colors.surface,
                    ),
              ),
            ),
          ],
          extraLinesData: ExtraLinesData(
            extraLinesOnTop: false,
            horizontalLines: [
              HorizontalLine(
                y: averageUnitCost,
                color: averageColor,
                strokeWidth: SrBorders.focus,
                dashArray: [SrSpacing.space4.round(), SrSpacing.space4.round()],
              ),
            ],
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: SrSizing.size64,
                interval: yInterval,
                getTitlesWidget: (value, meta) => SideTitleWidget(
                  meta: meta,
                  space: SrSpacing.space8,
                  child: Text(
                    'Rp${SrThousandsSeparatorInputFormatter.formatValue(value)}',
                    maxLines: 1,
                    style: SrTypography.bodyExtraSmall.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: SrSizing.size32,
                interval: 1,
                minIncluded: false,
                maxIncluded: false,
                getTitlesWidget: (value, meta) {
                  final index = value.round();
                  if (value != index.toDouble() ||
                      index < 0 ||
                      index >= entries.length ||
                      (index != 0 &&
                          index != entries.length - 1 &&
                          (entries.length < 5 || index != middleIndex))) {
                    return const SizedBox.shrink();
                  }
                  return SideTitleWidget(
                    meta: meta,
                    space: SrSpacing.space12,
                    fitInside: SideTitleFitInsideData.fromTitleMeta(
                      meta,
                      distanceFromEdge: SrSpacing.none,
                    ),
                    child: Text(
                      _formatShortDate(entries[index].refill.createdAt),
                      maxLines: 1,
                      style: SrTypography.bodyExtraSmall.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: yInterval,
            getDrawingHorizontalLine: (_) => FlLine(
              color: colors.outlineVariant,
              strokeWidth: SrBorders.thin,
            ),
          ),
          borderData: FlBorderData(show: false),
          lineTouchData: LineTouchData(
            touchSpotThreshold: SrSizing.size16,
            touchTooltipData: LineTouchTooltipData(
              tooltipPadding: const EdgeInsets.all(SrSpacing.space8),
              tooltipBorderRadius: BorderRadius.circular(SrRadii.small),
              tooltipMargin: SrSpacing.space8,
              maxContentWidth: _priceHistoryTooltipMaxWidth,
              fitInsideHorizontally: true,
              fitInsideVertically: true,
              getTooltipColor: (_) => colors.surfaceContainerHighest,
              tooltipBorder: BorderSide(color: colors.outlineVariant),
              getTooltipItems: (touchedSpots) => [
                for (final spot in touchedSpots)
                  if (spot.barIndex != 0)
                    null
                  else
                    LineTooltipItem(
                      '${_formatDate(entries[spot.spotIndex].refill.createdAt)}\n'
                      'Harga beli: ${SaleCubit.formatRupiah(entries[spot.spotIndex].refill.totalCostInRupiah)}\n'
                      'Jumlah: ${_formatPurchaseQuantity(entries[spot.spotIndex].refill.quantity)} $unit\n'
                      'Per satuan: ${_formatUnitPrice(entries[spot.spotIndex].unitPrice)}/$unit',
                      SrTypography.bodySmall.copyWith(color: colors.onSurface),
                      textAlign: TextAlign.start,
                    ),
              ],
            ),
          ),
        ),
        duration: SrMotion.fast,
        curve: SrMotion.standardCurve,
      ),
    );
  }
}

class _PriceHistoryLegendItem extends StatelessWidget {
  const _PriceHistoryLegendItem({required this.label, required this.tone});

  final String label;
  final SrFeedbackTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SrBadge.dot(tone: tone, semanticLabel: label),
        const SizedBox(width: SrSpacing.space4),
        Text(
          label,
          style: SrTypography.bodySmall.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

final class _PriceHistoryEntry {
  const _PriceHistoryEntry({required this.refill, required this.unitPrice});

  final CatalogStockRefill refill;
  final double unitPrice;
}

List<_PriceHistoryEntry> _buildPriceHistoryEntries(
  List<CatalogStockRefill> refills,
) {
  final sortedRefills = refills.indexed.toList()
    ..sort((first, second) {
      final dateComparison = first.$2.createdAt.compareTo(second.$2.createdAt);
      return dateComparison != 0
          ? dateComparison
          : first.$1.compareTo(second.$1);
    });

  return List<_PriceHistoryEntry>.unmodifiable([
    for (var index = 0; index < sortedRefills.length; index++)
      _PriceHistoryEntry(
        refill: sortedRefills[index].$2,
        unitPrice:
            sortedRefills[index].$2.totalCostInRupiah /
            sortedRefills[index].$2.quantity,
      ),
  ]);
}

String _formatPurchaseQuantity(double quantity) =>
    SrThousandsSeparatorInputFormatter.formatValue(quantity);

String _formatUnitPrice(double value) {
  final fixed = value.toStringAsFixed(2).split('.');
  final integerPart = SrThousandsSeparatorInputFormatter.formatValue(
    int.parse(fixed.first),
    allowDecimal: false,
  );
  return 'Rp$integerPart,${fixed.last}';
}

String _formatShortDate(DateTime date) {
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
  return '${date.day} ${months[date.month - 1]}';
}

class _CatalogIngredientExpenseEditForm extends StatefulWidget {
  const _CatalogIngredientExpenseEditForm({
    required this.cubit,
    required this.ingredient,
    required this.movement,
    required this.onDeletePressed,
    super.key,
  });

  final SaleCubit cubit;
  final CatalogIngredient ingredient;
  final CatalogStockMovement movement;
  final VoidCallback onDeletePressed;

  @override
  State<_CatalogIngredientExpenseEditForm> createState() =>
      _CatalogIngredientExpenseEditFormState();
}

class _CatalogIngredientExpenseEditFormState
    extends State<_CatalogIngredientExpenseEditForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: SrThousandsSeparatorInputFormatter.formatValue(
        widget.movement.valueInRupiah,
        allowDecimal: false,
      ),
    );
    _noteController = TextEditingController(text: widget.movement.reason ?? '');
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  bool validateAndSave() {
    if (!(_formKey.currentState?.validate() ?? false)) return false;
    final amount = _parseRupiah(_amountController.text);
    if (amount == null) return false;
    final didUpdate = widget.cubit.updateCatalogIngredientExpense(
      ingredientName: widget.ingredient.name,
      refillDate: widget.movement.createdAt,
      amountInRupiah: amount,
      note: _noteController.text,
    );
    if (!didUpdate) {
      showSrToast(
        context: context,
        message: 'Biaya tidak dapat disimpan karena nilai inventori tersisa tidak cukup.',
        tone: SrFeedbackTone.error,
        leading: const SrIcon(Icons.error_outline_rounded),
      );
    }
    return didUpdate;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final walletLabel = switch (widget.movement.fundingSource) {
      CatalogStockFundingSource.businessCash => 'Kas Bisnis',
      CatalogStockFundingSource.businessBank => 'Bank Bisnis',
      null => '—',
    };

    return Form(
      key: _formKey,
      child: SaleFormColumn(
        includeLeadingGap: true,
        children: [
          SrTextField(
            controller: _amountController,
            labelText: 'Jumlah (Rp)',
            hintText: 'Masukkan jumlah pengeluaran',
            semanticLabel: 'Jumlah pengeluaran dalam rupiah',
            isRequired: true,
            size: SrComponentSize.small,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            inputFormatters: const [
              SrThousandsSeparatorInputFormatter(allowDecimal: false),
            ],
            validator: (value) {
              final amount = _parseRupiah(value ?? '');
              return amount == null || amount <= 0
                  ? 'Jumlah pengeluaran wajib lebih dari nol.'
                  : null;
            },
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SrListItem(
                title: 'Dompet',
                trailing: Text(
                  walletLabel,
                  style: SrTypography.bodySmall.copyWith(
                    color: colors.onSurface,
                  ),
                ),
                size: SrComponentSize.small,
              ),
              const SrDivider(),
              SrListItem(
                title: 'Tanggal',
                trailing: Text(
                  _formatDate(widget.movement.createdAt),
                  style: SrTypography.bodySmall.copyWith(
                    color: colors.onSurface,
                  ),
                ),
                size: SrComponentSize.small,
              ),
            ],
          ),
          SrTextArea(
            controller: _noteController,
            labelText: 'Catatan (opsional)',
            hintText: 'Tambahkan catatan pengeluaran',
            semanticLabel: 'Catatan pengeluaran, opsional',
            size: SrComponentSize.small,
            minLines: 2,
            maxLines: 3,
            textInputAction: TextInputAction.done,
          ),
          Center(
            child: SrIconButton(
              icon: Icons.delete_outline_rounded,
              semanticLabel: 'Hapus pengeluaran',
              variant: SrIconButtonVariant.destructive,
              size: SrComponentSize.small,
              onPressed: widget.onDeletePressed,
            ),
          ),
        ],
      ),
    );
  }
}

class _CatalogIngredientStockActionForm extends StatefulWidget {
  const _CatalogIngredientStockActionForm({
    required this.ingredient,
    required this.cubit,
    required this.action,
    super.key,
  });

  final CatalogIngredient ingredient;
  final SaleCubit cubit;
  final _StockAction action;

  @override
  State<_CatalogIngredientStockActionForm> createState() =>
      _CatalogIngredientStockActionFormState();
}

class _CatalogIngredientStockActionFormState
    extends State<_CatalogIngredientStockActionForm> {
  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  final _costController = TextEditingController();
  final _addReasonController = TextEditingController();
  final _stocktakeController = TextEditingController();
  final _stocktakeReasonController = TextEditingController();
  final _discardController = TextEditingController();
  final _discardReasonController = TextEditingController();
  _DiscardReason? _discardReasonSelection;
  bool _showDiscardReasonError = false;
  DateTime _stockDate = DateTime.now();
  bool _recordAsExpense = false;
  bool _showFundingSourceError = false;
  CatalogStockFundingSource? _fundingSource;

  @override
  void initState() {
    super.initState();
    _stocktakeController.text = SrThousandsSeparatorInputFormatter.formatValue(
      widget.ingredient.currentStock,
    );
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _costController.dispose();
    _addReasonController.dispose();
    _stocktakeController.dispose();
    _stocktakeReasonController.dispose();
    _discardController.dispose();
    _discardReasonController.dispose();
    super.dispose();
  }

  bool validateAndApply() {
    if (!(_formKey.currentState?.validate() ?? false)) return false;

    if (widget.action == _StockAction.discard &&
        _discardReasonSelection == null) {
      setState(() => _showDiscardReasonError = true);
      return false;
    }

    if (widget.action == _StockAction.add &&
        _recordAsExpense &&
        _fundingSource == null) {
      setState(() => _showFundingSourceError = true);
      return false;
    }

    final ingredientName = widget.ingredient.name;
    return switch (widget.action) {
      _StockAction.add => widget.cubit.addCatalogIngredientStock(
        ingredientName: ingredientName,
        quantity: _parseQuantity(_quantityController.text)!,
        totalCostInRupiah: _parseRupiah(_costController.text)!,
        transactionDate: _stockDate,
        recordAsExpense: _recordAsExpense,
        fundingSource: _fundingSource,
        reason: _addReasonController.text,
      ),
      _StockAction.stocktake => widget.cubit.setCatalogIngredientStock(
        ingredientName: ingredientName,
        actualStock: _parseQuantity(_stocktakeController.text)!,
        reason: _stocktakeReasonController.text.trim(),
      ),
      _StockAction.discard => widget.cubit.discardCatalogIngredientStock(
        ingredientName: ingredientName,
        quantity: _parseQuantity(_discardController.text)!,
        reason: _discardReasonSelection == _DiscardReason.other
            ? _discardReasonController.text.trim()
            : _discardReasonSelection!.label,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: switch (widget.action) {
        _StockAction.add => _buildAddStockFields(),
        _StockAction.stocktake => _buildStocktakeFields(),
        _StockAction.discard => _buildDiscardFields(),
      },
    );
  }

  Widget _buildAddStockFields() {
    final ingredient = widget.ingredient;
    return SaleFormColumn(
      includeLeadingGap: true,
      children: [
        SrTextField(
          controller: _quantityController,
          labelText: 'Jumlah stok (${ingredient.unit})',
          hintText: 'Masukkan jumlah yang ditambahkan',
          isRequired: true,
          semanticLabel:
              'Jumlah stok yang ditambahkan dalam ${ingredient.unit}',
          size: SrComponentSize.small,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
          inputFormatters: const [SrThousandsSeparatorInputFormatter()],
          validator: (value) => _validatePositiveQuantity(
            value,
            emptyMessage: 'Jumlah stok wajib diisi.',
          ),
        ),
        SrTextField(
          controller: _costController,
          labelText: 'Total biaya',
          hintText: 'Masukkan total biaya pembelian',
          helperText: 'Digunakan untuk menghitung biaya rata-rata per satuan.',
          isRequired: true,
          semanticLabel: 'Total biaya pembelian stok',
          size: SrComponentSize.small,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          inputFormatters: const [
            SrThousandsSeparatorInputFormatter(allowDecimal: false),
          ],
          validator: (value) {
            final cost = _parseRupiah(value ?? '');
            return cost == null || cost <= 0
                ? 'Total biaya wajib lebih dari nol.'
                : null;
          },
        ),
        SrToggle(
          value: _recordAsExpense,
          label: 'Catat Juga Sebagai Pengeluaran',
          semanticLabel: 'Catat pembelian stok sebagai pengeluaran',
          onChanged: (value) => setState(() {
            _recordAsExpense = value;
            _showFundingSourceError = false;
            if (!value) _fundingSource = null;
          }),
        ),
        if (_recordAsExpense)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(text: 'Sumber dana'),
                    TextSpan(
                      text: ' *',
                      style: SrTypography.actionMedium.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ),
                style: SrTypography.actionMedium.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: SrSpacing.space16),
              Wrap(
                spacing: SrSpacing.space8,
                runSpacing: SrSpacing.space8,
                children: [
                  SrFilter(
                    label: 'Kas Bisnis',
                    selected:
                        _fundingSource ==
                        CatalogStockFundingSource.businessCash,
                    semanticLabel: 'Sumber dana kas bisnis',
                    onSelected: (selected) {
                      if (!selected) return;
                      setState(() {
                        _fundingSource = CatalogStockFundingSource.businessCash;
                        _showFundingSourceError = false;
                      });
                    },
                  ),
                  SrFilter(
                    label: 'Bank Bisnis',
                    selected:
                        _fundingSource ==
                        CatalogStockFundingSource.businessBank,
                    semanticLabel: 'Sumber dana bank bisnis',
                    onSelected: (selected) {
                      if (!selected) return;
                      setState(() {
                        _fundingSource = CatalogStockFundingSource.businessBank;
                        _showFundingSourceError = false;
                      });
                    },
                  ),
                ],
              ),
              if (_showFundingSourceError) ...[
                const SizedBox(height: SrSpacing.space4),
                Text(
                  'Pilih sumber dana.',
                  style: SrTypography.bodyExtraSmall.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ],
            ],
          ),
        SrDatePickerField(
          labelText: 'Tanggal',
          semanticLabel: 'Tanggal pencatatan stok',
          selectedDate: _stockDate,
          size: SrComponentSize.small,
          onChanged: (date) => setState(() => _stockDate = date),
        ),
        SrTextArea(
          controller: _addReasonController,
          labelText: 'Catatan (opsional)',
          hintText: 'Contoh: pembelian stok mingguan',
          semanticLabel: 'Catatan penambahan stok, opsional',
          size: SrComponentSize.small,
          minLines: 2,
          maxLines: 3,
          textInputAction: TextInputAction.done,
        ),
      ],
    );
  }

  Widget _buildStocktakeFields() {
    final ingredient = widget.ingredient;
    return SaleFormColumn(
      includeLeadingGap: true,
      children: [
        SrTextField(
          controller: _stocktakeController,
          labelText: 'Stok aktual (${ingredient.unit})',
          hintText: 'Masukkan hasil perhitungan fisik',
          helperText: 'Stok akan disesuaikan dengan hasil opname.',
          semanticLabel: 'Stok aktual hasil opname dalam ${ingredient.unit}',
          isRequired: true,
          size: SrComponentSize.small,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
          inputFormatters: const [SrThousandsSeparatorInputFormatter()],
          validator: (value) {
            final quantity = _parseQuantity(value ?? '');
            return quantity == null || quantity < 0
                ? 'Masukkan jumlah stok yang valid.'
                : null;
          },
        ),
        SrTextArea(
          controller: _stocktakeReasonController,
          labelText: 'Catatan',
          hintText: 'Jelaskan hasil stock opname',
          semanticLabel: 'Catatan stock opname',
          isRequired: true,
          size: SrComponentSize.small,
          minLines: 2,
          maxLines: 3,
          textInputAction: TextInputAction.done,
          validator: (value) =>
              value?.trim().isNotEmpty == true ? null : 'Catatan wajib diisi.',
        ),
      ],
    );
  }

  Widget _buildDiscardFields() {
    final ingredient = widget.ingredient;
    return SaleFormColumn(
      includeLeadingGap: true,
      children: [
        SrTextField(
          controller: _discardController,
          labelText: 'Jumlah dibuang (${ingredient.unit})',
          hintText: 'Masukkan jumlah stok yang dibuang',
          semanticLabel: 'Jumlah stok yang dibuang dalam ${ingredient.unit}',
          isRequired: true,
          size: SrComponentSize.small,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
          inputFormatters: const [SrThousandsSeparatorInputFormatter()],
          validator: (value) {
            final validation = _validatePositiveQuantity(
              value,
              emptyMessage: 'Jumlah stok wajib diisi.',
            );
            if (validation != null) return validation;
            final quantity = _parseQuantity(value ?? '')!;
            return quantity > ingredient.currentStock
                ? 'Jumlah melebihi stok saat ini.'
                : null;
          },
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  const TextSpan(text: 'Alasan'),
                  TextSpan(
                    text: ' *',
                    style: SrTypography.actionMedium.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ),
              style: SrTypography.actionMedium.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: SrSpacing.space16),
            Wrap(
              spacing: SrSpacing.space8,
              runSpacing: SrSpacing.space8,
              children: _DiscardReason.values
                  .map((reason) {
                    return SrFilter(
                      label: reason.label,
                      selected: _discardReasonSelection == reason,
                      semanticLabel: 'Alasan buang stok: ${reason.label}',
                      onSelected: (selected) {
                        if (!selected) return;
                        setState(() {
                          _discardReasonSelection = reason;
                          _showDiscardReasonError = false;
                        });
                      },
                    );
                  })
                  .toList(growable: false),
            ),
            if (_showDiscardReasonError) ...[
              const SizedBox(height: SrSpacing.space4),
              Text(
                'Pilih alasan pembuangan stok.',
                style: SrTypography.bodyExtraSmall.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
          ],
        ),
        if (_discardReasonSelection == _DiscardReason.other)
          SrTextArea(
            controller: _discardReasonController,
            labelText: 'Catatan',
            hintText: 'Jelaskan alasan pembuangan stok',
            semanticLabel: 'Catatan alasan pembuangan stok',
            isRequired: true,
            size: SrComponentSize.small,
            minLines: 2,
            maxLines: 3,
            textInputAction: TextInputAction.done,
            validator: (value) => value?.trim().isNotEmpty == true
                ? null
                : 'Catatan wajib diisi.',
          ),
      ],
    );
  }
}

String? _validatePositiveQuantity(
  String? value, {
  required String emptyMessage,
}) {
  if (value?.trim().isEmpty ?? true) return emptyMessage;
  final quantity = _parseQuantity(value ?? '');
  return quantity == null || quantity <= 0
      ? 'Masukkan jumlah yang lebih dari nol.'
      : null;
}

double? _parseQuantity(String value) {
  return SrThousandsSeparatorInputFormatter.parseDecimal(value);
}

int? _parseRupiah(String value) =>
    SrThousandsSeparatorInputFormatter.parseInteger(value);

String _formatQuantity(double value) => value == value.truncateToDouble()
    ? value.toInt().toString()
    : value
          .toStringAsFixed(2)
          .replaceFirst(RegExp(r'0+$'), '')
          .replaceFirst(RegExp(r'\.$'), '');

String _formatDate(DateTime value) {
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
  final hour = value.hour.toString().padLeft(2, '0');
  final minute = value.minute.toString().padLeft(2, '0');
  return '${value.day} ${months[value.month - 1]} ${value.year}, $hour.$minute';
}
