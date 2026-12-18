import 'package:bloc/bloc.dart';
import 'package:sr_pos/features/sale/domain/models/catalog_ingredient.dart';
import 'package:sr_pos/features/sale/domain/models/finance_entry.dart';
import 'package:sr_pos/features/sale/domain/models/sale_product.dart';
import 'package:sr_pos/features/sale/domain/models/sale_transaction.dart';
import 'package:sr_pos/features/sale/domain/repositories/sale_repository.dart';
import 'package:sr_pos/features/sale/presentation/view_models/sale_ui_state.dart';

final class SaleCubit extends Cubit<SaleUiState> {
  SaleCubit(this._saleRepository) : super(SaleUiState.initial());

  static const int _suggestedCashIncrement = 50000;
  // assumption: the local catalog starts with the recipe supplied by the user.
  final List<CatalogIngredient> _allCatalogIngredients = <CatalogIngredient>[
    CatalogIngredient(
      name: 'Expresso 70r:30a',
      unit: 'ml',
      stockAlert: 0,
      currentStock: 3300,
      averageUnitCostInRupiah: 49,
      unitCostInRupiah: 163000 / 3300,
      packagePurchasePriceInRupiah: 163000,
      packageSizeLabel: '3300',
      usedQuantity: 25,
      usedInMenuItems: const ['Kopi Susu Gula Aren'],
    ),
    CatalogIngredient(
      name: 'Rich Creame 08',
      unit: 'g',
      stockAlert: 0,
      currentStock: 1000,
      averageUnitCostInRupiah: 57,
      unitCostInRupiah: 57,
      packagePurchasePriceInRupiah: 57000,
      packageSizeLabel: '1000 g',
      usedQuantity: 20,
      usedInMenuItems: const ['Kopi Susu Gula Aren'],
    ),
    CatalogIngredient(
      name: 'Susu Grandairy',
      unit: 'ml',
      stockAlert: 0,
      currentStock: 950,
      averageUnitCostInRupiah: 21,
      unitCostInRupiah: 19500 / 950,
      packagePurchasePriceInRupiah: 19500,
      packageSizeLabel: '950 ml',
      usedQuantity: 60,
      usedInMenuItems: const ['Kopi Susu Gula Aren'],
    ),
    CatalogIngredient(
      name: 'Gula cair',
      unit: 'g',
      stockAlert: 0,
      currentStock: 3000,
      averageUnitCostInRupiah: 25,
      unitCostInRupiah: 25,
      packagePurchasePriceInRupiah: 75000,
      packageSizeLabel: '3 kg',
      usedQuantity: 10,
      usedInMenuItems: const ['Kopi Susu Gula Aren'],
    ),
    CatalogIngredient(
      name: 'Es batu',
      unit: 'g',
      stockAlert: 0,
      currentStock: 10000,
      averageUnitCostInRupiah: 1,
      unitCostInRupiah: 1,
      packagePurchasePriceInRupiah: 10000,
      packageSizeLabel: '10 kg',
      usedQuantity: 150,
      usedInMenuItems: const ['Kopi Susu Gula Aren'],
    ),
    CatalogIngredient(
      name: 'Cup',
      unit: 'pcs',
      stockAlert: 0,
      currentStock: 1,
      averageUnitCostInRupiah: 1000,
      unitCostInRupiah: 1000,
      packagePurchasePriceInRupiah: 1000,
      packageSizeLabel: '1 pcs',
      usedQuantity: 1,
      usedInMenuItems: const ['Kopi Susu Gula Aren'],
    ),
    CatalogIngredient(
      name: 'Sirup Gula Aren',
      unit: 'ml',
      stockAlert: 0,
      currentStock: 1000,
      averageUnitCostInRupiah: 111,
      unitCostInRupiah: 111,
      packagePurchasePriceInRupiah: 111000,
      packageSizeLabel: '1 L',
      usedQuantity: 20,
      usedInMenuItems: const ['Kopi Susu Gula Aren'],
    ),
    CatalogIngredient(
      name: 'santan',
      unit: 'g',
      stockAlert: 0,
      currentStock: 65,
      averageUnitCostInRupiah: 77,
      unitCostInRupiah: 5000 / 65,
      packagePurchasePriceInRupiah: 5000,
      packageSizeLabel: '65 g',
      usedQuantity: 2,
      usedInMenuItems: const ['Kopi Susu Gula Aren'],
    ),
  ];

  final SaleRepository _saleRepository;
  var _allProducts = const <SaleProduct>[];
  final Map<String, int> _quantities = <String, int>{};
  final Map<String, int> _customPrices = <String, int>{};
  final Map<String, String> _itemNotes = <String, String>{};
  final List<SaleTransaction> _completedSales = <SaleTransaction>[];
  final List<FinanceEntry> _financeEntries = <FinanceEntry>[];
  final List<FinanceCashSession> _financeCashSessions = <FinanceCashSession>[];
  FinanceCashSession? _activeFinanceCashSession;
  var _nextSaleId = 1;
  var _nextFinanceEntryId = 1;
  var _nextFinanceCashSessionId = 1;

  List<CatalogIngredient> get catalogIngredients =>
      List<CatalogIngredient>.unmodifiable(_allCatalogIngredients);

  List<FinanceEntry> get financeEntries => state.financeEntries;

  bool canEditFinanceEntry(int entryId) {
    final entry = _financeEntries
        .where((candidate) => candidate.id == entryId)
        .firstOrNull;
    return entry != null && _isFinanceEntryEditable(entry);
  }

  FinanceCashSession? get activeFinanceCashSession => _activeFinanceCashSession;

  List<FinanceCashSession> get financeCashSessions =>
      List<FinanceCashSession>.unmodifiable(_financeCashSessions);

  void setFinancePeriod(FinancePeriod period) {
    _emitFinanceState(period: period);
  }

  void setFinanceFilter(FinanceEntryFilter filter) {
    _emitFinanceState(filter: filter);
  }

  void setFinanceSearchQuery(String query) {
    _emitFinanceState(searchQuery: query);
  }

  void setFinanceChartMode(FinanceChartMode mode) {
    _emitFinanceState(chartMode: mode);
  }

  bool addFinanceEntry({
    required FinanceEntryType type,
    required FinanceEntryCategory category,
    required String title,
    required int amountInRupiah,
    required FinanceWallet wallet,
    DateTime? createdAt,
    String? note,
    FinanceWallet? destinationWallet,
    int? entryId,
    FinanceEntryOrigin origin = FinanceEntryOrigin.manual,
  }) {
    final normalizedTitle = title.trim();
    if (normalizedTitle.isEmpty || amountInRupiah <= 0) return false;
    if (createdAt != null &&
        _dateOnly(createdAt).isAfter(_dateOnly(DateTime.now()))) {
      return false;
    }
    if (type == FinanceEntryType.transfer &&
        (destinationWallet == null || destinationWallet == wallet)) {
      return false;
    }

    final index = entryId == null
        ? -1
        : _financeEntries.indexWhere((entry) => entry.id == entryId);
    if (entryId != null &&
        (index < 0 || !_isFinanceEntryEditable(_financeEntries[index]))) {
      return false;
    }
    final existingEntry = index < 0 ? null : _financeEntries[index];
    final effectiveOrigin = existingEntry?.origin ?? origin;
    final allowedCategories =
        effectiveOrigin == FinanceEntryOrigin.cashManagement
        ? const [FinanceEntryCategory.cashIn, FinanceEntryCategory.cashOut]
        : financeCategoriesFor(type);
    if (!allowedCategories.contains(category)) return false;
    if (effectiveOrigin == FinanceEntryOrigin.cashManagement &&
        (existingEntry == null || !_isCashSessionOpenForEntry(existingEntry))) {
      return false;
    }
    if (effectiveOrigin == FinanceEntryOrigin.cashManagement &&
        category == FinanceEntryCategory.cashOut) {
      final session = _activeFinanceCashSession!;
      final expected = _expectedCashForSession(
        session,
        excludingEntryId: existingEntry?.id,
      );
      if (amountInRupiah > expected) return false;
    }
    final entry = FinanceEntry(
      id: entryId ?? _nextFinanceEntryId++,
      type: type,
      category: category,
      title: normalizedTitle,
      amountInRupiah: amountInRupiah,
      wallet: wallet,
      destinationWallet: type == FinanceEntryType.transfer
          ? destinationWallet
          : null,
      createdAt: createdAt ?? DateTime.now(),
      note: note?.trim().isEmpty == true ? null : note?.trim(),
      sourceKey: existingEntry?.sourceKey,
      origin: effectiveOrigin,
    );
    if (index < 0) {
      _financeEntries.add(entry);
    } else {
      _financeEntries[index] = entry;
    }
    _emitFinanceState();
    return true;
  }

  bool deleteFinanceEntry(int entryId) {
    final entry = _financeEntries
        .where((entry) => entry.id == entryId)
        .firstOrNull;
    if (entry == null || !_isFinanceEntryEditable(entry)) {
      return false;
    }
    final previousLength = _financeEntries.length;
    _financeEntries.removeWhere((entry) => entry.id == entryId);
    if (_financeEntries.length == previousLength) return false;
    _emitFinanceState();
    return true;
  }

  bool _isFinanceEntryEditable(FinanceEntry entry) {
    if (entry.isLinked) return false;
    if (entry.origin != FinanceEntryOrigin.cashManagement) return true;
    return _isCashSessionOpenForEntry(entry);
  }

  bool _isCashSessionOpenForEntry(FinanceEntry entry) {
    final sourceKey = entry.sourceKey;
    final session = _activeFinanceCashSession;
    return session != null && sourceKey == _cashSessionSourceKey(session.id);
  }

  bool openFinanceCashSession({
    required int openingCashInRupiah,
    DateTime? openedAt,
  }) {
    if (_activeFinanceCashSession != null || openingCashInRupiah < 0) {
      return false;
    }
    _activeFinanceCashSession = FinanceCashSession(
      id: _nextFinanceCashSessionId++,
      openedAt: openedAt ?? DateTime.now(),
      openingCashInRupiah: openingCashInRupiah,
    );
    _emitFinanceState();
    return true;
  }

  bool addFinanceCashMovement({
    required bool isCashIn,
    required int amountInRupiah,
    String? note,
    DateTime? createdAt,
  }) {
    final session = _activeFinanceCashSession;
    final movementDate = createdAt ?? DateTime.now();
    if (session == null ||
        amountInRupiah <= 0 ||
        _dateOnly(movementDate).isAfter(_dateOnly(DateTime.now())) ||
        movementDate.isBefore(session.openedAt)) {
      return false;
    }
    final expectedBefore = _expectedCashForSession(session);
    if (!isCashIn && amountInRupiah > expectedBefore) return false;
    _financeEntries.insert(
      0,
      FinanceEntry(
        id: _nextFinanceEntryId++,
        type: isCashIn ? FinanceEntryType.income : FinanceEntryType.expense,
        category: isCashIn
            ? FinanceEntryCategory.cashIn
            : FinanceEntryCategory.cashOut,
        title: isCashIn ? 'Kas masuk' : 'Kas keluar',
        amountInRupiah: amountInRupiah,
        wallet: FinanceWallet.cash,
        createdAt: movementDate,
        note: note?.trim().isEmpty == true ? null : note?.trim(),
        sourceKey: _cashSessionSourceKey(session.id),
        origin: FinanceEntryOrigin.cashManagement,
      ),
    );
    _emitFinanceState();
    return true;
  }

  bool closeFinanceCashSession({
    required int actualCashInRupiah,
    DateTime? closedAt,
  }) {
    final session = _activeFinanceCashSession;
    final closingDate = closedAt ?? DateTime.now();
    if (session == null ||
        actualCashInRupiah < 0 ||
        closingDate.isBefore(session.openedAt)) {
      return false;
    }
    final expected = _expectedCashForSession(session, through: closingDate);
    final closedSession = session.copyWith(
      closedAt: closingDate,
      expectedCashInRupiah: expected,
      actualCashInRupiah: actualCashInRupiah,
    );
    _financeCashSessions.insert(0, closedSession);
    _activeFinanceCashSession = null;
    _emitFinanceState();
    return true;
  }

  int expectedFinanceCashInRupiah({DateTime? through}) {
    final session = _activeFinanceCashSession;
    return session == null
        ? 0
        : _expectedCashForSession(session, through: through);
  }

  int _expectedCashForSession(
    FinanceCashSession session, {
    DateTime? through,
    int? excludingEntryId,
  }) {
    final end = through ?? DateTime.now();
    var expected = session.openingCashInRupiah;
    for (final entry in _financeEntries) {
      if (entry.id == excludingEntryId) continue;
      if (entry.createdAt.isBefore(session.openedAt) ||
          entry.createdAt.isAfter(end)) {
        continue;
      }
      if (entry.origin == FinanceEntryOrigin.cashManagement &&
          entry.sourceKey == _cashSessionSourceKey(session.id)) {
        expected += entry.isIncome
            ? entry.amountInRupiah
            : -entry.amountInRupiah;
      } else if (entry.origin == FinanceEntryOrigin.sale &&
          entry.isIncome &&
          entry.wallet == FinanceWallet.cash) {
        expected += entry.amountInRupiah;
      }
    }
    return expected;
  }

  String _cashSessionSourceKey(int sessionId) => 'cash-session:$sessionId';

  static List<FinanceEntryCategory> financeCategoriesFor(
    FinanceEntryType type,
  ) => switch (type) {
    FinanceEntryType.expense => const [
      FinanceEntryCategory.inventory,
      FinanceEntryCategory.rent,
      FinanceEntryCategory.utilities,
      FinanceEntryCategory.wages,
      FinanceEntryCategory.marketing,
      FinanceEntryCategory.maintenance,
      FinanceEntryCategory.transport,
      FinanceEntryCategory.otherExpense,
      FinanceEntryCategory.ownerWithdrawal,
      FinanceEntryCategory.loanRepayment,
    ],
    FinanceEntryType.income => const [
      FinanceEntryCategory.ownerContribution,
      FinanceEntryCategory.loan,
      FinanceEntryCategory.otherIncome,
    ],
    FinanceEntryType.transfer => const [FinanceEntryCategory.transfer],
  };

  List<FinanceEntry> financeEntriesForWallet(FinanceWallet wallet) {
    final entries =
        _financeEntries
            .where(
              (entry) =>
                  entry.wallet == wallet || entry.destinationWallet == wallet,
            )
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(entries);
  }

  bool hasCatalogIngredient(String name, {String? excludingName}) {
    final normalizedName = name.trim().toLowerCase();
    final normalizedExcludedName = excludingName?.trim().toLowerCase();
    return _allCatalogIngredients.any(
      (ingredient) =>
          ingredient.name.trim().toLowerCase() == normalizedName &&
          ingredient.name.trim().toLowerCase() != normalizedExcludedName,
    );
  }

  bool addCatalogIngredient(CatalogIngredient ingredient) {
    final name = ingredient.name.trim();
    final unit = ingredient.unit.trim();
    if (name.isEmpty ||
        unit.isEmpty ||
        ingredient.stockAlert < 0 ||
        !ingredient.stockAlert.isFinite ||
        hasCatalogIngredient(name)) {
      return false;
    }

    _allCatalogIngredients.add(
      CatalogIngredient(
        name: name,
        unit: unit,
        stockAlert: ingredient.stockAlert,
        imageBytes: ingredient.imageBytes,
        currentStock: ingredient.currentStock,
        averageUnitCostInRupiah: ingredient.averageUnitCostInRupiah,
        unitCostInRupiah: ingredient.unitCostInRupiah,
        packagePurchasePriceInRupiah: ingredient.packagePurchasePriceInRupiah,
        packageSizeLabel: ingredient.packageSizeLabel,
        inventoryValueInRupiah: ingredient.inventoryValueInRupiah,
        usedQuantity: ingredient.usedQuantity,
        usedInMenuItems: ingredient.usedInMenuItems,
        refillHistory: ingredient.refillHistory,
        stocktakeHistory: ingredient.stocktakeHistory,
        discardHistory: ingredient.discardHistory,
      ),
    );
    _emitUpdatedState();
    return true;
  }

  int deleteCatalogIngredients(Iterable<String> ingredientNames) {
    final normalizedNames = ingredientNames
        .map((name) => name.trim().toLowerCase())
        .where((name) => name.isNotEmpty)
        .toSet();
    if (normalizedNames.isEmpty) return 0;

    final previousCount = _allCatalogIngredients.length;
    _allCatalogIngredients.removeWhere(
      (ingredient) =>
          normalizedNames.contains(ingredient.name.trim().toLowerCase()),
    );
    final deletedCount = previousCount - _allCatalogIngredients.length;
    if (deletedCount > 0) _emitUpdatedState();
    return deletedCount;
  }

  bool updateCatalogIngredient(
    String currentName,
    CatalogIngredient ingredient,
  ) {
    final normalizedCurrentName = currentName.trim().toLowerCase();
    final index = _allCatalogIngredients.indexWhere(
      (candidate) =>
          candidate.name.trim().toLowerCase() == normalizedCurrentName,
    );
    final name = ingredient.name.trim();
    final unit = ingredient.unit.trim();
    if (index < 0 ||
        name.isEmpty ||
        unit.isEmpty ||
        ingredient.stockAlert < 0 ||
        !ingredient.stockAlert.isFinite ||
        hasCatalogIngredient(name, excludingName: currentName)) {
      return false;
    }

    // Keep purchase links valid when the ingredient is renamed.
    final oldPrefix = 'stock-refill:$normalizedCurrentName:';
    for (
      var financeIndex = 0;
      financeIndex < _financeEntries.length;
      financeIndex++
    ) {
      final entry = _financeEntries[financeIndex];
      if (entry.sourceKey?.startsWith(oldPrefix) ?? false) {
        _financeEntries[financeIndex] = entry.copyWith(
          title: name,
          sourceKey:
              'stock-refill:${name.toLowerCase()}:${entry.sourceKey!.substring(oldPrefix.length)}',
        );
      }
    }

    _allCatalogIngredients[index] = _allCatalogIngredients[index].copyWith(
      name: name,
      unit: unit,
      stockAlert: ingredient.stockAlert,
      imageBytes: ingredient.imageBytes,
    );
    _emitUpdatedState(recalculateFinance: true);
    return true;
  }

  bool addCatalogIngredientStock({
    required String ingredientName,
    required double quantity,
    required int totalCostInRupiah,
    DateTime? transactionDate,
    bool recordAsExpense = false,
    CatalogStockFundingSource? fundingSource,
    String? reason,
  }) {
    final index = _catalogIngredientIndex(ingredientName);
    if (index < 0 ||
        quantity <= 0 ||
        !quantity.isFinite ||
        totalCostInRupiah <= 0 ||
        (recordAsExpense && fundingSource == null)) {
      return false;
    }

    final ingredient = _allCatalogIngredients[index];
    final nextStock = ingredient.currentStock + quantity;
    final nextInventoryValue =
        ingredient.inventoryValueInRupiah + totalCostInRupiah;
    final nextAverageUnitCost = (nextInventoryValue / nextStock).round();
    final recordedAt = DateTime.now();
    final refillDate = transactionDate ?? recordedAt;
    final normalizedReason = reason?.trim();
    final refill = CatalogStockRefill(
      quantity: quantity,
      totalCostInRupiah: totalCostInRupiah,
      createdAt: DateTime(
        refillDate.year,
        refillDate.month,
        refillDate.day,
        recordedAt.hour,
        recordedAt.minute,
        recordedAt.second,
      ),
      reason: normalizedReason == null || normalizedReason.isEmpty
          ? null
          : normalizedReason,
      recordAsExpense: recordAsExpense,
      fundingSource: recordAsExpense ? fundingSource : null,
    );

    _allCatalogIngredients[index] = ingredient.copyWith(
      currentStock: nextStock,
      averageUnitCostInRupiah: nextAverageUnitCost,
      inventoryValueInRupiah: nextInventoryValue,
      refillHistory: [refill, ...ingredient.refillHistory],
    );
    if (recordAsExpense && fundingSource != null) {
      _financeEntries.insert(
        0,
        FinanceEntry(
          id: _nextFinanceEntryId++,
          type: FinanceEntryType.expense,
          category: FinanceEntryCategory.inventory,
          title: ingredient.name,
          amountInRupiah: totalCostInRupiah,
          wallet: fundingSource == CatalogStockFundingSource.businessCash
              ? FinanceWallet.cash
              : FinanceWallet.bank,
          createdAt: refill.createdAt,
          note: normalizedReason,
          sourceKey: _stockRefillFinanceKey(ingredient.name, refill.createdAt),
          origin: FinanceEntryOrigin.inventory,
        ),
      );
    }
    if (recordAsExpense) {
      _emitUpdatedState(recalculateFinance: true);
    } else {
      _emitUpdatedState();
    }
    return true;
  }

  bool updateCatalogIngredientExpense({
    required String ingredientName,
    required DateTime refillDate,
    required int amountInRupiah,
    String? note,
  }) {
    return _updateCatalogIngredientRefill(
      ingredientName: ingredientName,
      refillDate: refillDate,
      amountInRupiah: amountInRupiah,
      note: note,
      requireExpense: true,
    );
  }

  bool updateCatalogIngredientRefill({
    required String ingredientName,
    required DateTime refillDate,
    required int amountInRupiah,
    String? note,
  }) {
    return _updateCatalogIngredientRefill(
      ingredientName: ingredientName,
      refillDate: refillDate,
      amountInRupiah: amountInRupiah,
      note: note,
      requireExpense: false,
    );
  }

  bool _updateCatalogIngredientRefill({
    required String ingredientName,
    required DateTime refillDate,
    required int amountInRupiah,
    required String? note,
    required bool requireExpense,
  }) {
    final ingredientIndex = _catalogIngredientIndex(ingredientName);
    if (ingredientIndex < 0 || amountInRupiah <= 0) return false;

    final ingredient = _allCatalogIngredients[ingredientIndex];
    final refillIndex = ingredient.refillHistory.indexWhere(
      (refill) =>
          refill.createdAt == refillDate &&
          (!requireExpense || refill.recordAsExpense),
    );
    if (refillIndex < 0) return false;

    final previousRefill = ingredient.refillHistory[refillIndex];
    final adjustedInventoryValue = ingredient.currentStock > 0
        ? ingredient.inventoryValueInRupiah +
              amountInRupiah -
              previousRefill.totalCostInRupiah
        : ingredient.inventoryValueInRupiah;
    if (ingredient.currentStock > 0 && adjustedInventoryValue < 0) {
      return false;
    }

    final normalizedNote = note?.trim();
    final updatedRefill = CatalogStockRefill(
      quantity: previousRefill.quantity,
      totalCostInRupiah: amountInRupiah,
      createdAt: previousRefill.createdAt,
      reason: normalizedNote == null || normalizedNote.isEmpty
          ? null
          : normalizedNote,
      recordAsExpense: previousRefill.recordAsExpense,
      fundingSource: previousRefill.fundingSource,
    );
    final updatedRefills = [...ingredient.refillHistory];
    updatedRefills[refillIndex] = updatedRefill;
    final financeIndex = _financeEntries.indexWhere(
      (entry) =>
          entry.sourceKey ==
          _stockRefillFinanceKey(ingredient.name, previousRefill.createdAt),
    );
    if (financeIndex >= 0) {
      _financeEntries[financeIndex] = _financeEntries[financeIndex].copyWith(
        amountInRupiah: amountInRupiah,
        note: normalizedNote == null || normalizedNote.isEmpty
            ? null
            : normalizedNote,
        clearNote: normalizedNote == null || normalizedNote.isEmpty,
      );
    }

    _allCatalogIngredients[ingredientIndex] = ingredient.copyWith(
      averageUnitCostInRupiah: ingredient.currentStock > 0
          ? (adjustedInventoryValue / ingredient.currentStock).round()
          : ingredient.averageUnitCostInRupiah,
      inventoryValueInRupiah: adjustedInventoryValue,
      refillHistory: updatedRefills,
    );
    _emitUpdatedState(recalculateFinance: true);
    return true;
  }

  bool deleteCatalogIngredientExpense({
    required String ingredientName,
    required DateTime refillDate,
  }) {
    final ingredientIndex = _catalogIngredientIndex(ingredientName);
    if (ingredientIndex < 0) return false;

    final ingredient = _allCatalogIngredients[ingredientIndex];
    final refillIndex = ingredient.refillHistory.indexWhere(
      (refill) => refill.createdAt == refillDate && refill.recordAsExpense,
    );
    if (refillIndex < 0) return false;

    final previousRefill = ingredient.refillHistory[refillIndex];
    final updatedRefills = [...ingredient.refillHistory];
    updatedRefills[refillIndex] = CatalogStockRefill(
      quantity: previousRefill.quantity,
      totalCostInRupiah: previousRefill.totalCostInRupiah,
      createdAt: previousRefill.createdAt,
      reason: previousRefill.reason,
    );
    _financeEntries.removeWhere(
      (entry) =>
          entry.sourceKey ==
          _stockRefillFinanceKey(ingredient.name, previousRefill.createdAt),
    );

    _allCatalogIngredients[ingredientIndex] = ingredient.copyWith(
      refillHistory: updatedRefills,
    );
    _emitUpdatedState(recalculateFinance: true);
    return true;
  }

  bool updateCatalogIngredientStockMovementNote({
    required String ingredientName,
    required CatalogStockMovementSource source,
    required DateTime movementDate,
    required String note,
  }) {
    final ingredientIndex = _catalogIngredientIndex(ingredientName);
    if (ingredientIndex < 0) return false;

    final ingredient = _allCatalogIngredients[ingredientIndex];
    final normalizedNote = note.trim();
    switch (source) {
      case CatalogStockMovementSource.refill:
        final refillIndex = ingredient.refillHistory.indexWhere(
          (refill) => refill.createdAt == movementDate,
        );
        if (refillIndex < 0) return false;

        final previousRefill = ingredient.refillHistory[refillIndex];
        final updatedRefills = [...ingredient.refillHistory];
        updatedRefills[refillIndex] = CatalogStockRefill(
          quantity: previousRefill.quantity,
          totalCostInRupiah: previousRefill.totalCostInRupiah,
          createdAt: previousRefill.createdAt,
          reason: normalizedNote.isEmpty ? null : normalizedNote,
          recordAsExpense: previousRefill.recordAsExpense,
          fundingSource: previousRefill.fundingSource,
        );
        final financeIndex = _financeEntries.indexWhere(
          (entry) =>
              entry.sourceKey ==
              _stockRefillFinanceKey(ingredient.name, previousRefill.createdAt),
        );
        if (financeIndex >= 0) {
          _financeEntries[financeIndex] = _financeEntries[financeIndex]
              .copyWith(
                note: normalizedNote.isEmpty ? null : normalizedNote,
                clearNote: normalizedNote.isEmpty,
              );
        }
        _allCatalogIngredients[ingredientIndex] = ingredient.copyWith(
          refillHistory: updatedRefills,
        );
      case CatalogStockMovementSource.stocktake:
        if (normalizedNote.isEmpty) return false;
        final stocktakeIndex = ingredient.stocktakeHistory.indexWhere(
          (stocktake) => stocktake.createdAt == movementDate,
        );
        if (stocktakeIndex < 0) return false;

        final previousStocktake = ingredient.stocktakeHistory[stocktakeIndex];
        final updatedStocktakes = [...ingredient.stocktakeHistory];
        updatedStocktakes[stocktakeIndex] = CatalogStocktake(
          previousStock: previousStocktake.previousStock,
          actualStock: previousStocktake.actualStock,
          valueChangeInRupiah: previousStocktake.valueChangeInRupiah,
          reason: normalizedNote,
          createdAt: previousStocktake.createdAt,
        );
        _allCatalogIngredients[ingredientIndex] = ingredient.copyWith(
          stocktakeHistory: updatedStocktakes,
        );
      case CatalogStockMovementSource.discard:
        if (normalizedNote.isEmpty) return false;
        final discardIndex = ingredient.discardHistory.indexWhere(
          (discard) => discard.createdAt == movementDate,
        );
        if (discardIndex < 0) return false;

        final previousDiscard = ingredient.discardHistory[discardIndex];
        final updatedDiscards = [...ingredient.discardHistory];
        updatedDiscards[discardIndex] = CatalogStockDiscard(
          quantity: previousDiscard.quantity,
          valueInRupiah: previousDiscard.valueInRupiah,
          reason: normalizedNote,
          createdAt: previousDiscard.createdAt,
        );
        _allCatalogIngredients[ingredientIndex] = ingredient.copyWith(
          discardHistory: updatedDiscards,
        );
    }

    _emitUpdatedState(
      recalculateFinance: source == CatalogStockMovementSource.refill,
    );
    return true;
  }

  bool deleteCatalogIngredientStockMovement({
    required String ingredientName,
    required CatalogStockMovementSource source,
    required DateTime movementDate,
  }) {
    final ingredientIndex = _catalogIngredientIndex(ingredientName);
    if (ingredientIndex < 0) return false;

    final ingredient = _allCatalogIngredients[ingredientIndex];
    var nextStock = ingredient.currentStock;
    var nextInventoryValue = ingredient.inventoryValueInRupiah;
    final updatedRefills = [...ingredient.refillHistory];
    final updatedStocktakes = [...ingredient.stocktakeHistory];
    final updatedDiscards = [...ingredient.discardHistory];

    switch (source) {
      case CatalogStockMovementSource.refill:
        final movementIndex = updatedRefills.indexWhere(
          (refill) => refill.createdAt == movementDate,
        );
        if (movementIndex < 0) return false;
        final movement = updatedRefills.removeAt(movementIndex);
        nextStock -= movement.quantity;
        nextInventoryValue -= movement.totalCostInRupiah;
      case CatalogStockMovementSource.stocktake:
        final movementIndex = updatedStocktakes.indexWhere(
          (stocktake) => stocktake.createdAt == movementDate,
        );
        if (movementIndex < 0) return false;
        final movement = updatedStocktakes.removeAt(movementIndex);
        nextStock -= movement.actualStock - movement.previousStock;
        nextInventoryValue -= movement.valueChangeInRupiah;
      case CatalogStockMovementSource.discard:
        final movementIndex = updatedDiscards.indexWhere(
          (discard) => discard.createdAt == movementDate,
        );
        if (movementIndex < 0) return false;
        final movement = updatedDiscards.removeAt(movementIndex);
        nextStock += movement.quantity;
        nextInventoryValue += movement.valueInRupiah;
    }

    if (nextStock < 0 || nextInventoryValue < 0) return false;

    if (source == CatalogStockMovementSource.refill) {
      _financeEntries.removeWhere(
        (entry) =>
            entry.sourceKey ==
            _stockRefillFinanceKey(ingredient.name, movementDate),
      );
    }

    _allCatalogIngredients[ingredientIndex] = ingredient.copyWith(
      currentStock: nextStock,
      averageUnitCostInRupiah: nextStock > 0
          ? (nextInventoryValue / nextStock).round()
          : ingredient.averageUnitCostInRupiah,
      inventoryValueInRupiah: nextInventoryValue,
      refillHistory: updatedRefills,
      stocktakeHistory: updatedStocktakes,
      discardHistory: updatedDiscards,
    );
    _emitUpdatedState(
      recalculateFinance: source == CatalogStockMovementSource.refill,
    );
    return true;
  }

  bool setCatalogIngredientStock({
    required String ingredientName,
    required double actualStock,
    required String reason,
  }) {
    final index = _catalogIngredientIndex(ingredientName);
    final normalizedReason = reason.trim();
    if (index < 0 ||
        actualStock < 0 ||
        !actualStock.isFinite ||
        normalizedReason.isEmpty) {
      return false;
    }

    final ingredient = _allCatalogIngredients[index];
    final valueChangeInRupiah =
        ((actualStock - ingredient.currentStock) *
                _averageUnitCostForValuation(ingredient))
            .round();
    final nextInventoryValue =
        ingredient.inventoryValueInRupiah + valueChangeInRupiah;
    if (nextInventoryValue < 0) return false;

    final stocktake = CatalogStocktake(
      previousStock: ingredient.currentStock,
      actualStock: actualStock,
      valueChangeInRupiah: valueChangeInRupiah,
      reason: normalizedReason,
      createdAt: DateTime.now(),
    );
    _allCatalogIngredients[index] = ingredient.copyWith(
      currentStock: actualStock,
      averageUnitCostInRupiah: actualStock > 0
          ? (nextInventoryValue / actualStock).round()
          : ingredient.averageUnitCostInRupiah,
      inventoryValueInRupiah: nextInventoryValue,
      stocktakeHistory: [stocktake, ...ingredient.stocktakeHistory],
    );
    _emitUpdatedState();
    return true;
  }

  bool discardCatalogIngredientStock({
    required String ingredientName,
    required double quantity,
    required String reason,
  }) {
    final index = _catalogIngredientIndex(ingredientName);
    final normalizedReason = reason.trim();
    if (index < 0 ||
        quantity <= 0 ||
        !quantity.isFinite ||
        normalizedReason.isEmpty) {
      return false;
    }

    final ingredient = _allCatalogIngredients[index];
    if (quantity > ingredient.currentStock) return false;

    final valueInRupiah = (_averageUnitCostForValuation(ingredient) * quantity)
        .round()
        .clamp(0, ingredient.inventoryValueInRupiah)
        .toInt();
    final nextStock = ingredient.currentStock - quantity;
    final nextInventoryValue =
        ingredient.inventoryValueInRupiah - valueInRupiah;
    final discard = CatalogStockDiscard(
      quantity: quantity,
      valueInRupiah: valueInRupiah,
      reason: normalizedReason,
      createdAt: DateTime.now(),
    );
    _allCatalogIngredients[index] = ingredient.copyWith(
      currentStock: nextStock,
      averageUnitCostInRupiah: nextStock > 0
          ? (nextInventoryValue / nextStock).round()
          : ingredient.averageUnitCostInRupiah,
      inventoryValueInRupiah: nextInventoryValue,
      discardHistory: [discard, ...ingredient.discardHistory],
    );
    _emitUpdatedState();
    return true;
  }

  int _catalogIngredientIndex(String name) {
    final normalizedName = name.trim().toLowerCase();
    return _allCatalogIngredients.indexWhere(
      (ingredient) => ingredient.name.trim().toLowerCase() == normalizedName,
    );
  }

  String _stockRefillFinanceKey(String ingredientName, DateTime createdAt) =>
      'stock-refill:${ingredientName.trim().toLowerCase()}:${createdAt.toIso8601String()}';

  double _averageUnitCostForValuation(CatalogIngredient ingredient) {
    if (ingredient.currentStock > 0) {
      return ingredient.inventoryValueInRupiah / ingredient.currentStock;
    }
    return ingredient.averageUnitCostInRupiah.toDouble();
  }

  static String formatRupiah(int amount) {
    final digits = amount.toString();
    final grouped = digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );
    return 'Rp$grouped';
  }

  Future<void> load() async {
    emit(state.copyWith(isLoading: true, clearErrorMessage: true));

    try {
      final products = await _saleRepository.getProducts();
      if (_allProducts.isEmpty) {
        _allProducts = List<SaleProduct>.unmodifiable(products);
      } else {
        final existingIds = _allProducts.map((product) => product.id).toSet();
        _allProducts = List<SaleProduct>.unmodifiable([
          ..._allProducts,
          for (final product in products)
            if (existingIds.add(product.id)) product,
        ]);
      }
      _rebuildCatalogIngredientUsage();
      _emitUpdatedState(isLoading: false, clearErrorMessage: true);
    } on SaleRepositoryException catch (error) {
      emit(state.copyWith(isLoading: false, errorMessage: error.message));
    }
  }

  bool hasCatalogProduct(String name, {String? excludingId}) {
    final normalizedName = name.trim().toLowerCase();
    if (normalizedName.isEmpty) return false;
    return _allProducts.any(
      (product) =>
          product.id != excludingId &&
          product.name.trim().toLowerCase() == normalizedName,
    );
  }

  bool addCatalogProduct(SaleProduct product) {
    final name = product.name.trim();
    if (name.isEmpty || hasCatalogProduct(name)) return false;

    final normalizedProduct = SaleProduct(
      id: _uniqueProductId(product.id, name),
      name: name,
      category: product.category,
      priceInRupiah: product.priceInRupiah,
      isPopular: product.isPopular,
      monthlyOperationalServingTarget: product.monthlyOperationalServingTarget,
      recipe: product.recipe,
      operationalCosts: product.operationalCosts,
    );
    _allProducts = List<SaleProduct>.unmodifiable([
      ..._allProducts,
      normalizedProduct,
    ]);
    _rebuildCatalogIngredientUsage();
    _emitUpdatedState(isLoading: false);
    return true;
  }

  bool updateCatalogProduct(String productId, SaleProduct product) {
    final productIndex = _allProducts.indexWhere(
      (candidate) => candidate.id == productId,
    );
    final name = product.name.trim();
    final duplicateName = _allProducts.any(
      (candidate) =>
          candidate.id != productId &&
          candidate.name.trim().toLowerCase() == name.toLowerCase(),
    );
    if (productIndex < 0 || name.isEmpty || duplicateName) return false;

    final updatedProduct = SaleProduct(
      id: productId,
      name: name,
      category: product.category,
      priceInRupiah: product.priceInRupiah,
      isPopular: product.isPopular,
      monthlyOperationalServingTarget: product.monthlyOperationalServingTarget,
      recipe: product.recipe,
      operationalCosts: product.operationalCosts,
    );
    final updatedProducts = [..._allProducts];
    updatedProducts[productIndex] = updatedProduct;
    _allProducts = List<SaleProduct>.unmodifiable(updatedProducts);
    _rebuildCatalogIngredientUsage();
    _emitUpdatedState(isLoading: false);
    return true;
  }

  bool deleteCatalogProduct(String productId) {
    final productIndex = _allProducts.indexWhere(
      (product) => product.id == productId,
    );
    if (productIndex < 0) return false;

    final updatedProducts = [..._allProducts]..removeAt(productIndex);
    _allProducts = List<SaleProduct>.unmodifiable(updatedProducts);
    _quantities.remove(productId);
    _customPrices.remove(productId);
    _itemNotes.remove(productId);
    _rebuildCatalogIngredientUsage();
    _emitUpdatedState(isLoading: false);
    return true;
  }

  void _rebuildCatalogIngredientUsage() {
    for (var index = 0; index < _allCatalogIngredients.length; index++) {
      final ingredient = _allCatalogIngredients[index];
      final normalizedIngredientName = ingredient.name.trim().toLowerCase();
      var usedQuantity = 0.0;
      final usedInMenuItems = <String>[];
      for (final product in _allProducts) {
        var productUsesIngredient = false;
        for (final recipeIngredient in product.recipe) {
          if (recipeIngredient.ingredientName.trim().toLowerCase() !=
              normalizedIngredientName) {
            continue;
          }
          usedQuantity += recipeIngredient.quantity;
          productUsesIngredient = true;
        }
        if (productUsesIngredient) usedInMenuItems.add(product.name);
      }
      _allCatalogIngredients[index] = ingredient.copyWith(
        usedQuantity: usedQuantity,
        usedInMenuItems: usedInMenuItems,
      );
    }
  }

  String _uniqueProductId(String requestedId, String name) {
    final baseId = requestedId.trim().isEmpty
        ? _slugifyProductName(name)
        : requestedId.trim();
    var candidate = baseId;
    var suffix = 2;
    while (_allProducts.any((product) => product.id == candidate)) {
      candidate = '$baseId-$suffix';
      suffix++;
    }
    return candidate;
  }

  String _slugifyProductName(String name) {
    final slug = name
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return slug.isEmpty ? 'menu-${_allProducts.length + 1}' : slug;
  }

  void updateQuery(String query) {
    _emitUpdatedState(query: query);
  }

  void selectCategory(SaleCategoryFilter category) {
    _emitUpdatedState(categoryFilter: category);
  }

  void setRecommendedOnly(bool enabled) {
    _emitUpdatedState(recommendedOnly: enabled);
  }

  void addProduct(
    String productId, {
    int quantity = 1,
    int? customPriceInRupiah,
    String? itemNote,
  }) {
    SaleProduct? selectedProduct;
    for (final product in _allProducts) {
      if (product.id == productId) {
        selectedProduct = product;
        break;
      }
    }
    if (selectedProduct == null ||
        quantity <= 0 ||
        (customPriceInRupiah != null && customPriceInRupiah <= 0) ||
        state.receipt != null) {
      return;
    }

    final availableServingCount = _availableServingCountForProduct(
      selectedProduct,
      _catalogIngredientsByName,
    );
    final nextQuantity = (_quantities[productId] ?? 0) + quantity;
    if (nextQuantity > availableServingCount) return;

    _quantities[productId] = nextQuantity;
    if (customPriceInRupiah != null) {
      _customPrices[productId] = customPriceInRupiah;
    }
    if (itemNote != null) _itemNotes[productId] = itemNote.trim();
    _emitUpdatedState();
  }

  void updateQuantity(String productId, int quantity) {
    if (quantity < 0 || state.receipt != null) return;
    if (quantity == 0) {
      _quantities.remove(productId);
      _customPrices.remove(productId);
      _itemNotes.remove(productId);
    } else {
      SaleProduct? selectedProduct;
      for (final product in _allProducts) {
        if (product.id == productId) {
          selectedProduct = product;
          break;
        }
      }
      if (selectedProduct == null) return;
      final availableServingCount = _availableServingCountForProduct(
        selectedProduct,
        _catalogIngredientsByName,
      );
      if (quantity > availableServingCount) return;
      _quantities[productId] = quantity;
    }
    _emitUpdatedState();
  }

  void removeProduct(String productId) {
    if (state.receipt != null) return;
    _quantities.remove(productId);
    _customPrices.remove(productId);
    _itemNotes.remove(productId);
    _emitUpdatedState();
  }

  void setCustomer(String? customer) {
    if (customer == null ||
        state.receipt != null ||
        !SaleUiState.customers.contains(customer)) {
      return;
    }
    emit(state.copyWith(selectedCustomer: customer));
  }

  void setPaymentMethod(SalePaymentMethod? paymentMethod) {
    if (paymentMethod == null || state.receipt != null) return;
    emit(state.copyWith(paymentMethod: paymentMethod));
  }

  void setCashReceivedInput(String input) {
    if (state.receipt != null) return;
    final digitsOnly = input.replaceAll(RegExp('[^0-9]'), '');
    if (digitsOnly == state.cashReceivedInput) return;
    emit(
      state.copyWith(
        cashReceivedInput: digitsOnly,
        financeEntries: state.financeEntries,
        visibleFinanceEntries: state.visibleFinanceEntries,
        financeSummary: state.financeSummary,
      ),
    );
  }

  void setCashReceivedAmount(int amount) {
    setCashReceivedInput(amount.toString());
  }

  int get suggestedCashAmount {
    final total = state.totalInRupiah;
    if (total <= 0) return _suggestedCashIncrement;
    final rounded =
        ((total + _suggestedCashIncrement - 1) ~/ _suggestedCashIncrement) *
        _suggestedCashIncrement;
    return rounded == total ? total + _suggestedCashIncrement : rounded;
  }

  void selectSalesPeriod(SaleSalesPeriod? period) {
    if (period == null) return;

    final today = _dateOnly(DateTime.now());
    final range = _salesDateRange(
      period: period,
      today: today,
      customStartDate: state.customSalesStartDate,
      customEndDate: state.customSalesEndDate,
    );
    emit(
      state.copyWith(
        salesPeriod: period,
        salesRangeStartDate: range.start,
        salesRangeEndDate: range.end,
        productSalesSummaries: _buildProductSalesSummaries(
          transactions: _completedSales,
          startDate: range.start,
          endDate: range.end,
        ),
      ),
    );
  }

  void setCustomSalesDateRange({
    required DateTime startDate,
    required DateTime endDate,
  }) {
    var normalizedStartDate = _dateOnly(startDate);
    var normalizedEndDate = _dateOnly(endDate);
    if (normalizedStartDate.isAfter(normalizedEndDate)) {
      final previousStartDate = normalizedStartDate;
      normalizedStartDate = normalizedEndDate;
      normalizedEndDate = previousStartDate;
    }

    emit(
      state.copyWith(
        salesPeriod: SaleSalesPeriod.custom,
        customSalesStartDate: normalizedStartDate,
        customSalesEndDate: normalizedEndDate,
        salesRangeStartDate: normalizedStartDate,
        salesRangeEndDate: normalizedEndDate,
        productSalesSummaries: _buildProductSalesSummaries(
          transactions: _completedSales,
          startDate: normalizedStartDate,
          endDate: normalizedEndDate,
        ),
      ),
    );
  }

  SaleReceipt? completeSale() {
    if (!state.canCompleteSale) return null;

    final completedAt = DateTime.now();
    final receipt = SaleReceipt(
      itemCount: state.itemCount,
      totalInRupiah: state.totalInRupiah,
      totalLabel: formatRupiah(state.totalInRupiah),
      paymentMethodLabel: state.paymentMethod.label,
      customerName: state.selectedCustomer,
      cashReceivedInRupiah: state.paymentMethod == SalePaymentMethod.cash
          ? state.cashReceivedInRupiah
          : state.totalInRupiah,
      changeInRupiah: state.changeInRupiah,
      items: state.cartItems,
    );
    final transaction = SaleTransaction(
      id: _nextSaleId++,
      completedAt: completedAt,
      items: [
        for (final item in state.cartItems)
          SaleTransactionLine(
            productId: item.productId,
            name: item.name,
            category: item.category,
            quantity: item.quantity,
            unitPriceInRupiah: item.itemPriceInRupiah,
            unitCostInRupiah: item.unitCostInRupiah,
          ),
      ],
    );
    _completedSales.add(transaction);
    _financeEntries.insert(
      0,
      FinanceEntry(
        id: _nextFinanceEntryId++,
        type: FinanceEntryType.income,
        category: FinanceEntryCategory.sales,
        title: 'Penjualan',
        amountInRupiah: transaction.netSalesInRupiah,
        wallet: state.paymentMethod == SalePaymentMethod.cash
            ? FinanceWallet.cash
            : FinanceWallet.bank,
        createdAt: completedAt,
        // Actual operating expenses are recognized separately in finance.
        // Use only recipe cost here to avoid counting allocated overhead twice.
        costOfGoodsInRupiah: state.cartItems.fold(0, (total, item) {
          final product = _allProducts.firstWhere(
            (product) => product.id == item.productId,
          );
          final ingredients = _catalogIngredientsByName;
          return total +
              product.recipe.fold<int>(0, (cost, recipe) {
                    final ingredient =
                        ingredients[recipe.ingredientName.trim().toLowerCase()];
                    final recipeCost = ingredient == null
                        ? recipe.costInRupiah
                        : (_averageUnitCostForValuation(ingredient) *
                                  recipe.quantity)
                              .round();
                    return cost + recipeCost;
                  }) *
                  item.quantity;
        }),
        sourceKey: 'sale:${transaction.id}',
        origin: FinanceEntryOrigin.sale,
        note: '${transaction.itemCount} item',
      ),
    );
    final today = _dateOnly(completedAt);
    final salesDateRange = _salesDateRange(
      period: state.salesPeriod,
      today: today,
      customStartDate: state.customSalesStartDate,
      customEndDate: state.customSalesEndDate,
    );
    final salesDateRangeChanged =
        salesDateRange.start != state.salesRangeStartDate ||
        salesDateRange.end != state.salesRangeEndDate;
    final transactionIsInSalesRange =
        !today.isBefore(salesDateRange.start) &&
        !today.isAfter(salesDateRange.end);
    final productSalesSummaries = salesDateRangeChanged
        ? _buildProductSalesSummaries(
            transactions: _completedSales,
            startDate: salesDateRange.start,
            endDate: salesDateRange.end,
          )
        : transactionIsInSalesRange
        ? _appendTransactionToProductSalesSummaries(transaction)
        : state.productSalesSummaries;
    _quantities.clear();
    _customPrices.clear();
    _itemNotes.clear();
    emit(
      state.copyWith(
        cartItems: const [],
        receipt: receipt,
        salesRangeStartDate: salesDateRange.start,
        salesRangeEndDate: salesDateRange.end,
        productSalesSummaries: productSalesSummaries,
      ),
    );
    _emitFinanceState();
    return receipt;
  }

  void clearOrder() {
    _quantities.clear();
    _customPrices.clear();
    _itemNotes.clear();
    emit(
      state.copyWith(
        cartItems: const [],
        cashReceivedInput: '',
        clearReceipt: true,
      ),
    );
  }

  void startNewSale() {
    _quantities.clear();
    _customPrices.clear();
    _itemNotes.clear();
    emit(
      state.copyWith(
        cartItems: const [],
        selectedCustomer: SaleUiState.customers.first,
        paymentMethod: SalePaymentMethod.cash,
        cashReceivedInput: '',
        clearReceipt: true,
      ),
    );
  }

  void _emitUpdatedState({
    bool? isLoading,
    String? errorMessage,
    bool clearErrorMessage = false,
    String? query,
    SaleCategoryFilter? categoryFilter,
    bool? recommendedOnly,
    String? cashReceivedInput,
    bool recalculateFinance = false,
  }) {
    final nextQuery = query ?? state.query;
    final nextCategory = categoryFilter ?? state.categoryFilter;
    final nextRecommendedOnly = recommendedOnly ?? state.recommendedOnly;
    final normalizedQuery = nextQuery.trim().toLowerCase();
    final ingredientsByName = <String, CatalogIngredient>{
      for (final ingredient in _allCatalogIngredients)
        ingredient.name.trim().toLowerCase(): ingredient,
    };
    final productsById = <String, SaleProduct>{
      for (final product in _allProducts) product.id: product,
    };
    for (final entry in _quantities.entries.toList(growable: false)) {
      final product = productsById[entry.key];
      final availableServingCount = product == null
          ? 0
          : _availableServingCountForProduct(product, ingredientsByName);
      if (availableServingCount <= 0) {
        _quantities.remove(entry.key);
        _customPrices.remove(entry.key);
        _itemNotes.remove(entry.key);
      } else if (entry.value > availableServingCount) {
        _quantities[entry.key] = availableServingCount;
      }
    }
    final categoryCounts = <SaleCategoryFilter, int>{
      SaleCategoryFilter.all: _allProducts.length,
      SaleCategoryFilter.coffee: _allProducts
          .where((product) => product.category == SaleProductCategory.coffee)
          .length,
      SaleCategoryFilter.nonCoffee: _allProducts
          .where((product) => product.category == SaleProductCategory.nonCoffee)
          .length,
      SaleCategoryFilter.snack: _allProducts
          .where((product) => product.category == SaleProductCategory.snack)
          .length,
    };
    final filteredProducts = _allProducts
        .where((product) {
          final matchesQuery =
              normalizedQuery.isEmpty ||
              product.name.toLowerCase().contains(normalizedQuery);
          final matchesCategory = switch (nextCategory) {
            SaleCategoryFilter.all => true,
            SaleCategoryFilter.coffee =>
              product.category == SaleProductCategory.coffee,
            SaleCategoryFilter.nonCoffee =>
              product.category == SaleProductCategory.nonCoffee,
            SaleCategoryFilter.snack =>
              product.category == SaleProductCategory.snack,
          };
          final matchesRecommendation =
              !nextRecommendedOnly || product.isPopular;
          return matchesQuery && matchesCategory && matchesRecommendation;
        })
        .map((product) => _toProductViewData(product, ingredientsByName))
        .toList(growable: false);
    final filteredCatalogIngredients = _allCatalogIngredients
        .where(
          (ingredient) =>
              normalizedQuery.isEmpty ||
              ingredient.name.toLowerCase().contains(normalizedQuery),
        )
        .toList(growable: false);

    final financeState = recalculateFinance
        ? _calculateFinanceState(
            entries: _financeEntries,
            period: state.financePeriod,
            filter: state.financeFilter,
            searchQuery: state.financeSearchQuery,
            chartMode: state.financeChartMode,
          )
        : null;
    final cartItems = _quantities.entries
        .map((entry) {
          final product = productsById[entry.key];
          if (product == null) return null;
          final unitPrice = _customPrices[product.id] ?? product.priceInRupiah;
          final availableServingCount = _availableServingCountForProduct(
            product,
            ingredientsByName,
          );
          final lineTotal = unitPrice * entry.value;
          return SaleCartLineViewData(
            productId: product.id,
            name: product.name,
            category: product.category,
            quantity: entry.value,
            itemPriceInRupiah: unitPrice,
            unitCostInRupiah: product.costOfGoodsInRupiah,
            itemPriceLabel: '${formatRupiah(unitPrice)} / item',
            itemNote: _itemNotes[product.id] ?? '',
            totalInRupiah: lineTotal,
            totalLabel: formatRupiah(lineTotal),
            availableServingCount: availableServingCount,
          );
        })
        .whereType<SaleCartLineViewData>()
        .toList(growable: false);

    emit(
      state.copyWith(
        isLoading: isLoading,
        errorMessage: errorMessage,
        clearErrorMessage: clearErrorMessage,
        query: nextQuery,
        categoryFilter: nextCategory,
        recommendedOnly: nextRecommendedOnly,
        categoryCounts: categoryCounts,
        products: filteredProducts,
        catalogIngredientCount: _allCatalogIngredients.length,
        catalogIngredients: filteredCatalogIngredients,
        cartItems: cartItems,
        cashReceivedInput: cashReceivedInput,
        financeEntries: recalculateFinance
            ? _financeEntries
            : state.financeEntries,
        visibleFinanceEntries:
            financeState?.visibleEntries ?? state.visibleFinanceEntries,
        financeSummary: financeState?.summary ?? state.financeSummary,
        financeChartMode: state.financeChartMode,
        activeFinanceCashSession: _activeFinanceCashSession,
        clearActiveFinanceCashSession: _activeFinanceCashSession == null,
        financeCashSessions: _financeCashSessions,
      ),
    );
  }

  void _emitFinanceState({
    FinancePeriod? period,
    FinanceEntryFilter? filter,
    String? searchQuery,
    FinanceChartMode? chartMode,
  }) {
    final nextPeriod = period ?? state.financePeriod;
    final nextFilter = filter ?? state.financeFilter;
    final nextSearchQuery = searchQuery ?? state.financeSearchQuery;
    final nextChartMode = chartMode ?? state.financeChartMode;
    final financeState = _calculateFinanceState(
      entries: _financeEntries,
      period: nextPeriod,
      filter: nextFilter,
      searchQuery: nextSearchQuery,
      chartMode: nextChartMode,
    );
    emit(
      state.copyWith(
        financeEntries: _financeEntries,
        visibleFinanceEntries: financeState.visibleEntries,
        financePeriod: nextPeriod,
        financeFilter: nextFilter,
        financeSearchQuery: nextSearchQuery,
        financeSummary: financeState.summary,
        financeChartMode: nextChartMode,
        activeFinanceCashSession: _activeFinanceCashSession,
        clearActiveFinanceCashSession: _activeFinanceCashSession == null,
        financeCashSessions: _financeCashSessions,
      ),
    );
  }

  ({List<FinanceEntry> visibleEntries, FinanceSummary summary})
  _calculateFinanceState({
    required List<FinanceEntry> entries,
    required FinancePeriod period,
    required FinanceEntryFilter filter,
    required String searchQuery,
    required FinanceChartMode chartMode,
  }) {
    final periodEntries =
        entries
            .where((entry) => _matchesFinancePeriod(entry.createdAt, period))
            .toList()
          ..sort((a, b) {
            final comparison = b.createdAt.compareTo(a.createdAt);
            return comparison == 0 ? b.id.compareTo(a.id) : comparison;
          });
    final summary = _calculateFinanceSummary(
      entries: periodEntries,
      walletEntries: entries,
      period: period,
      chartMode: chartMode,
    );
    final normalizedQuery = searchQuery.trim().toLowerCase();
    final visibleEntries = periodEntries
        .where((entry) {
          final matchesFilter = switch (filter) {
            FinanceEntryFilter.all => true,
            FinanceEntryFilter.expenses => entry.isExpense,
            FinanceEntryFilter.income => entry.isIncome,
            FinanceEntryFilter.transfers => entry.isTransfer,
          };
          final matchesQuery =
              normalizedQuery.isEmpty ||
              entry.title.toLowerCase().contains(normalizedQuery) ||
              (entry.note?.toLowerCase().contains(normalizedQuery) ?? false) ||
              entry.category.label.toLowerCase().contains(normalizedQuery) ||
              entry.origin.label.toLowerCase().contains(normalizedQuery) ||
              entry.wallet.label.toLowerCase().contains(normalizedQuery) ||
              (entry.destinationWallet?.label.toLowerCase().contains(
                    normalizedQuery,
                  ) ??
                  false);
          return matchesFilter && matchesQuery;
        })
        .toList(growable: false);
    return (
      visibleEntries: List<FinanceEntry>.unmodifiable(visibleEntries),
      summary: summary,
    );
  }

  FinanceSummary _calculateFinanceSummary({
    required List<FinanceEntry> entries,
    required List<FinanceEntry> walletEntries,
    required FinancePeriod period,
    required FinanceChartMode chartMode,
  }) {
    var income = 0;
    var salesRevenue = 0;
    var otherIncome = 0;
    var cashflowOtherIncome = 0;
    var expenses = 0;
    var operatingExpenses = 0;
    var inventoryOutflow = 0;
    var ownerWithdrawal = 0;
    var loanRepayment = 0;
    var cashManagementOutflow = 0;
    final expenseTotals = <FinanceEntryCategory, int>{};
    var costOfGoods = 0;
    var cashBalance = 0;
    var bankBalance = 0;
    for (final entry in entries) {
      if (entry.isIncome) {
        income += entry.amountInRupiah;
        if (entry.category == FinanceEntryCategory.sales) {
          salesRevenue += entry.amountInRupiah;
          costOfGoods += entry.costOfGoodsInRupiah;
        } else {
          cashflowOtherIncome += entry.amountInRupiah;
          if (entry.category == FinanceEntryCategory.otherIncome) {
            otherIncome += entry.amountInRupiah;
          }
        }
      } else if (entry.isExpense) {
        expenses += entry.amountInRupiah;
        if (entry.category == FinanceEntryCategory.inventory) {
          inventoryOutflow += entry.amountInRupiah;
        } else if (entry.category == FinanceEntryCategory.ownerWithdrawal) {
          ownerWithdrawal += entry.amountInRupiah;
        } else if (entry.category == FinanceEntryCategory.loanRepayment) {
          loanRepayment += entry.amountInRupiah;
        } else if (entry.origin == FinanceEntryOrigin.cashManagement) {
          cashManagementOutflow += entry.amountInRupiah;
        } else {
          operatingExpenses += entry.amountInRupiah;
        }
        expenseTotals.update(
          entry.category,
          (value) => value + entry.amountInRupiah,
          ifAbsent: () => entry.amountInRupiah,
        );
      }
    }
    for (final entry in walletEntries) {
      final walletDelta = switch (entry.type) {
        FinanceEntryType.income => entry.amountInRupiah,
        FinanceEntryType.expense ||
        FinanceEntryType.transfer => -entry.amountInRupiah,
      };
      if (entry.wallet == FinanceWallet.cash) {
        cashBalance += walletDelta;
      } else {
        bankBalance += walletDelta;
      }
      if (entry.isTransfer) {
        final destination = entry.destinationWallet;
        if (destination == FinanceWallet.cash) {
          cashBalance += entry.amountInRupiah;
        }
        if (destination == FinanceWallet.bank) {
          bankBalance += entry.amountInRupiah;
        }
      }
    }
    final categoryTotals =
        expenseTotals.entries
            .map((entry) => (category: entry.key, amountInRupiah: entry.value))
            .toList()
          ..sort((a, b) => b.amountInRupiah.compareTo(a.amountInRupiah));
    return FinanceSummary(
      operatingExpenseInRupiah: operatingExpenses,
      inventoryOutflowInRupiah: inventoryOutflow,
      ownerWithdrawalInRupiah: ownerWithdrawal,
      loanRepaymentInRupiah: loanRepayment,
      cashManagementOutflowInRupiah: cashManagementOutflow,
      expenseCategories: categoryTotals,
      trend: _buildFinanceTrend(entries, period, chartMode),
      incomeInRupiah: income,
      salesRevenueInRupiah: salesRevenue,
      otherIncomeInRupiah: otherIncome,
      cashflowOtherIncomeInRupiah: cashflowOtherIncome,
      expenseInRupiah: expenses,
      costOfGoodsInRupiah: costOfGoods,
      walletCashInRupiah: cashBalance,
      walletBankInRupiah: bankBalance,
    );
  }

  List<FinanceTrendPoint> _buildFinanceTrend(
    List<FinanceEntry> entries,
    FinancePeriod period,
    FinanceChartMode chartMode,
  ) {
    final today = _dateOnly(DateTime.now());
    final start = switch (period) {
      FinancePeriod.today => today,
      FinancePeriod.lastSevenDays => today.subtract(const Duration(days: 6)),
      FinancePeriod.thisMonth => DateTime(today.year, today.month),
      FinancePeriod.lastMonth => DateTime(today.year, today.month - 1),
      FinancePeriod.all =>
        entries.isEmpty ? today : _dateOnly(entries.last.createdAt),
    };
    final end = period == FinancePeriod.lastMonth
        ? DateTime(today.year, today.month, 0)
        : today;
    // Long histories are grouped monthly to keep the chart readable and bounded.
    final monthly = end.difference(start).inDays > 62;
    DateTime bucket(DateTime date) =>
        monthly ? DateTime(date.year, date.month) : _dateOnly(date);
    final totals = <DateTime, FinanceTrendPoint>{};
    for (
      var date = bucket(start);
      !date.isAfter(end);
      date = monthly
          ? DateTime(date.year, date.month + 1)
          : DateTime(date.year, date.month, date.day + 1)
    ) {
      totals[date] = (
        date: date,
        incomeInRupiah: 0,
        expenseInRupiah: 0,
        incomeSourceLabel: '',
        expenseSourceLabel: '',
      );
    }
    for (final entry in entries) {
      if (!_includeInFinanceChart(entry, chartMode)) continue;
      final date = bucket(entry.createdAt);
      final previous =
          totals[date] ??
          (
            date: date,
            incomeInRupiah: 0,
            expenseInRupiah: 0,
            incomeSourceLabel: '',
            expenseSourceLabel: '',
          );
      final sourceLabel = entry.origin.label;
      final incomeSources = entry.isIncome
          ? _appendSourceLabel(previous.incomeSourceLabel, sourceLabel)
          : previous.incomeSourceLabel;
      final expenseSources = entry.isExpense
          ? _appendSourceLabel(previous.expenseSourceLabel, sourceLabel)
          : previous.expenseSourceLabel;
      totals[date] = (
        date: date,
        incomeInRupiah:
            previous.incomeInRupiah +
            (entry.isIncome ? entry.amountInRupiah : 0),
        expenseInRupiah:
            previous.expenseInRupiah +
            (entry.isExpense ? entry.amountInRupiah : 0),
        incomeSourceLabel: incomeSources,
        expenseSourceLabel: expenseSources,
      );
    }
    final sorted = totals.values.toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    return List.unmodifiable(sorted);
  }

  String _appendSourceLabel(String current, String source) {
    if (current.isEmpty) return source;
    final labels = current.split(' · ');
    return labels.contains(source) ? current : '$current · $source';
  }

  bool _includeInFinanceChart(FinanceEntry entry, FinanceChartMode chartMode) {
    if (entry.isTransfer) return false;
    return switch (chartMode) {
      FinanceChartMode.all => true,
      FinanceChartMode.operational =>
        entry.origin == FinanceEntryOrigin.sale ||
            entry.origin == FinanceEntryOrigin.inventory ||
            (entry.origin == FinanceEntryOrigin.manual &&
                entry.category != FinanceEntryCategory.ownerContribution &&
                entry.category != FinanceEntryCategory.loan &&
                entry.category != FinanceEntryCategory.ownerWithdrawal &&
                entry.category != FinanceEntryCategory.loanRepayment),
      FinanceChartMode.funding =>
        entry.category == FinanceEntryCategory.ownerContribution ||
            entry.category == FinanceEntryCategory.loan ||
            entry.category == FinanceEntryCategory.ownerWithdrawal ||
            entry.category == FinanceEntryCategory.loanRepayment,
    };
  }

  bool _matchesFinancePeriod(DateTime date, FinancePeriod period) {
    final today = _dateOnly(DateTime.now());
    final dateOnly = _dateOnly(date);
    if (dateOnly.isAfter(today)) return false;
    return switch (period) {
      FinancePeriod.today => dateOnly == today,
      FinancePeriod.lastSevenDays => !dateOnly.isBefore(
        today.subtract(const Duration(days: 6)),
      ),
      FinancePeriod.thisMonth =>
        dateOnly.year == today.year && dateOnly.month == today.month,
      FinancePeriod.lastMonth =>
        dateOnly.year == DateTime(today.year, today.month - 1).year &&
            dateOnly.month == DateTime(today.year, today.month - 1).month,
      FinancePeriod.all => true,
    };
  }

  ({DateTime start, DateTime end}) _salesDateRange({
    required SaleSalesPeriod period,
    required DateTime today,
    required DateTime customStartDate,
    required DateTime customEndDate,
  }) => switch (period) {
    SaleSalesPeriod.today => (start: today, end: today),
    SaleSalesPeriod.yesterday => (
      start: today.subtract(const Duration(days: 1)),
      end: today.subtract(const Duration(days: 1)),
    ),
    SaleSalesPeriod.lastSevenDays => (
      start: today.subtract(const Duration(days: 6)),
      end: today,
    ),
    SaleSalesPeriod.thisMonth => (
      start: DateTime(today.year, today.month),
      end: today,
    ),
    SaleSalesPeriod.lastMonth => (
      start: DateTime(today.year, today.month - 1),
      end: DateTime(today.year, today.month, 0),
    ),
    SaleSalesPeriod.custom => (start: customStartDate, end: customEndDate),
  };

  Map<String, SaleProductSalesSummaryViewData> _buildProductSalesSummaries({
    required List<SaleTransaction> transactions,
    required DateTime startDate,
    required DateTime endDate,
  }) {
    final totalsByProduct = <String, _MutableProductSalesTotals>{};
    for (final transaction in transactions) {
      final transactionDate = _dateOnly(transaction.completedAt);
      if (transactionDate.isBefore(startDate) ||
          transactionDate.isAfter(endDate)) {
        continue;
      }

      for (final item in transaction.items) {
        final totals = totalsByProduct.putIfAbsent(
          item.productId,
          _MutableProductSalesTotals.new,
        );
        totals.add(transactionId: transaction.id, item: item);
      }
    }

    return Map<String, SaleProductSalesSummaryViewData>.unmodifiable({
      for (final entry in totalsByProduct.entries)
        entry.key: entry.value.toViewData(),
    });
  }

  Map<String, SaleProductSalesSummaryViewData>
  _appendTransactionToProductSalesSummaries(SaleTransaction transaction) {
    final totalsByProduct = <String, _MutableProductSalesTotals>{};
    for (final item in transaction.items) {
      final totals = totalsByProduct.putIfAbsent(
        item.productId,
        _MutableProductSalesTotals.new,
      );
      totals.add(transactionId: transaction.id, item: item);
    }

    final updatedSummaries = Map<String, SaleProductSalesSummaryViewData>.of(
      state.productSalesSummaries,
    );
    for (final entry in totalsByProduct.entries) {
      updatedSummaries[entry.key] = entry.value.toViewData(
        previous: updatedSummaries[entry.key],
      );
    }
    return Map<String, SaleProductSalesSummaryViewData>.unmodifiable(
      updatedSummaries,
    );
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  int _availableServingCountForProduct(
    SaleProduct product,
    Map<String, CatalogIngredient> ingredientsByName,
  ) {
    if (product.recipe.isEmpty) return 0;

    final quantitiesByName = <String, double>{};
    for (final entry in product.recipe) {
      final name = entry.ingredientName.trim().toLowerCase();
      final ingredient = ingredientsByName[name];
      if (ingredient == null ||
          ingredient.unit.trim().toLowerCase() !=
              entry.unit.trim().toLowerCase()) {
        return 0;
      }
      quantitiesByName.update(
        name,
        (quantity) => quantity + entry.quantity,
        ifAbsent: () => entry.quantity,
      );
    }

    int? availableServingCount;
    for (final entry in quantitiesByName.entries) {
      final count = ingredientsByName[entry.key]!.availableServingCountFor(
        entry.value,
      );
      if (availableServingCount == null || count < availableServingCount) {
        availableServingCount = count;
      }
    }
    return availableServingCount ?? 0;
  }

  Map<String, CatalogIngredient> get _catalogIngredientsByName => {
    for (final ingredient in _allCatalogIngredients)
      ingredient.name.trim().toLowerCase(): ingredient,
  };

  SaleProductViewData _toProductViewData(
    SaleProduct product,
    Map<String, CatalogIngredient> ingredientsByName,
  ) {
    final categoryLabel = switch (product.category) {
      SaleProductCategory.coffee => 'Kopi',
      SaleProductCategory.nonCoffee => 'Non-kopi',
      SaleProductCategory.snack => 'Camilan',
    };
    return SaleProductViewData(
      id: product.id,
      name: product.name,
      category: product.category,
      categoryLabel: categoryLabel,
      priceInRupiah: product.priceInRupiah,
      priceLabel: formatRupiah(product.priceInRupiah),
      isPopular: product.isPopular,
      recipe: product.recipe,
      operationalCosts: product.operationalCosts,
      monthlyOperationalServingTarget: product.monthlyOperationalServingTarget,
      costOfGoodsInRupiah: product.costOfGoodsInRupiah,
      availableServingCount: _availableServingCountForProduct(
        product,
        ingredientsByName,
      ),
    );
  }
}

final class _MutableProductSalesTotals {
  final Set<int> _transactionIds = <int>{};
  var _itemCount = 0;
  var _grossRevenueInRupiah = 0;
  var _discountInRupiah = 0;
  var _netSalesInRupiah = 0;
  var _costOfGoodsInRupiah = 0;
  var _taxInRupiah = 0;

  void add({required int transactionId, required SaleTransactionLine item}) {
    _transactionIds.add(transactionId);
    _itemCount += item.quantity;
    _grossRevenueInRupiah += item.grossRevenueInRupiah;
    _discountInRupiah += item.discountInRupiah;
    _netSalesInRupiah += item.netSalesInRupiah;
    _costOfGoodsInRupiah += item.costOfGoodsInRupiah;
    _taxInRupiah += item.taxInRupiah;
  }

  SaleProductSalesSummaryViewData toViewData({
    SaleProductSalesSummaryViewData? previous,
  }) {
    return SaleProductSalesSummaryViewData(
      transactionCount:
          (previous?.transactionCount ?? 0) + _transactionIds.length,
      itemCount: (previous?.itemCount ?? 0) + _itemCount,
      grossRevenueInRupiah:
          (previous?.grossRevenueInRupiah ?? 0) + _grossRevenueInRupiah,
      discountInRupiah: (previous?.discountInRupiah ?? 0) + _discountInRupiah,
      netSalesInRupiah: (previous?.netSalesInRupiah ?? 0) + _netSalesInRupiah,
      costOfGoodsInRupiah:
          (previous?.costOfGoodsInRupiah ?? 0) + _costOfGoodsInRupiah,
      taxInRupiah: (previous?.taxInRupiah ?? 0) + _taxInRupiah,
    );
  }
}
