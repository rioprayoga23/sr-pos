enum FinanceEntryType { expense, income, transfer }

enum FinanceEntryOrigin { manual, sale, inventory, cashManagement }

extension FinanceEntryOriginLabel on FinanceEntryOrigin {
  String get label => switch (this) {
    FinanceEntryOrigin.manual => 'Manual',
    FinanceEntryOrigin.sale => 'Kasir',
    FinanceEntryOrigin.inventory => 'Stok',
    FinanceEntryOrigin.cashManagement => 'Kas harian',
  };
}

enum FinanceChartMode { all, operational, funding }

extension FinanceChartModeLabel on FinanceChartMode {
  String get label => switch (this) {
    FinanceChartMode.all => 'Semua',
    FinanceChartMode.operational => 'Operasional',
    FinanceChartMode.funding => 'Pendanaan',
  };
}

extension FinanceEntryTypeLabel on FinanceEntryType {
  String get label => switch (this) {
    FinanceEntryType.expense => 'Uang keluar',
    FinanceEntryType.income => 'Pemasukan',
    FinanceEntryType.transfer => 'Transfer',
  };
}

enum FinanceEntryFilter { all, expenses, income, transfers }

extension FinanceEntryFilterLabel on FinanceEntryFilter {
  String get label => switch (this) {
    FinanceEntryFilter.all => 'Semua',
    FinanceEntryFilter.expenses => 'Uang keluar',
    FinanceEntryFilter.income => 'Pemasukan',
    FinanceEntryFilter.transfers => 'Transfer',
  };
}

enum FinancePeriod { today, lastSevenDays, thisMonth, lastMonth, all }

extension FinancePeriodLabel on FinancePeriod {
  String get label => switch (this) {
    FinancePeriod.today => 'Hari ini',
    FinancePeriod.lastSevenDays => '7 hari terakhir',
    FinancePeriod.thisMonth => 'Bulan ini',
    FinancePeriod.lastMonth => 'Bulan lalu',
    FinancePeriod.all => 'Semua waktu',
  };
}

enum FinanceWallet { cash, bank }

extension FinanceWalletLabel on FinanceWallet {
  String get label => switch (this) {
    FinanceWallet.cash => 'Kas Bisnis',
    FinanceWallet.bank => 'Bank Bisnis',
  };
}

enum FinanceEntryCategory {
  sales,
  inventory,
  rent,
  utilities,
  wages,
  marketing,
  maintenance,
  transport,
  otherExpense,
  ownerWithdrawal,
  loanRepayment,
  ownerContribution,
  loan,
  otherIncome,
  transfer,
  cashIn,
  cashOut,
}

extension FinanceEntryCategoryLabel on FinanceEntryCategory {
  String get label => switch (this) {
    FinanceEntryCategory.sales => 'Penjualan',
    FinanceEntryCategory.inventory => 'Persediaan',
    FinanceEntryCategory.rent => 'Sewa',
    FinanceEntryCategory.utilities => 'Utilitas',
    FinanceEntryCategory.wages => 'Gaji',
    FinanceEntryCategory.marketing => 'Pemasaran',
    FinanceEntryCategory.maintenance => 'Perawatan',
    FinanceEntryCategory.transport => 'Transportasi',
    FinanceEntryCategory.otherExpense => 'Pengeluaran lain',
    FinanceEntryCategory.ownerWithdrawal => 'Pengambilan pemilik',
    FinanceEntryCategory.loanRepayment => 'Pelunasan pokok pinjaman',
    FinanceEntryCategory.ownerContribution => 'Setoran pemilik',
    FinanceEntryCategory.loan => 'Pinjaman diterima',
    FinanceEntryCategory.otherIncome => 'Pemasukan lain',
    FinanceEntryCategory.transfer => 'Transfer antar dompet',
    FinanceEntryCategory.cashIn => 'Kas masuk',
    FinanceEntryCategory.cashOut => 'Kas keluar',
  };

  String get shortLabel => switch (this) {
    FinanceEntryCategory.sales => 'Penjualan',
    FinanceEntryCategory.inventory => 'Persediaan',
    FinanceEntryCategory.rent => 'Sewa',
    FinanceEntryCategory.utilities => 'Utilitas',
    FinanceEntryCategory.wages => 'Gaji',
    FinanceEntryCategory.marketing => 'Pemasaran',
    FinanceEntryCategory.maintenance => 'Perawatan',
    FinanceEntryCategory.transport => 'Transportasi',
    FinanceEntryCategory.otherExpense => 'Lainnya',
    FinanceEntryCategory.ownerWithdrawal => 'Prive',
    FinanceEntryCategory.loanRepayment => 'Pokok pinjaman',
    FinanceEntryCategory.ownerContribution => 'Setoran pemilik',
    FinanceEntryCategory.loan => 'Pinjaman',
    FinanceEntryCategory.otherIncome => 'Lainnya',
    FinanceEntryCategory.transfer => 'Transfer',
    FinanceEntryCategory.cashIn => 'Kas masuk',
    FinanceEntryCategory.cashOut => 'Kas keluar',
  };
}

enum FinanceCashSessionStatus { active, closed }

extension FinanceCashSessionStatusLabel on FinanceCashSessionStatus {
  String get label => switch (this) {
    FinanceCashSessionStatus.active => 'Sedang berjalan',
    FinanceCashSessionStatus.closed => 'Sudah ditutup',
  };
}

final class FinanceCashSession {
  const FinanceCashSession({
    required this.id,
    required this.openedAt,
    required this.openingCashInRupiah,
    this.closedAt,
    this.expectedCashInRupiah,
    this.actualCashInRupiah,
  }) : assert(id > 0),
       assert(openingCashInRupiah >= 0),
       assert(expectedCashInRupiah == null || expectedCashInRupiah >= 0),
       assert(actualCashInRupiah == null || actualCashInRupiah >= 0);

  final int id;
  final DateTime openedAt;
  final DateTime? closedAt;
  final int openingCashInRupiah;
  final int? expectedCashInRupiah;
  final int? actualCashInRupiah;

  FinanceCashSessionStatus get status => closedAt == null
      ? FinanceCashSessionStatus.active
      : FinanceCashSessionStatus.closed;

  int? get differenceInRupiah =>
      actualCashInRupiah == null || expectedCashInRupiah == null
      ? null
      : actualCashInRupiah! - expectedCashInRupiah!;

  FinanceCashSession copyWith({
    DateTime? closedAt,
    int? expectedCashInRupiah,
    int? actualCashInRupiah,
  }) => FinanceCashSession(
    id: id,
    openedAt: openedAt,
    openingCashInRupiah: openingCashInRupiah,
    closedAt: closedAt ?? this.closedAt,
    expectedCashInRupiah: expectedCashInRupiah ?? this.expectedCashInRupiah,
    actualCashInRupiah: actualCashInRupiah ?? this.actualCashInRupiah,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FinanceCashSession &&
          id == other.id &&
          openedAt == other.openedAt &&
          closedAt == other.closedAt &&
          openingCashInRupiah == other.openingCashInRupiah &&
          expectedCashInRupiah == other.expectedCashInRupiah &&
          actualCashInRupiah == other.actualCashInRupiah;

  @override
  int get hashCode => Object.hash(
    id,
    openedAt,
    closedAt,
    openingCashInRupiah,
    expectedCashInRupiah,
    actualCashInRupiah,
  );
}

final class FinanceEntry {
  const FinanceEntry({
    required this.id,
    required this.type,
    required this.category,
    required this.title,
    required this.amountInRupiah,
    required this.wallet,
    required this.createdAt,
    this.note,
    this.costOfGoodsInRupiah = 0,
    this.destinationWallet,
    this.sourceKey,
    this.origin = FinanceEntryOrigin.manual,
  }) : assert(id > 0),
       assert(amountInRupiah > 0),
       assert(costOfGoodsInRupiah >= 0);

  final int id;
  final FinanceEntryType type;
  final FinanceEntryCategory category;
  final String title;
  final int amountInRupiah;
  final FinanceWallet wallet;
  final DateTime createdAt;
  final String? note;
  final int costOfGoodsInRupiah;
  final FinanceWallet? destinationWallet;
  final String? sourceKey;
  final FinanceEntryOrigin origin;

  bool get isIncome => type == FinanceEntryType.income;
  bool get isExpense => type == FinanceEntryType.expense;
  bool get isTransfer => type == FinanceEntryType.transfer;

  bool get isLinked =>
      origin == FinanceEntryOrigin.sale ||
      origin == FinanceEntryOrigin.inventory;

  FinanceEntry copyWith({
    FinanceEntryType? type,
    FinanceEntryCategory? category,
    String? title,
    int? amountInRupiah,
    FinanceWallet? wallet,
    DateTime? createdAt,
    String? note,
    int? costOfGoodsInRupiah,
    FinanceWallet? destinationWallet,
    bool clearNote = false,
    String? sourceKey,
    FinanceEntryOrigin? origin,
  }) {
    return FinanceEntry(
      id: id,
      type: type ?? this.type,
      category: category ?? this.category,
      title: title ?? this.title,
      amountInRupiah: amountInRupiah ?? this.amountInRupiah,
      wallet: wallet ?? this.wallet,
      createdAt: createdAt ?? this.createdAt,
      note: clearNote ? null : note ?? this.note,
      costOfGoodsInRupiah: costOfGoodsInRupiah ?? this.costOfGoodsInRupiah,
      destinationWallet: (type ?? this.type) == FinanceEntryType.transfer
          ? destinationWallet ?? this.destinationWallet
          : null,
      sourceKey: sourceKey ?? this.sourceKey,
      origin: origin ?? this.origin,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FinanceEntry &&
          id == other.id &&
          type == other.type &&
          category == other.category &&
          title == other.title &&
          amountInRupiah == other.amountInRupiah &&
          wallet == other.wallet &&
          createdAt == other.createdAt &&
          note == other.note &&
          costOfGoodsInRupiah == other.costOfGoodsInRupiah &&
          destinationWallet == other.destinationWallet &&
          sourceKey == other.sourceKey &&
          origin == other.origin;

  @override
  int get hashCode => Object.hash(
    id,
    type,
    category,
    title,
    amountInRupiah,
    wallet,
    createdAt,
    note,
    costOfGoodsInRupiah,
    destinationWallet,
    sourceKey,
    origin,
  );
}

typedef FinanceTrendPoint = ({
  DateTime date,
  int incomeInRupiah,
  int expenseInRupiah,
  String incomeSourceLabel,
  String expenseSourceLabel,
});

typedef FinanceCategoryTotal = ({
  FinanceEntryCategory category,
  int amountInRupiah,
});

final class FinanceSummary {
  FinanceSummary({
    required this.incomeInRupiah,
    required this.salesRevenueInRupiah,
    required this.otherIncomeInRupiah,
    this.cashflowOtherIncomeInRupiah = 0,
    required this.expenseInRupiah,
    required this.costOfGoodsInRupiah,
    required this.walletCashInRupiah,
    required this.walletBankInRupiah,
    this.operatingExpenseInRupiah = 0,
    this.inventoryOutflowInRupiah = 0,
    this.ownerWithdrawalInRupiah = 0,
    this.loanRepaymentInRupiah = 0,
    this.cashManagementOutflowInRupiah = 0,
    List<FinanceTrendPoint> trend = const [],
    List<FinanceCategoryTotal> expenseCategories = const [],
  }) : trend = List.unmodifiable(trend),
       expenseCategories = List.unmodifiable(expenseCategories);

  final int incomeInRupiah;
  final int salesRevenueInRupiah;
  final int otherIncomeInRupiah;
  final int cashflowOtherIncomeInRupiah;
  final int expenseInRupiah;
  final int costOfGoodsInRupiah;
  final int walletCashInRupiah;
  final int walletBankInRupiah;
  final int operatingExpenseInRupiah;
  final int inventoryOutflowInRupiah;
  final int ownerWithdrawalInRupiah;
  final int loanRepaymentInRupiah;
  final int cashManagementOutflowInRupiah;
  final List<FinanceTrendPoint> trend;
  final List<FinanceCategoryTotal> expenseCategories;

  int get balanceInRupiah => incomeInRupiah - expenseInRupiah;
  int get grossProfitInRupiah => salesRevenueInRupiah - costOfGoodsInRupiah;
  int get netProfitInRupiah =>
      grossProfitInRupiah + otherIncomeInRupiah - operatingExpenseInRupiah;
  int get totalWalletBalanceInRupiah => walletCashInRupiah + walletBankInRupiah;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FinanceSummary &&
          incomeInRupiah == other.incomeInRupiah &&
          salesRevenueInRupiah == other.salesRevenueInRupiah &&
          otherIncomeInRupiah == other.otherIncomeInRupiah &&
          cashflowOtherIncomeInRupiah == other.cashflowOtherIncomeInRupiah &&
          expenseInRupiah == other.expenseInRupiah &&
          costOfGoodsInRupiah == other.costOfGoodsInRupiah &&
          walletCashInRupiah == other.walletCashInRupiah &&
          walletBankInRupiah == other.walletBankInRupiah &&
          operatingExpenseInRupiah == other.operatingExpenseInRupiah &&
          inventoryOutflowInRupiah == other.inventoryOutflowInRupiah &&
          ownerWithdrawalInRupiah == other.ownerWithdrawalInRupiah &&
          loanRepaymentInRupiah == other.loanRepaymentInRupiah &&
          cashManagementOutflowInRupiah ==
              other.cashManagementOutflowInRupiah &&
          _sameValues(trend, other.trend) &&
          _sameValues(expenseCategories, other.expenseCategories);

  @override
  int get hashCode => Object.hash(
    incomeInRupiah,
    salesRevenueInRupiah,
    otherIncomeInRupiah,
    cashflowOtherIncomeInRupiah,
    expenseInRupiah,
    costOfGoodsInRupiah,
    walletCashInRupiah,
    walletBankInRupiah,
    operatingExpenseInRupiah,
    inventoryOutflowInRupiah,
    ownerWithdrawalInRupiah,
    loanRepaymentInRupiah,
    cashManagementOutflowInRupiah,
    Object.hashAll(trend),
    Object.hashAll(expenseCategories),
  );
}

bool _sameValues<T>(List<T> first, List<T> second) {
  if (first.length != second.length) return false;
  for (var index = 0; index < first.length; index++) {
    if (first[index] != second[index]) return false;
  }
  return true;
}
