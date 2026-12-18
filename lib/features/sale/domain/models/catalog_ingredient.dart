final class CatalogIngredient {
  CatalogIngredient({
    required this.name,
    required this.unit,
    required this.stockAlert,
    this.currentStock = 0,
    this.averageUnitCostInRupiah = 0,
    this.unitCostInRupiah,
    this.packagePurchasePriceInRupiah = 0,
    this.packageSizeLabel = '',
    int? inventoryValueInRupiah,
    this.usedQuantity = 0,
    List<int>? imageBytes,
    List<String> usedInMenuItems = const [],
    List<CatalogStockRefill> refillHistory = const [],
    List<CatalogStocktake> stocktakeHistory = const [],
    List<CatalogStockDiscard> discardHistory = const [],
  }) : imageBytes = imageBytes == null
           ? null
           : List<int>.unmodifiable(imageBytes),
       inventoryValueInRupiah =
           inventoryValueInRupiah ??
           (currentStock * averageUnitCostInRupiah).round(),
       usedInMenuItems = List<String>.unmodifiable(usedInMenuItems),
       refillHistory = List<CatalogStockRefill>.unmodifiable(refillHistory),
       stocktakeHistory = List<CatalogStocktake>.unmodifiable(stocktakeHistory),
       discardHistory = List<CatalogStockDiscard>.unmodifiable(discardHistory),
       assert(stockAlert >= 0),
       assert(currentStock >= 0),
       assert(averageUnitCostInRupiah >= 0),
       assert(usedQuantity >= 0);

  final String name;
  final String unit;
  final double stockAlert;
  final double currentStock;
  final int averageUnitCostInRupiah;
  final double? unitCostInRupiah;
  final int packagePurchasePriceInRupiah;
  final String packageSizeLabel;
  final int inventoryValueInRupiah;
  final double usedQuantity;
  final List<int>? imageBytes;
  final List<String> usedInMenuItems;
  final List<CatalogStockRefill> refillHistory;
  final List<CatalogStocktake> stocktakeHistory;
  final List<CatalogStockDiscard> discardHistory;

  /// Uses the same alert threshold configured in the ingredient form.
  bool get isStockLow => currentStock <= stockAlert;

  /// Whole servings this ingredient can supply at [quantityPerServing].
  int availableServingCountFor(double quantityPerServing) {
    if (!quantityPerServing.isFinite || quantityPerServing <= 0) return 0;
    if (!currentStock.isFinite || currentStock <= 0) return 0;
    return (currentStock / quantityPerServing).floor();
  }

  List<CatalogStockMovement> get stockHistory {
    final movements = <CatalogStockMovement>[
      for (final refill in refillHistory)
        CatalogStockMovement(
          source: CatalogStockMovementSource.refill,
          direction: CatalogStockMovementDirection.increase,
          quantity: refill.quantity,
          valueInRupiah: refill.totalCostInRupiah,
          createdAt: refill.createdAt,
          reason: refill.reason,
          recordAsExpense: refill.recordAsExpense,
          fundingSource: refill.fundingSource,
        ),
      for (final discard in discardHistory)
        CatalogStockMovement(
          source: CatalogStockMovementSource.discard,
          direction: CatalogStockMovementDirection.decrease,
          quantity: discard.quantity,
          valueInRupiah: discard.valueInRupiah,
          createdAt: discard.createdAt,
          reason: discard.reason,
        ),
      for (final stocktake in stocktakeHistory)
        CatalogStockMovement(
          source: CatalogStockMovementSource.stocktake,
          direction: switch (stocktake.actualStock.compareTo(
            stocktake.previousStock,
          )) {
            > 0 => CatalogStockMovementDirection.increase,
            < 0 => CatalogStockMovementDirection.decrease,
            _ => CatalogStockMovementDirection.unchanged,
          },
          quantity: (stocktake.actualStock - stocktake.previousStock).abs(),
          valueInRupiah: stocktake.valueChangeInRupiah.abs(),
          createdAt: stocktake.createdAt,
          reason: stocktake.reason,
          previousStock: stocktake.previousStock,
          actualStock: stocktake.actualStock,
        ),
    ]..sort((first, second) => second.createdAt.compareTo(first.createdAt));

    return List<CatalogStockMovement>.unmodifiable(movements);
  }

  CatalogIngredient copyWith({
    String? name,
    String? unit,
    double? stockAlert,
    double? currentStock,
    int? averageUnitCostInRupiah,
    double? unitCostInRupiah,
    int? packagePurchasePriceInRupiah,
    String? packageSizeLabel,
    int? inventoryValueInRupiah,
    double? usedQuantity,
    List<int>? imageBytes,
    List<String>? usedInMenuItems,
    List<CatalogStockRefill>? refillHistory,
    List<CatalogStocktake>? stocktakeHistory,
    List<CatalogStockDiscard>? discardHistory,
  }) {
    return CatalogIngredient(
      name: name ?? this.name,
      unit: unit ?? this.unit,
      stockAlert: stockAlert ?? this.stockAlert,
      currentStock: currentStock ?? this.currentStock,
      averageUnitCostInRupiah:
          averageUnitCostInRupiah ?? this.averageUnitCostInRupiah,
      unitCostInRupiah: unitCostInRupiah ?? this.unitCostInRupiah,
      packagePurchasePriceInRupiah:
          packagePurchasePriceInRupiah ?? this.packagePurchasePriceInRupiah,
      packageSizeLabel: packageSizeLabel ?? this.packageSizeLabel,
      inventoryValueInRupiah:
          inventoryValueInRupiah ?? this.inventoryValueInRupiah,
      usedQuantity: usedQuantity ?? this.usedQuantity,
      imageBytes: imageBytes ?? this.imageBytes,
      usedInMenuItems: usedInMenuItems ?? this.usedInMenuItems,
      refillHistory: refillHistory ?? this.refillHistory,
      stocktakeHistory: stocktakeHistory ?? this.stocktakeHistory,
      discardHistory: discardHistory ?? this.discardHistory,
    );
  }
}

final class CatalogStockDiscard {
  const CatalogStockDiscard({
    required this.quantity,
    required this.valueInRupiah,
    required this.reason,
    required this.createdAt,
  }) : assert(quantity > 0),
       assert(valueInRupiah >= 0),
       assert(reason != '');

  final double quantity;
  final int valueInRupiah;
  final String reason;
  final DateTime createdAt;
}

final class CatalogStocktake {
  const CatalogStocktake({
    required this.previousStock,
    required this.actualStock,
    required this.valueChangeInRupiah,
    required this.reason,
    required this.createdAt,
  }) : assert(previousStock >= 0),
       assert(actualStock >= 0),
       assert(reason != '');

  final double previousStock;
  final double actualStock;
  final int valueChangeInRupiah;
  final String reason;
  final DateTime createdAt;
}

final class CatalogStockRefill {
  const CatalogStockRefill({
    required this.quantity,
    required this.totalCostInRupiah,
    required this.createdAt,
    this.reason,
    this.recordAsExpense = false,
    this.fundingSource,
  }) : assert(quantity > 0),
       assert(totalCostInRupiah >= 0);

  final double quantity;
  final int totalCostInRupiah;
  final DateTime createdAt;
  final String? reason;
  final bool recordAsExpense;
  final CatalogStockFundingSource? fundingSource;
}

enum CatalogStockFundingSource { businessCash, businessBank }

enum CatalogStockMovementSource { refill, discard, stocktake }

enum CatalogStockMovementDirection { increase, decrease, unchanged }

final class CatalogStockMovement {
  const CatalogStockMovement({
    required this.source,
    required this.direction,
    required this.quantity,
    required this.valueInRupiah,
    required this.createdAt,
    this.reason,
    this.recordAsExpense = false,
    this.fundingSource,
    this.previousStock,
    this.actualStock,
  }) : assert(quantity >= 0),
       assert(valueInRupiah >= 0);

  final CatalogStockMovementSource source;
  final CatalogStockMovementDirection direction;
  final double quantity;
  final int valueInRupiah;
  final DateTime createdAt;
  final String? reason;
  final bool recordAsExpense;
  final CatalogStockFundingSource? fundingSource;
  final double? previousStock;
  final double? actualStock;
}
