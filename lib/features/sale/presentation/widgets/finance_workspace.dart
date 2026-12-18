import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:sr_pos/core/design_system/design_system.dart';
import 'package:sr_pos/features/sale/domain/models/finance_entry.dart';
import 'package:sr_pos/features/sale/presentation/view_models/sale_cubit.dart';
import 'package:sr_pos/features/sale/presentation/view_models/sale_ui_state.dart';
import 'package:sr_pos/features/sale/presentation/widgets/sale_form_column.dart';

// Screen-specific constraints; component density still comes from core.
const _financeDialogMaxWidth = 480.0;
const _financeWideBreakpoint = 880.0;
const _financeChartHeight = 200.0;
const _financePeriodWidth = 156.0;
const _financeFilterWidth = 164.0;

enum _FinanceSection { overview, transactions }

class FinanceWorkspace extends StatefulWidget {
  const FinanceWorkspace({required this.state, required this.cubit, super.key});

  final SaleUiState state;
  final SaleCubit cubit;

  @override
  State<FinanceWorkspace> createState() => _FinanceWorkspaceState();
}

class _FinanceWorkspaceState extends State<FinanceWorkspace> {
  late final TextEditingController _searchController;
  var _section = _FinanceSection.overview;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: widget.state.financeSearchQuery,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant FinanceWorkspace oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state.financeSearchQuery != _searchController.text) {
      _searchController.value = TextEditingValue(
        text: widget.state.financeSearchQuery,
        selection: TextSelection.collapsed(
          offset: widget.state.financeSearchQuery.length,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final summary = state.financeSummary;
    final textScale =
        MediaQuery.textScalerOf(context)
            .scale(SrTypography.bodyMedium.fontSize!) /
        SrTypography.bodyMedium.fontSize!;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(SrSpacing.space16),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: SrSpacing.space16,
                  runSpacing: SrSpacing.space8,
                  children: [
                    Text('Keuangan', style: SrTypography.heading2),
                    SizedBox(
                      width: _financePeriodWidth * textScale,
                      child: SrDropdown<FinancePeriod>(
                        value: state.financePeriod,
                        items: [
                          for (final period in FinancePeriod.values)
                            SrDropdownItem(value: period, label: period.label),
                        ],
                        compact: true,
                        size: SrComponentSize.small,
                        semanticLabel: 'Periode keuangan',
                        onChanged: (value) {
                          if (value != null) {
                            widget.cubit.setFinancePeriod(value);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SrSpacing.space8),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: SrSpacing.space8,
                  runSpacing: SrSpacing.space8,
                  children: [
                    Text(
                      'Pantau uang masuk, uang keluar, dan hasil usaha',
                      style: SrTypography.bodySmall.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    SrButton(
                      label: 'Tambah transaksi',
                      size: SrComponentSize.small,
                      leadingIcon: const SrIcon(Icons.add_rounded),
                      onPressed: () => _showEntryDialog(context),
                    ),
                  ],
                ),
                const SizedBox(height: SrSpacing.space16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final cards = [
                      for (final wallet in FinanceWallet.values)
                        SrCard(
                          title: wallet.label,
                          titleStyle: SrTypography.bodySmall,
                          metadata: Text(
                            _formatRupiah(
                              wallet == FinanceWallet.cash
                                  ? summary.walletCashInRupiah
                                  : summary.walletBankInRupiah,
                            ),
                            style: SrTypography.heading4,
                          ),
                          trailing: _financeInfoButton(
                            label: 'Informasi ${wallet.label}',
                            message: 'Saldo ini berasal dari seluruh transaksi, bukan hanya periode yang dipilih.',
                          ),
                          contentPadding: const EdgeInsets.all(
                            SrSpacing.space12,
                          ),
                          onTap: () => _showWalletDialog(context, wallet),
                          semanticLabel:
                              'Lihat saldo dan riwayat ${wallet.label}',
                        ),
                    ];
                    if (constraints.maxWidth < _financeDialogMaxWidth / 2) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          cards.first,
                          const SizedBox(height: SrSpacing.space8),
                          cards.last,
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: cards.first),
                        const SizedBox(width: SrSpacing.space8),
                        Expanded(child: cards.last),
                      ],
                    );
                  },
                ),
                SrContentSwitcher<_FinanceSection>(
                  items: const [
                    SrContentSwitcherItem(
                      value: _FinanceSection.overview,
                      label: 'Ringkasan',
                    ),
                    SrContentSwitcherItem(
                      value: _FinanceSection.transactions,
                      label: 'Transaksi',
                    ),
                  ],
                  selectedValue: _section,
                  size: SrComponentSize.small,
                  semanticLabel: 'Tampilan keuangan',
                  onChanged: (value) => setState(() => _section = value),
                ),
                const SizedBox(height: SrSpacing.space16),
                if (_section == _FinanceSection.overview)
                  _buildOverview(context)
                else ...[
                  SrSearchBar(
                    controller: _searchController,
                    placeholder: 'Cari transaksi, dompet, atau catatan',
                    semanticLabel: 'Cari transaksi keuangan',
                    clearButtonTooltip: 'Hapus pencarian',
                    size: SrComponentSize.small,
                    onChanged: widget.cubit.setFinanceSearchQuery,
                  ),
                  const SizedBox(height: SrSpacing.space8),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: SrSpacing.space8,
                    runSpacing: SrSpacing.space8,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${state.visibleFinanceEntries.length} transaksi',
                            style: SrTypography.bodySmall,
                          ),
                          const SizedBox(width: SrSpacing.space4),
                          _financeInfoButton(
                            label: 'Informasi transaksi',
                            message: 'Kasir dan Stok dibuat otomatis. Transaksi Manual dapat diedit atau dihapus.',
                          ),
                        ],
                      ),
                      SizedBox(
                        width: _financeFilterWidth * textScale,
                        child: SrDropdown<FinanceEntryFilter>(
                          value: state.financeFilter,
                          items: [
                            for (final filter in FinanceEntryFilter.values)
                              SrDropdownItem(
                                value: filter,
                                label: filter.label,
                              ),
                          ],
                          compact: true,
                          size: SrComponentSize.small,
                          semanticLabel: 'Jenis transaksi yang ditampilkan',
                          onChanged: (value) {
                            if (value != null) {
                              widget.cubit.setFinanceFilter(value);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  if (state.visibleFinanceEntries.isEmpty) ...[
                    const SizedBox(height: SrSpacing.space12),
                    _FinanceEmptyState(
                      title: state.financeEntries.isEmpty
                          ? 'Belum ada transaksi'
                          : 'Transaksi tidak ditemukan',
                      message: state.financeEntries.isEmpty
                          ? 'Penjualan kasir dan pembelian stok yang dicatat sebagai pengeluaran tampil otomatis di sini.'
                          : 'Coba ubah periode, jenis transaksi, atau pencarian.',
                      onAddPressed: state.financeEntries.isEmpty
                          ? () => _showEntryDialog(context)
                          : null,
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
        if (_section == _FinanceSection.transactions)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              SrSpacing.space16,
              0,
              SrSpacing.space16,
              SrSpacing.space16,
            ),
            sliver: SliverList.separated(
              itemCount: state.visibleFinanceEntries.length,
              itemBuilder: (context, index) {
                final entry = state.visibleFinanceEntries[index];
                return _FinanceEntryRow(
                  entry: entry,
                  onTap: () => _showEntryDialog(context, entry: entry),
                );
              },
              separatorBuilder: (context, index) => const SrDivider(),
            ),
          ),
      ],
    );
  }

  Widget _buildOverview(BuildContext context) {
    final summary = widget.state.financeSummary;
    final cashSession = _FinanceCashSessionCard(
      session: widget.state.activeFinanceCashSession,
      latestClosedSession: widget.state.financeCashSessions.firstOrNull,
      expectedCashInRupiah: widget.cubit.expectedFinanceCashInRupiah(),
      onOpen: () => _showOpenCashDialog(context),
      onCashIn: () => _showCashMovementDialog(context, true),
      onCashOut: () => _showCashMovementDialog(context, false),
      onClose: () => _showCloseCashDialog(context),
    );
    final cashflow = SrCard(
      title: 'Uang masuk & keluar',
      trailing: _financeInfoButton(
        label: 'Informasi uang masuk dan keluar',
        message: 'Semua menampilkan seluruh arus. Operasional berisi kegiatan usaha, Pendanaan berisi modal dan pinjaman.',
      ),
      contentPadding: const EdgeInsets.all(SrSpacing.space16),
      metadata: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SrSummaryRow(
            label: 'Penjualan',
            value: _formatRupiah(summary.salesRevenueInRupiah),
            valueColor: Theme.of(context).colorScheme.primary,
          ),
          SrSummaryRow(
            label: 'Pemasukan lain',
            value: _formatRupiah(summary.cashflowOtherIncomeInRupiah),
            valueColor: context.srStatusColors.success,
          ),
          SrSummaryRow(
            label: 'Uang keluar',
            value: _formatRupiah(summary.expenseInRupiah),
            valueColor: context.srStatusColors.warning,
            supportingText: 'Stok, operasional, dan pendanaan',
          ),
          const SrDivider(),
          SrSummaryRow(
            label: 'Kas bersih',
            value: _formatRupiah(summary.balanceInRupiah),
            supportingText: 'Uang masuk dikurangi uang keluar',
            valueColor: summary.balanceInRupiah < 0
                ? Theme.of(context).colorScheme.error
                : context.srStatusColors.success,
          ),
          const SizedBox(height: SrSpacing.space8),
          Text('Uang keluar terdiri dari', style: SrTypography.actionMedium),
          SrSummaryRow(
            label: 'Belanja stok',
            value: _formatRupiah(summary.inventoryOutflowInRupiah),
          ),
          SrSummaryRow(
            label: 'Operasional',
            value: _formatRupiah(summary.operatingExpenseInRupiah),
          ),
          SrSummaryRow(
            label: 'Pengambilan pemilik',
            value: _formatRupiah(summary.ownerWithdrawalInRupiah),
          ),
          SrSummaryRow(
            label: 'Pelunasan pokok',
            value: _formatRupiah(summary.loanRepaymentInRupiah),
          ),
          const SizedBox(height: SrSpacing.space16),
          SrContentSwitcher<FinanceChartMode>(
            items: [
              for (final mode in FinanceChartMode.values)
                SrContentSwitcherItem(value: mode, label: mode.label),
            ],
            selectedValue: widget.state.financeChartMode,
            size: SrComponentSize.small,
            semanticLabel: 'Mode grafik arus kas',
            onChanged: widget.cubit.setFinanceChartMode,
          ),
          const SizedBox(height: SrSpacing.space12),
          if (summary.trend.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: SrSpacing.space24),
              child: Column(
                children: [
                  SrIcon(
                    Icons.insert_chart_outlined_rounded,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: SrSpacing.space8),
                  Text(
                    'Belum ada arus kas pada mode ini',
                    textAlign: TextAlign.center,
                    style: SrTypography.bodySmall,
                  ),
                ],
              ),
            )
          else
            _FinanceCashflowChart(
              points: summary.trend,
              mode: widget.state.financeChartMode,
            ),
        ],
      ),
    );
    final analysis = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FinanceProfitPanel(summary: summary),
        const SizedBox(height: SrSpacing.space16),
        SrCard(
          title: 'Uang keluar per kategori',
          trailing: _financeInfoButton(
            label: 'Informasi uang keluar per kategori',
            message: 'Belanja stok, operasional, pengambilan pemilik, dan pelunasan pokok.',
          ),
          contentPadding: const EdgeInsets.all(SrSpacing.space16),
          metadata: summary.expenseCategories.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: SrSpacing.space16,
                  ),
                  child: Text(
                    'Belum ada uang keluar pada periode ini.',
                    textAlign: TextAlign.center,
                    style: SrTypography.bodySmall,
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (index, total)
                        in summary.expenseCategories.indexed) ...[
                      if (index > 0) const SizedBox(height: SrSpacing.space12),
                      if (MediaQuery.textScalerOf(context)
                              .scale(SrTypography.bodySmall.fontSize!) >
                          SrTypography.bodyMedium.fontSize!)
                        Text(
                          total.category.label,
                          style: SrTypography.bodySmall,
                        ),
                      SrSummaryRow(
                        label:
                            MediaQuery.textScalerOf(context)
                                    .scale(SrTypography.bodySmall.fontSize!) >
                                SrTypography.bodyMedium.fontSize!
                            ? 'Total'
                            : total.category.label,
                        value: _formatRupiah(total.amountInRupiah),
                      ),
                      const SizedBox(height: SrSpacing.space4),
                      SrProgressBar(
                        value: summary.expenseInRupiah == 0
                            ? 0
                            : total.amountInRupiah / summary.expenseInRupiah,
                        semanticLabel:
                            '${total.category.label}, ${summary.expenseInRupiah == 0 ? 0 : (total.amountInRupiah / summary.expenseInRupiah * 100).round()} persen dari uang keluar',
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= _financeWideBreakpoint) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        cashSession,
                        const SizedBox(height: SrSpacing.space16),
                        cashflow,
                      ],
                    ),
                  ),
                  const SizedBox(width: SrSpacing.space16),
                  Expanded(flex: 2, child: analysis),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                cashSession,
                const SizedBox(height: SrSpacing.space16),
                cashflow,
                const SizedBox(height: SrSpacing.space16),
                analysis,
              ],
            );
          },
        ),
      ],
    );
  }

  Future<void> _showEntryDialog(
    BuildContext context, {
    FinanceEntry? entry,
    FinanceWallet? initialWallet,
    FinanceEntryType? initialType,
  }) async {
    if (entry?.isLinked ?? false) {
      await _showLinkedEntryDialog(context, entry!);
      return;
    }
    if (entry?.origin == FinanceEntryOrigin.cashManagement &&
        !widget.cubit.canEditFinanceEntry(entry!.id)) {
      await _showClosedCashEntryDialog(context, entry);
      return;
    }
    final formKey = GlobalKey<_FinanceEntryFormState>();
    final saved = await showSrDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup transaksi',
      dialog: SrDialog(
        title: entry == null ? 'Transaksi baru' : 'Edit transaksi',
        compact: true,
        maxWidth: _financeDialogMaxWidth,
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
              if (formKey.currentState?.validateAndSave() == true) {
                closeSrDialog<bool>(context, true);
              }
            },
          ),
        ],
        children: [
          _FinanceEntryForm(
            key: formKey,
            cubit: widget.cubit,
            entry: entry,
            initialWallet: initialWallet,
            initialType: initialType,
          ),
          if (entry != null) ...[
            const SizedBox(height: SrSpacing.space16),
            const SrDivider(),
            const SizedBox(height: SrSpacing.space8),
            SrButton(
              label: 'Hapus transaksi',
              variant: SrButtonVariant.destructive,
              size: SrComponentSize.small,
              leadingIcon: const SrIcon(Icons.delete_outline_rounded),
              onPressed: () async {
                final confirmed = await showSrDeleteConfirmationDialog(
                  context: context,
                  title: 'Hapus transaksi?',
                  message: 'Transaksi ini akan dihapus dan saldo dompet akan dihitung ulang.',
                );
                if (confirmed == true &&
                    context.mounted &&
                    widget.cubit.deleteFinanceEntry(entry.id)) {
                  closeSrDialog<bool>(context, true);
                }
              },
            ),
          ],
        ],
      ),
    );
    if (saved == true && context.mounted) {
      showSrToast(
        context: context,
        message: 'Data keuangan berhasil diperbarui.',
        tone: SrFeedbackTone.success,
        leading: const SrIcon(Icons.check_circle_outline_rounded),
      );
    }
  }

  Future<void> _showClosedCashEntryDialog(
    BuildContext context,
    FinanceEntry entry,
  ) {
    return showSrDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup informasi kas harian',
      dialog: SrDialog(
        title: 'Kas harian ditutup',
        compact: true,
        maxWidth: _financeDialogMaxWidth,
        onClose: () => closeSrDialog<void>(context),
        actions: [
          SrDialogAction(
            label: 'Tutup',
            onPressed: () => closeSrDialog<void>(context),
          ),
        ],
        children: [
          SrSummaryRow(label: 'Transaksi', value: entry.title),
          SrSummaryRow(
            label: 'Jumlah',
            value: _formatRupiah(entry.amountInRupiah),
          ),
          SrSummaryRow(label: 'Tanggal', value: _formatDate(entry.createdAt)),
          const SizedBox(height: SrSpacing.space8),
          Text(
            'Transaksi dari sesi kas yang sudah ditutup tidak dapat diubah atau dihapus.',
            style: SrTypography.bodySmall.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showOpenCashDialog(BuildContext context) async {
    final formKey = GlobalKey<_FinanceCashAmountFormState>();
    final saved = await showSrDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup buka kas',
      dialog: SrDialog(
        title: 'Buka kas',
        compact: true,
        maxWidth: _financeDialogMaxWidth,
        onClose: () => closeSrDialog<void>(context),
        actions: [
          SrDialogAction(
            label: 'Batal',
            variant: SrButtonVariant.secondary,
            onPressed: () => closeSrDialog<void>(context),
          ),
          SrDialogAction(
            label: 'Buka kas',
            onPressed: () {
              final amount = formKey.currentState?.parseAmount();
              if (amount != null &&
                  widget.cubit.openFinanceCashSession(
                    openingCashInRupiah: amount,
                  )) {
                closeSrDialog<bool>(context, true);
              } else {
                formKey.currentState?.showError('Saldo awal tidak valid.');
              }
            },
          ),
        ],
        children: [
          _FinanceCashAmountForm(
            key: formKey,
            label: 'Saldo awal',
            hint: 'Masukkan uang tunai di laci',
          ),
          const SizedBox(height: SrSpacing.space8),
          Text(
            'Hanya satu sesi kas yang dapat aktif pada satu waktu.',
            style: SrTypography.bodySmall.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
    if (saved == true && context.mounted) {
      showSrToast(
        context: context,
        message: 'Kas berhasil dibuka.',
        tone: SrFeedbackTone.success,
        leading: const SrIcon(Icons.lock_open_rounded),
      );
    }
  }

  Future<void> _showCashMovementDialog(
    BuildContext context,
    bool isCashIn,
  ) async {
    final formKey = GlobalKey<_FinanceCashMovementFormState>();
    final saved = await showSrDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup kas harian',
      dialog: SrDialog(
        title: isCashIn ? 'Catat kas masuk' : 'Catat kas keluar',
        compact: true,
        maxWidth: _financeDialogMaxWidth,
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
              final values = formKey.currentState?.values();
              if (values != null &&
                  widget.cubit.addFinanceCashMovement(
                    isCashIn: isCashIn,
                    amountInRupiah: values.amount,
                    note: values.note,
                  )) {
                closeSrDialog<bool>(context, true);
              } else {
                formKey.currentState?.showError(
                  isCashIn
                      ? 'Nominal kas masuk tidak valid.'
                      : 'Kas keluar melebihi saldo yang diharapkan.',
                );
              }
            },
          ),
        ],
        children: [
          _FinanceCashMovementForm(key: formKey),
          const SizedBox(height: SrSpacing.space8),
          SrSummaryRow(
            label: 'Saldo yang diharapkan',
            value: _formatRupiah(widget.cubit.expectedFinanceCashInRupiah()),
          ),
        ],
      ),
    );
    if (saved == true && context.mounted) {
      showSrToast(
        context: context,
        message: 'Kas harian berhasil dicatat.',
        tone: SrFeedbackTone.success,
        leading: const SrIcon(Icons.check_circle_outline_rounded),
      );
    }
  }

  Future<void> _showCloseCashDialog(BuildContext context) async {
    final formKey = GlobalKey<_FinanceCashAmountFormState>();
    final expected = widget.cubit.expectedFinanceCashInRupiah();
    final saved = await showSrDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup sesi kas',
      dialog: SrDialog(
        title: 'Tutup kas',
        compact: true,
        maxWidth: _financeDialogMaxWidth,
        onClose: () => closeSrDialog<void>(context),
        actions: [
          SrDialogAction(
            label: 'Batal',
            variant: SrButtonVariant.secondary,
            onPressed: () => closeSrDialog<void>(context),
          ),
          SrDialogAction(
            label: 'Tutup kas',
            onPressed: () {
              final amount = formKey.currentState?.parseAmount();
              if (amount != null &&
                  widget.cubit.closeFinanceCashSession(
                    actualCashInRupiah: amount,
                  )) {
                closeSrDialog<bool>(context, true);
              } else {
                formKey.currentState?.showError('Saldo aktual tidak valid.');
              }
            },
          ),
        ],
        children: [
          SrSummaryRow(
            label: 'Saldo yang diharapkan',
            value: _formatRupiah(expected),
          ),
          _FinanceCashAmountForm(
            key: formKey,
            label: 'Saldo aktual',
            hint: 'Hitung uang tunai di laci',
          ),
        ],
      ),
    );
    if (saved == true && context.mounted) {
      showSrToast(
        context: context,
        message: 'Kas berhasil ditutup.',
        tone: SrFeedbackTone.success,
        leading: const SrIcon(Icons.lock_rounded),
      );
    }
  }

  Future<void> _showLinkedEntryDialog(
    BuildContext context,
    FinanceEntry entry,
  ) {
    return showSrDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup informasi transaksi',
      dialog: SrDialog(
        title: 'Informasi transaksi',
        compact: true,
        maxWidth: _financeDialogMaxWidth,
        onClose: () => closeSrDialog<void>(context),
        actions: [
          SrDialogAction(
            label: 'Tutup',
            onPressed: () => closeSrDialog<void>(context),
          ),
        ],
        children: [
          const SizedBox(height: SrSpacing.space12),
          SrSummaryRow(label: 'Transaksi', value: entry.title),
          SrSummaryRow(
            label: 'Jumlah',
            value: _formatRupiah(entry.amountInRupiah),
          ),
          SrSummaryRow(label: 'Dompet', value: entry.wallet.label),
          SrSummaryRow(label: 'Tanggal', value: _formatDate(entry.createdAt)),
          if (entry.note != null)
            Text(entry.note!, style: SrTypography.bodySmall),
          const SizedBox(height: SrSpacing.space16),
          Text(
            entry.category == FinanceEntryCategory.sales
                ? 'Tercatat otomatis dari penjualan kasir. Nilai transaksi mengikuti penjualan asal.'
                : 'Tercatat otomatis dari pembelian stok. Ubah biaya dan catatan melalui riwayat pada Kelola stok bahan baku.',
            style: SrTypography.bodySmall.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showWalletDialog(BuildContext context, FinanceWallet wallet) {
    return showSrDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup riwayat dompet',
      dialog: SrDialog(
        title: wallet.label,
        compact: true,
        maxWidth: _financeDialogMaxWidth,
        onClose: () => closeSrDialog<void>(context),
        actions: [
          SrDialogAction(
            label: 'Tutup',
            onPressed: () => closeSrDialog<void>(context),
          ),
        ],
        children: [
          StreamBuilder<SaleUiState>(
            stream: widget.cubit.stream.distinct(
              (previous, current) =>
                  previous.financeSummary == current.financeSummary &&
                  previous.financePeriod == current.financePeriod &&
                  previous.financeFilter == current.financeFilter &&
                  previous.financeSearchQuery == current.financeSearchQuery &&
                  _sameFinanceEntries(
                    previous.financeEntries,
                    current.financeEntries,
                  ),
            ),
            initialData: widget.state,
            builder: (context, snapshot) {
              final financeState = snapshot.data ?? widget.state;
              final summary = financeState.financeSummary;
              final entries = widget.cubit.financeEntriesForWallet(wallet);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SrSummaryRow(
                    label: 'Saldo',
                    value: _formatRupiah(
                      wallet == FinanceWallet.cash
                          ? summary.walletCashInRupiah
                          : summary.walletBankInRupiah,
                    ),
                  ),
                  Text(
                    'Saldo seluruh transaksi tercatat. Tunai masuk ke Kas Bisnis; transfer bank dan QRIS masuk ke Bank Bisnis. Pencairan QRIS belum direkonsiliasi.',
                    style: SrTypography.bodySmall.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: SrSpacing.space16),
                  Wrap(
                    spacing: SrSpacing.space8,
                    runSpacing: SrSpacing.space8,
                    children: [
                      SrButton(
                        label: 'Tambah saldo',
                        variant: SrButtonVariant.secondary,
                        size: SrComponentSize.small,
                        onPressed: () => _showEntryDialog(
                          context,
                          initialWallet: wallet,
                          initialType: FinanceEntryType.income,
                        ),
                      ),
                      SrButton(
                        label: 'Transfer',
                        variant: SrButtonVariant.secondary,
                        size: SrComponentSize.small,
                        onPressed: () => _showEntryDialog(
                          context,
                          initialWallet: wallet,
                          initialType: FinanceEntryType.transfer,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: SrSpacing.space16),
                  Text(
                    'Riwayat dompet · Semua waktu',
                    style: SrTypography.actionMedium,
                  ),
                  if (entries.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(SrSpacing.space16),
                      child: Text(
                        'Belum ada transaksi dompet.',
                        textAlign: TextAlign.center,
                        style: SrTypography.bodySmall,
                      ),
                    ),
                  for (final (index, entry) in entries.indexed) ...[
                    _FinanceEntryRow(
                      entry: entry,
                      wallet: wallet,
                      onTap: () => _showEntryDialog(context, entry: entry),
                    ),
                    if (index < entries.length - 1) const SrDivider(),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _FinanceProfitPanel extends StatelessWidget {
  const _FinanceProfitPanel({required this.summary});
  final FinanceSummary summary;

  @override
  Widget build(BuildContext context) {
    return SrCard(
      title: 'Hasil usaha (laba rugi)',
      trailing: _financeInfoButton(
        label: 'Informasi laba rugi',
        message: 'Laba bersih adalah penjualan dikurangi HPP bahan dan biaya operasional. Saldo kas bisa berbeda.',
      ),
      contentPadding: const EdgeInsets.all(SrSpacing.space16),
      metadata: Column(
        children: [
          SrSummaryRow(
            label: 'Penjualan',
            value: _formatRupiah(summary.salesRevenueInRupiah),
          ),
          SrSummaryRow(
            label: 'HPP bahan',
            value: _formatRupiah(summary.costOfGoodsInRupiah),
          ),
          const SrDivider(),
          SrSummaryRow(
            label: 'Laba kotor',
            value: _formatRupiah(summary.grossProfitInRupiah),
          ),
          SrSummaryRow(
            label: 'Operasional',
            value: _formatRupiah(summary.operatingExpenseInRupiah),
          ),
          SrSummaryRow(
            label: _usesLargeText(context) ? 'Pend. lain' : 'Pemasukan lain',
            value: _formatRupiah(summary.otherIncomeInRupiah),
          ),
          const SrDivider(),
          SrSummaryRow(
            label: 'Laba bersih',
            value: _formatRupiah(summary.netProfitInRupiah),
            valueColor: summary.netProfitInRupiah < 0
                ? Theme.of(context).colorScheme.error
                : context.srStatusColors.success,
          ),
        ],
      ),
    );
  }
}

class _FinanceCashSessionCard extends StatelessWidget {
  const _FinanceCashSessionCard({
    required this.session,
    required this.latestClosedSession,
    required this.expectedCashInRupiah,
    required this.onOpen,
    required this.onCashIn,
    required this.onCashOut,
    required this.onClose,
  });

  final FinanceCashSession? session;
  final FinanceCashSession? latestClosedSession;
  final int expectedCashInRupiah;
  final VoidCallback onOpen;
  final VoidCallback onCashIn;
  final VoidCallback onCashOut;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final active = session != null;
    final colors = Theme.of(context).colorScheme;
    return SrCard(
      title: 'Kas harian kasir',
      description: active
          ? 'Dibuka ${_formatDate(session!.openedAt)}'
          : latestClosedSession == null
          ? 'Belum ada sesi kas'
          : 'Terakhir ditutup ${_formatDate(latestClosedSession!.closedAt!)}',
      trailing: _financeInfoButton(
        label: 'Informasi kas harian kasir',
        message: 'Buka kas dengan saldo awal, catat kas masuk dan keluar, lalu tutup kas dengan menghitung uang di laci.',
      ),
      contentPadding: const EdgeInsets.all(SrSpacing.space16),
      metadata: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SrSummaryRow(
            label: active ? 'Perkiraan uang di laci' : 'Status sesi',
            value: active
                ? _formatRupiah(expectedCashInRupiah)
                : 'Belum dibuka hari ini',
            valueColor: active ? colors.primary : colors.onSurfaceVariant,
          ),
          if (!active && latestClosedSession != null)
            SrSummaryRow(
              label: 'Selisih sesi terakhir',
              value: _formatRupiah(
                latestClosedSession!.differenceInRupiah ?? 0,
              ),
              valueColor: (latestClosedSession!.differenceInRupiah ?? 0) < 0
                  ? colors.error
                  : context.srStatusColors.success,
            ),
          const SizedBox(height: SrSpacing.space8),
          if (active)
            Wrap(
              spacing: SrSpacing.space8,
              runSpacing: SrSpacing.space8,
              children: [
                SrButton(
                  label: 'Kas masuk',
                  variant: SrButtonVariant.secondary,
                  size: SrComponentSize.small,
                  onPressed: onCashIn,
                ),
                SrButton(
                  label: 'Kas keluar',
                  variant: SrButtonVariant.secondary,
                  size: SrComponentSize.small,
                  onPressed: onCashOut,
                ),
                SrButton(
                  label: 'Tutup kas',
                  size: SrComponentSize.small,
                  onPressed: onClose,
                ),
              ],
            )
          else
            SrButton(
              label: 'Buka kas',
              size: SrComponentSize.small,
              leadingIcon: const SrIcon(Icons.lock_open_rounded),
              onPressed: onOpen,
            ),
        ],
      ),
    );
  }
}

class _FinanceCashAmountForm extends StatefulWidget {
  const _FinanceCashAmountForm({
    this.label = 'Nominal',
    this.hint = 'Masukkan nominal',
    super.key,
  });

  final String label;
  final String hint;

  @override
  State<_FinanceCashAmountForm> createState() => _FinanceCashAmountFormState();
}

class _FinanceCashAmountFormState extends State<_FinanceCashAmountForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int? parseAmount() {
    if (!(_formKey.currentState?.validate() ?? false)) return null;
    return _parseRupiah(_controller.text);
  }

  void showError(String message) => setState(() => _error = message);

  @override
  Widget build(BuildContext context) => Form(
    key: _formKey,
    child: SaleFormColumn(
      includeLeadingGap: true,
      children: [
        SrTextField(
          controller: _controller,
          labelText: widget.label,
          hintText: widget.hint,
          semanticLabel: widget.label,
          size: SrComponentSize.small,
          keyboardType: TextInputType.number,
          inputFormatters: const [
            SrThousandsSeparatorInputFormatter(allowDecimal: false),
          ],
          validator: (value) {
            final amount = _parseRupiah(value ?? '');
            return amount == null || amount < 0
                ? 'Nominal tidak boleh negatif.'
                : null;
          },
        ),
        if (_error != null)
          Text(
            _error!,
            style: SrTypography.bodySmall.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
          ),
      ],
    ),
  );
}

class _FinanceCashMovementForm extends StatefulWidget {
  const _FinanceCashMovementForm({super.key});

  @override
  State<_FinanceCashMovementForm> createState() =>
      _FinanceCashMovementFormState();
}

class _FinanceCashMovementFormState extends State<_FinanceCashMovementForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  String? _error;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController();
    _noteController = TextEditingController();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  ({int amount, String? note})? values() {
    if (!(_formKey.currentState?.validate() ?? false)) return null;
    final amount = _parseRupiah(_amountController.text);
    if (amount == null) return null;
    return (amount: amount, note: _noteController.text);
  }

  void showError(String message) => setState(() => _error = message);

  @override
  Widget build(BuildContext context) => Form(
    key: _formKey,
    child: SaleFormColumn(
      includeLeadingGap: true,
      children: [
        SrTextField(
          controller: _amountController,
          labelText: 'Nominal',
          hintText: 'Masukkan nominal',
          semanticLabel: 'Nominal kas harian',
          size: SrComponentSize.small,
          keyboardType: TextInputType.number,
          inputFormatters: const [
            SrThousandsSeparatorInputFormatter(allowDecimal: false),
          ],
          validator: (value) {
            final amount = _parseRupiah(value ?? '');
            return amount == null || amount <= 0
                ? 'Nominal wajib lebih dari nol.'
                : null;
          },
        ),
        SrTextArea(
          controller: _noteController,
          labelText: 'Catatan (opsional)',
          hintText: 'Contoh: uang kembalian',
          semanticLabel: 'Catatan kas harian, opsional',
          size: SrComponentSize.small,
          minLines: 2,
          maxLines: 3,
        ),
        if (_error != null)
          Text(
            _error!,
            style: SrTypography.bodySmall.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
          ),
      ],
    ),
  );
}

// The chart is explicitly requested for finance; its styling uses core tokens.
class _FinanceCashflowChart extends StatelessWidget {
  const _FinanceCashflowChart({required this.points, required this.mode});
  final List<FinanceTrendPoint> points;
  final FinanceChartMode mode;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final outflowColor = context.srStatusColors.warning;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: SrSpacing.space16,
          runSpacing: SrSpacing.space8,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SrIcon(
                  Icons.arrow_upward_rounded,
                  size: SrIconSize.small,
                  color: colors.primary,
                ),
                const SizedBox(width: SrSpacing.space4),
                Text('Masuk', style: SrTypography.bodySmall),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SrIcon(
                  Icons.arrow_downward_rounded,
                  size: SrIconSize.small,
                  color: outflowColor,
                ),
                const SizedBox(width: SrSpacing.space4),
                Text('Keluar', style: SrTypography.bodySmall),
              ],
            ),
          ],
        ),
        const SizedBox(height: SrSpacing.space24),
        SizedBox(
          height: _financeChartHeight,
          child: Semantics(
            label: 'Grafik uang masuk dan keluar. Tekan titik untuk melihat tanggal, sumber, dan nominal.',
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: points.length > 1 ? (points.length - 1).toDouble() : 1,
                minY: 0,
                lineBarsData: [
                  for (var series = 0; series < 2; series++)
                    LineChartBarData(
                      spots: [
                        for (final (index, point) in points.indexed)
                          FlSpot(
                            index.toDouble(),
                            (series == 0
                                    ? point.incomeInRupiah
                                    : point.expenseInRupiah)
                                .toDouble(),
                          ),
                      ],
                      color: series == 0 ? colors.primary : outflowColor,
                      barWidth: SrBorders.focus,
                      isStrokeCapRound: true,
                      dotData: FlDotData(show: points.length <= 7),
                    ),
                ],
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: colors.outlineVariant,
                    strokeWidth: SrBorders.thin,
                  ),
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
                      maxIncluded: false,
                      reservedSize: SrSizing.size48,
                      getTitlesWidget: (value, meta) => Text(
                        _compactRupiah(value),
                        style: SrTypography.bodyExtraSmall.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      reservedSize: SrSizing.size32,
                      getTitlesWidget: (value, meta) {
                        final index = value.round();
                        if (value != index ||
                            index < 0 ||
                            index >= points.length ||
                            (index != 0 &&
                                index != points.length - 1 &&
                                index != points.length ~/ 2)) {
                          return const SizedBox.shrink();
                        }
                        return SideTitleWidget(
                          meta: meta,
                          space: SrSpacing.space8,
                          fitInside: SideTitleFitInsideData.fromTitleMeta(
                            meta,
                            distanceFromEdge: 0,
                          ),
                          child: Text(
                            _shortDate(points[index].date),
                            style: SrTypography.bodyExtraSmall.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  touchSpotThreshold: SrSizing.size24,
                  touchTooltipData: LineTouchTooltipData(
                    fitInsideHorizontally: true,
                    fitInsideVertically: true,
                    maxContentWidth: _financeFilterWidth,
                    tooltipPadding: const EdgeInsets.all(SrSpacing.space8),
                    tooltipBorderRadius: BorderRadius.circular(SrRadii.small),
                    getTooltipColor: (_) => colors.surfaceContainerHighest,
                    getTooltipItems: (spots) => [
                      for (final spot in spots)
                        LineTooltipItem(
                          '${_shortDate(points[spot.spotIndex].date)}\n${spot.barIndex == 0 ? 'Masuk' : 'Keluar'} · ${mode.label}\nSumber: ${spot.barIndex == 0 ? points[spot.spotIndex].incomeSourceLabel : points[spot.spotIndex].expenseSourceLabel}\n${_formatRupiah(spot.y.round())}',
                          SrTypography.actionMedium.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? SrMotion.instant
                  : SrMotion.instant,
            ),
          ),
        ),
      ],
    );
  }
}

class _FinanceEntryRow extends StatelessWidget {
  const _FinanceEntryRow({
    required this.entry,
    required this.onTap,
    this.wallet,
  });
  final FinanceEntry entry;
  final VoidCallback onTap;
  final FinanceWallet? wallet;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final outgoing =
        entry.isExpense || (entry.isTransfer && wallet == entry.wallet);
    final incoming =
        entry.isIncome ||
        (entry.isTransfer && wallet == entry.destinationWallet);
    final tone = outgoing
        ? colors.error
        : incoming
        ? context.srStatusColors.success
        : colors.primary;
    if (MediaQuery.textScalerOf(context)
            .scale(SrTypography.bodySmall.fontSize!) >
        SrTypography.bodyMedium.fontSize!) {
      return SrCard(
        title: entry.title,
        titleStyle: SrTypography.actionMedium,
        contentPadding: const EdgeInsets.all(SrSpacing.space12),
        metadata: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${outgoing
                  ? '-'
                  : incoming
                  ? '+'
                  : ''}${_formatRupiah(entry.amountInRupiah)}',
              style: SrTypography.actionMedium.copyWith(color: tone),
            ),
            const SizedBox(height: SrSpacing.space4),
            Text(_formatDate(entry.createdAt), style: SrTypography.bodySmall),
            Text(
              '${entry.origin.label} · ${entry.wallet.label}${entry.isTransfer ? ' → ${entry.destinationWallet!.label}' : ''}',
              style: SrTypography.bodySmall,
            ),
          ],
        ),
        onTap: onTap,
        semanticLabel:
            '${entry.title}, ${entry.type.label}, ${_formatRupiah(entry.amountInRupiah)}',
      );
    }
    return SrListItem(
      title: entry.title,
      subtitle:
          '${_formatDate(entry.createdAt)}\n${entry.origin.label} · ${entry.wallet.label}${entry.isTransfer ? ' → ${entry.destinationWallet!.label}' : ''}',
      leading: SrIcon(
        entry.isTransfer
            ? Icons.swap_horiz_rounded
            : entry.isExpense
            ? Icons.arrow_downward_rounded
            : Icons.arrow_upward_rounded,
        size: SrIconSize.small,
        color: tone,
      ),
      trailing: Text(
        '${outgoing
            ? '-'
            : incoming
            ? '+'
            : ''}${_formatRupiah(entry.amountInRupiah)}',
        style: SrTypography.actionMedium.copyWith(color: tone),
      ),
      semanticLabel:
          '${entry.title}, ${entry.type.label}, ${_formatRupiah(entry.amountInRupiah)}, ${entry.isLinked ? 'lihat informasi transaksi otomatis' : 'edit transaksi'}',
      size: SrComponentSize.small,
      onTap: onTap,
    );
  }
}

class _FinanceEmptyState extends StatelessWidget {
  const _FinanceEmptyState({
    required this.title,
    required this.message,
    this.onAddPressed,
  });
  final String title;
  final String message;
  final VoidCallback? onAddPressed;

  @override
  Widget build(BuildContext context) => SrCard(
    title: title,
    description: message,
    contentAlignment: SrCardContentAlignment.center,
    visualKind: SrCardVisualKind.iconOnly,
    visual: SrIcon(
      Icons.receipt_long_outlined,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    ),
    action: onAddPressed == null
        ? null
        : SrButton(
            label: 'Tambah transaksi',
            size: SrComponentSize.small,
            onPressed: onAddPressed,
          ),
  );
}

class _FinanceEntryForm extends StatefulWidget {
  const _FinanceEntryForm({
    required this.cubit,
    this.entry,
    this.initialWallet,
    this.initialType,
    super.key,
  });
  final SaleCubit cubit;
  final FinanceEntry? entry;
  final FinanceWallet? initialWallet;
  final FinanceEntryType? initialType;

  @override
  State<_FinanceEntryForm> createState() => _FinanceEntryFormState();
}

class _FinanceEntryFormState extends State<_FinanceEntryForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late FinanceEntryType _type;
  late FinanceEntryCategory _category;
  late FinanceWallet _wallet;
  late FinanceWallet _destinationWallet;
  late DateTime _createdAt;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    final entry = widget.entry;
    _type = entry?.type ?? widget.initialType ?? FinanceEntryType.expense;
    _category =
        entry?.category ??
        (_type == FinanceEntryType.expense
            ? FinanceEntryCategory.otherExpense
            : SaleCubit.financeCategoriesFor(_type).first);
    _wallet = entry?.wallet ?? widget.initialWallet ?? FinanceWallet.cash;
    _destinationWallet =
        entry?.destinationWallet ??
        (_wallet == FinanceWallet.cash
            ? FinanceWallet.bank
            : FinanceWallet.cash);
    _createdAt = entry?.createdAt ?? DateTime.now();
    _amountController = TextEditingController(
      text: entry == null
          ? ''
          : _formatRupiah(entry.amountInRupiah).replaceFirst('Rp', ''),
    );
    _noteController = TextEditingController(text: entry?.note);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  bool validateAndSave() {
    if (!(_formKey.currentState?.validate() ?? false)) return false;
    final saved = widget.cubit.addFinanceEntry(
      entryId: widget.entry?.id,
      type: _type,
      category: _category,
      title: _category.label,
      amountInRupiah: _parseRupiah(_amountController.text)!,
      wallet: _wallet,
      destinationWallet: _type == FinanceEntryType.transfer
          ? _destinationWallet
          : null,
      createdAt: _createdAt,
      note: _noteController.text,
    );
    if (!saved) {
      setState(
        () => _saveError = 'Transaksi belum dapat disimpan. Periksa tanggal dan dompet tujuan.',
      );
    }
    return saved;
  }

  void _changeType(FinanceEntryType type) {
    if (widget.entry?.origin == FinanceEntryOrigin.cashManagement) return;
    setState(() {
      _type = type;
      _category = SaleCubit.financeCategoriesFor(type).first;
      _destinationWallet = _wallet == FinanceWallet.cash
          ? FinanceWallet.bank
          : FinanceWallet.cash;
    });
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _formKey,
    child: SaleFormColumn(
      includeLeadingGap: true,
      children: [
        if (widget.entry?.origin == FinanceEntryOrigin.cashManagement)
          SrBanner(
            title: 'Kas harian',
            message: 'Transaksi ini berasal dari sesi kas yang sedang aktif.',
            tone: SrFeedbackTone.info,
            leading: const SrIcon(Icons.point_of_sale_rounded),
          )
        else if (_usesLargeText(context))
          SrDropdown<FinanceEntryType>(
            items: [
              for (final type in FinanceEntryType.values)
                SrDropdownItem(value: type, label: type.label),
            ],
            value: _type,
            labelText: 'Jenis transaksi',
            semanticLabel: 'Jenis transaksi',
            size: SrComponentSize.small,
            onChanged: widget.entry?.origin == FinanceEntryOrigin.cashManagement
                ? null
                : (value) {
                    if (value != null) _changeType(value);
                  },
          )
        else
          SrContentSwitcher<FinanceEntryType>(
            items: [
              for (final type in FinanceEntryType.values)
                SrContentSwitcherItem(value: type, label: type.label),
            ],
            selectedValue: _type,
            size: SrComponentSize.small,
            semanticLabel: 'Jenis transaksi',
            onChanged: widget.entry?.origin == FinanceEntryOrigin.cashManagement
                ? null
                : _changeType,
          ),
        SrTextField(
          controller: _amountController,
          labelText: 'Jumlah (Rp)',
          hintText: 'Masukkan nominal',
          semanticLabel: 'Jumlah transaksi dalam rupiah',
          isRequired: true,
          size: SrComponentSize.small,
          keyboardType: TextInputType.number,
          inputFormatters: const [
            SrThousandsSeparatorInputFormatter(allowDecimal: false),
          ],
          validator: (value) {
            final amount = _parseRupiah(value ?? '');
            return amount == null || amount <= 0
                ? 'Jumlah wajib lebih dari nol.'
                : null;
          },
        ),
        if (widget.entry?.origin == FinanceEntryOrigin.cashManagement)
          SrSummaryRow(label: 'Jenis', value: _category.label)
        else if (_type != FinanceEntryType.transfer)
          SrDropdown<FinanceEntryCategory>(
            items: [
              for (final category in SaleCubit.financeCategoriesFor(_type))
                SrDropdownItem(value: category, label: category.label),
            ],
            value: _category,
            labelText: 'Kategori',
            semanticLabel: 'Kategori transaksi',
            size: SrComponentSize.small,
            onChanged: widget.entry?.origin == FinanceEntryOrigin.cashManagement
                ? null
                : (value) {
                    if (value != null) setState(() => _category = value);
                  },
          ),
        if (widget.entry?.origin != FinanceEntryOrigin.cashManagement &&
            _category == FinanceEntryCategory.inventory)
          SrBanner(
            message: 'Pembelian stok sebaiknya dicatat melalui Kelola Stok agar persediaan tetap sinkron.',
            tone: SrFeedbackTone.info,
            leading: const SrIcon(Icons.inventory_2_outlined),
          ),
        if (widget.entry?.origin == FinanceEntryOrigin.cashManagement)
          SrSummaryRow(label: 'Dompet', value: _wallet.label)
        else
          SrDropdown<FinanceWallet>(
            items: [
              for (final wallet in FinanceWallet.values)
                SrDropdownItem(value: wallet, label: wallet.label),
            ],
            value: _wallet,
            labelText: _type == FinanceEntryType.transfer
                ? 'Dari dompet'
                : 'Dompet',
            semanticLabel: 'Dompet transaksi',
            size: SrComponentSize.small,
            onChanged: widget.entry?.origin == FinanceEntryOrigin.cashManagement
                ? null
                : (value) {
                    if (value != null) {
                      setState(() {
                        _wallet = value;
                        _destinationWallet = value == FinanceWallet.cash
                            ? FinanceWallet.bank
                            : FinanceWallet.cash;
                      });
                    }
                  },
          ),
        if (_type == FinanceEntryType.transfer)
          SrDropdown<FinanceWallet>(
            items: [
              for (final wallet in FinanceWallet.values)
                if (wallet != _wallet)
                  SrDropdownItem(value: wallet, label: wallet.label),
            ],
            value: _destinationWallet,
            labelText: 'Ke dompet',
            semanticLabel: 'Dompet tujuan transfer',
            size: SrComponentSize.small,
            onChanged: (value) {
              if (value != null) setState(() => _destinationWallet = value);
            },
          ),
        if (widget.entry?.origin == FinanceEntryOrigin.cashManagement)
          SrSummaryRow(label: 'Tanggal', value: _formatDate(_createdAt))
        else
          SrDatePickerField(
            labelText: 'Tanggal transaksi',
            selectedDate: _createdAt,
            lastDate: DateTime.now(),
            size: SrComponentSize.small,
            onChanged: (date) => setState(
              () => _createdAt = DateTime(
                date.year,
                date.month,
                date.day,
                _createdAt.hour,
                _createdAt.minute,
                _createdAt.second,
                _createdAt.millisecond,
                _createdAt.microsecond,
              ),
            ),
          ),
        SrTextArea(
          controller: _noteController,
          labelText: 'Catatan (opsional)',
          hintText: 'Contoh: bayar listrik toko',
          semanticLabel: 'Catatan transaksi, opsional',
          size: SrComponentSize.small,
          minLines: 2,
          maxLines: 3,
        ),
        if (_saveError != null)
          Text(
            _saveError!,
            style: SrTypography.bodySmall.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
          ),
      ],
    ),
  );
}

Widget _financeInfoButton({required String label, required String message}) =>
    SrIconButton(
      icon: Icons.info_outline_rounded,
      semanticLabel: label,
      tooltipMessage: message,
      compact: true,
      size: SrComponentSize.small,
      onPressed: () {},
    );

String _formatRupiah(int amount) =>
    '${amount < 0 ? '-' : ''}${SaleCubit.formatRupiah(amount.abs())}';

String _compactRupiah(double amount) {
  if (amount >= 1000000000) {
    return '${(amount / 1000000000).toStringAsFixed(1)} M';
  }
  if (amount >= 1000000) return '${(amount / 1000000).toStringAsFixed(1)} jt';
  if (amount >= 1000) return '${(amount / 1000).toStringAsFixed(0)} rb';
  return amount.toStringAsFixed(0);
}

const _months = [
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
String _shortDate(DateTime date) => '${date.day} ${_months[date.month - 1]}';
String _formatDate(DateTime date) =>
    '${_shortDate(date)} ${date.year}, ${date.hour.toString().padLeft(2, '0')}.${date.minute.toString().padLeft(2, '0')}';
int? _parseRupiah(String value) =>
    int.tryParse(value.replaceAll(RegExp(r'[^0-9]'), ''));

bool _usesLargeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(SrTypography.bodySmall.fontSize!) >
    SrTypography.bodyMedium.fontSize!;

bool _sameFinanceEntries(List<FinanceEntry> first, List<FinanceEntry> second) {
  if (identical(first, second)) return true;
  if (first.length != second.length) return false;
  for (var index = 0; index < first.length; index++) {
    if (first[index] != second[index]) return false;
  }
  return true;
}
