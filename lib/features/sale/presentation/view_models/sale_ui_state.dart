import 'package:flutter/foundation.dart';
import 'package:sr_pos/features/sale/domain/models/catalog_ingredient.dart';
import 'package:sr_pos/features/sale/domain/models/finance_entry.dart';
import 'package:sr_pos/features/sale/domain/models/sale_product.dart';

enum SaleCategoryFilter { all, coffee, nonCoffee, snack }

enum SaleSalesPeriod {
  today,
  yesterday,
  lastSevenDays,
  thisMonth,
  lastMonth,
  custom,
}

extension SaleSalesPeriodLabel on SaleSalesPeriod {
  String get label => switch (this) {
    SaleSalesPeriod.today => 'Hari ini',
    SaleSalesPeriod.yesterday => 'Kemarin',
    SaleSalesPeriod.lastSevenDays => '7 hari',
    SaleSalesPeriod.thisMonth => 'Bulan ini',
    SaleSalesPeriod.lastMonth => 'Bulan lalu',
    SaleSalesPeriod.custom => 'Custom',
  };
}

enum SalePaymentMethod { cash, bankTransfer, qris }

extension SalePaymentMethodLabel on SalePaymentMethod {
  String get label => switch (this) {
    SalePaymentMethod.cash => 'Tunai',
    SalePaymentMethod.bankTransfer => 'Bank BCA',
    SalePaymentMethod.qris => 'QRIS',
  };
}

@immutable
final class SaleProductViewData {
  SaleProductViewData({
    required this.id,
    required this.name,
    required this.category,
    required this.categoryLabel,
    required this.priceInRupiah,
    required this.priceLabel,
    required this.isPopular,
    required List<SaleProductRecipeIngredient> recipe,
    required List<SaleProductOperationalCost> operationalCosts,
    required this.monthlyOperationalServingTarget,
    required this.costOfGoodsInRupiah,
    required this.availableServingCount,
  }) : recipe = List<SaleProductRecipeIngredient>.unmodifiable(recipe),
       operationalCosts = List<SaleProductOperationalCost>.unmodifiable(
         operationalCosts,
       );

  final String id;
  final String name;
  final SaleProductCategory category;
  final String categoryLabel;
  final int priceInRupiah;
  final String priceLabel;
  final bool isPopular;
  final List<SaleProductRecipeIngredient> recipe;
  final List<SaleProductOperationalCost> operationalCosts;
  final int monthlyOperationalServingTarget;
  final int costOfGoodsInRupiah;
  final int availableServingCount;
}

@immutable
final class SaleCartLineViewData {
  const SaleCartLineViewData({
    required this.productId,
    required this.name,
    required this.category,
    required this.quantity,
    required this.itemPriceInRupiah,
    required this.unitCostInRupiah,
    required this.itemPriceLabel,
    required this.itemNote,
    required this.totalInRupiah,
    required this.totalLabel,
    required this.availableServingCount,
  });

  final String productId;
  final String name;
  final SaleProductCategory category;
  final int quantity;
  final int itemPriceInRupiah;
  final int unitCostInRupiah;
  final String itemPriceLabel;
  final String itemNote;
  final int totalInRupiah;
  final String totalLabel;
  final int availableServingCount;
}

@immutable
final class SaleReceipt {
  SaleReceipt({
    required this.itemCount,
    required this.totalInRupiah,
    required this.totalLabel,
    required this.paymentMethodLabel,
    required this.customerName,
    required this.cashReceivedInRupiah,
    required this.changeInRupiah,
    required List<SaleCartLineViewData> items,
  }) : items = List<SaleCartLineViewData>.unmodifiable(items);

  final int itemCount;
  final int totalInRupiah;
  final String totalLabel;
  final String paymentMethodLabel;
  final String customerName;
  final int cashReceivedInRupiah;
  final int changeInRupiah;
  final List<SaleCartLineViewData> items;
}

@immutable
final class SaleProductSalesSummaryViewData {
  const SaleProductSalesSummaryViewData({
    required this.transactionCount,
    required this.itemCount,
    required this.grossRevenueInRupiah,
    required this.discountInRupiah,
    required this.netSalesInRupiah,
    required this.costOfGoodsInRupiah,
    required this.taxInRupiah,
  });

  final int transactionCount;
  final int itemCount;
  final int grossRevenueInRupiah;
  final int discountInRupiah;
  final int netSalesInRupiah;
  final int costOfGoodsInRupiah;
  final int taxInRupiah;

  int get grossProfitInRupiah => netSalesInRupiah - costOfGoodsInRupiah;

  int get grossMarginPercentage => netSalesInRupiah <= 0
      ? 0
      : (grossProfitInRupiah / netSalesInRupiah * 100).round();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SaleProductSalesSummaryViewData &&
          transactionCount == other.transactionCount &&
          itemCount == other.itemCount &&
          grossRevenueInRupiah == other.grossRevenueInRupiah &&
          discountInRupiah == other.discountInRupiah &&
          netSalesInRupiah == other.netSalesInRupiah &&
          costOfGoodsInRupiah == other.costOfGoodsInRupiah &&
          taxInRupiah == other.taxInRupiah;

  @override
  int get hashCode => Object.hash(
    transactionCount,
    itemCount,
    grossRevenueInRupiah,
    discountInRupiah,
    netSalesInRupiah,
    costOfGoodsInRupiah,
    taxInRupiah,
  );
}

@immutable
final class SaleUiState {
  SaleUiState({
    required this.isLoading,
    required this.query,
    required this.categoryFilter,
    required this.recommendedOnly,
    required Map<SaleCategoryFilter, int> categoryCounts,
    required List<SaleProductViewData> products,
    required this.catalogIngredientCount,
    required List<CatalogIngredient> catalogIngredients,
    required List<SaleCartLineViewData> cartItems,
    required this.selectedCustomer,
    required this.paymentMethod,
    required this.cashReceivedInput,
    required this.salesPeriod,
    required this.salesRangeStartDate,
    required this.salesRangeEndDate,
    required this.customSalesStartDate,
    required this.customSalesEndDate,
    required Map<String, SaleProductSalesSummaryViewData> productSalesSummaries,
    required List<FinanceEntry> financeEntries,
    required List<FinanceEntry> visibleFinanceEntries,
    required this.financePeriod,
    required this.financeFilter,
    required this.financeSearchQuery,
    required this.financeSummary,
    required this.financeChartMode,
    required List<FinanceCashSession> financeCashSessions,
    this.activeFinanceCashSession,
    this.errorMessage,
    this.receipt,
  }) : categoryCounts = Map<SaleCategoryFilter, int>.unmodifiable(
         categoryCounts,
       ),
       products = List<SaleProductViewData>.unmodifiable(products),
       catalogIngredients = List<CatalogIngredient>.unmodifiable(
         catalogIngredients,
       ),
       cartItems = List<SaleCartLineViewData>.unmodifiable(cartItems),
       productSalesSummaries =
           Map<String, SaleProductSalesSummaryViewData>.unmodifiable(
             productSalesSummaries,
           ),
       financeEntries = List<FinanceEntry>.unmodifiable(financeEntries),
       visibleFinanceEntries = List<FinanceEntry>.unmodifiable(
         visibleFinanceEntries,
       ),
       financeCashSessions = List<FinanceCashSession>.unmodifiable(
         financeCashSessions,
       );

  factory SaleUiState.initial() {
    final today = _dateOnly(DateTime.now());
    return SaleUiState(
      isLoading: true,
      query: '',
      categoryFilter: SaleCategoryFilter.all,
      recommendedOnly: false,
      categoryCounts: const {
        SaleCategoryFilter.all: 0,
        SaleCategoryFilter.coffee: 0,
        SaleCategoryFilter.nonCoffee: 0,
        SaleCategoryFilter.snack: 0,
      },
      products: const [],
      catalogIngredientCount: 0,
      catalogIngredients: const [],
      cartItems: const [],
      selectedCustomer: SaleUiState.customers.first,
      paymentMethod: SalePaymentMethod.cash,
      cashReceivedInput: '',
      salesPeriod: SaleSalesPeriod.thisMonth,
      salesRangeStartDate: DateTime(today.year, today.month),
      salesRangeEndDate: today,
      customSalesStartDate: today,
      customSalesEndDate: today,
      productSalesSummaries: const {},
      financeEntries: const [],
      visibleFinanceEntries: const [],
      financePeriod: FinancePeriod.thisMonth,
      financeFilter: FinanceEntryFilter.all,
      financeSearchQuery: '',
      financeSummary: FinanceSummary(
        incomeInRupiah: 0,
        salesRevenueInRupiah: 0,
        otherIncomeInRupiah: 0,
        expenseInRupiah: 0,
        costOfGoodsInRupiah: 0,
        walletCashInRupiah: 0,
        walletBankInRupiah: 0,
      ),
      financeChartMode: FinanceChartMode.all,
      financeCashSessions: const [],
    );
  }

  static const customers = <String>[
    'Pelanggan umum',
    'Dina Permata',
    'Raka Aditya',
  ];

  final bool isLoading;
  final String? errorMessage;
  final String query;
  final SaleCategoryFilter categoryFilter;
  final bool recommendedOnly;
  final Map<SaleCategoryFilter, int> categoryCounts;
  final List<SaleProductViewData> products;
  final int catalogIngredientCount;
  final List<CatalogIngredient> catalogIngredients;
  final List<SaleCartLineViewData> cartItems;
  final String selectedCustomer;
  final SalePaymentMethod paymentMethod;
  final String cashReceivedInput;
  final SaleReceipt? receipt;
  final SaleSalesPeriod salesPeriod;
  final DateTime salesRangeStartDate;
  final DateTime salesRangeEndDate;
  final DateTime customSalesStartDate;
  final DateTime customSalesEndDate;
  final Map<String, SaleProductSalesSummaryViewData> productSalesSummaries;
  final List<FinanceEntry> financeEntries;
  final List<FinanceEntry> visibleFinanceEntries;
  final FinancePeriod financePeriod;
  final FinanceEntryFilter financeFilter;
  final String financeSearchQuery;
  final FinanceSummary financeSummary;
  final FinanceChartMode financeChartMode;
  final FinanceCashSession? activeFinanceCashSession;
  final List<FinanceCashSession> financeCashSessions;

  int get itemCount =>
      cartItems.fold(0, (total, item) => total + item.quantity);

  int quantityOf(String productId) {
    for (final item in cartItems) {
      if (item.productId == productId) return item.quantity;
    }
    return 0;
  }

  int get totalInRupiah =>
      cartItems.fold(0, (total, item) => total + item.totalInRupiah);

  int get cashReceivedInRupiah =>
      int.tryParse(cashReceivedInput.replaceAll(RegExp('[^0-9]'), '')) ?? 0;

  int get changeInRupiah =>
      paymentMethod == SalePaymentMethod.cash &&
          cashReceivedInRupiah > totalInRupiah
      ? cashReceivedInRupiah - totalInRupiah
      : 0;

  bool get canCompleteSale =>
      !isLoading &&
      errorMessage == null &&
      receipt == null &&
      cartItems.isNotEmpty &&
      (paymentMethod != SalePaymentMethod.cash ||
          cashReceivedInRupiah >= totalInRupiah);

  SaleUiState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool clearErrorMessage = false,
    String? query,
    SaleCategoryFilter? categoryFilter,
    bool? recommendedOnly,
    Map<SaleCategoryFilter, int>? categoryCounts,
    List<SaleProductViewData>? products,
    int? catalogIngredientCount,
    List<CatalogIngredient>? catalogIngredients,
    List<SaleCartLineViewData>? cartItems,
    String? selectedCustomer,
    SalePaymentMethod? paymentMethod,
    String? cashReceivedInput,
    SaleReceipt? receipt,
    SaleSalesPeriod? salesPeriod,
    DateTime? salesRangeStartDate,
    DateTime? salesRangeEndDate,
    DateTime? customSalesStartDate,
    DateTime? customSalesEndDate,
    Map<String, SaleProductSalesSummaryViewData>? productSalesSummaries,
    List<FinanceEntry>? financeEntries,
    List<FinanceEntry>? visibleFinanceEntries,
    FinancePeriod? financePeriod,
    FinanceEntryFilter? financeFilter,
    String? financeSearchQuery,
    FinanceSummary? financeSummary,
    FinanceChartMode? financeChartMode,
    FinanceCashSession? activeFinanceCashSession,
    List<FinanceCashSession>? financeCashSessions,
    bool clearReceipt = false,
    bool clearActiveFinanceCashSession = false,
  }) {
    return SaleUiState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearErrorMessage
          ? null
          : errorMessage ?? this.errorMessage,
      query: query ?? this.query,
      categoryFilter: categoryFilter ?? this.categoryFilter,
      recommendedOnly: recommendedOnly ?? this.recommendedOnly,
      categoryCounts: categoryCounts ?? this.categoryCounts,
      products: products ?? this.products,
      catalogIngredientCount:
          catalogIngredientCount ?? this.catalogIngredientCount,
      catalogIngredients: catalogIngredients ?? this.catalogIngredients,
      cartItems: cartItems ?? this.cartItems,
      selectedCustomer: selectedCustomer ?? this.selectedCustomer,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      cashReceivedInput: cashReceivedInput ?? this.cashReceivedInput,
      receipt: clearReceipt ? null : receipt ?? this.receipt,
      salesPeriod: salesPeriod ?? this.salesPeriod,
      salesRangeStartDate: salesRangeStartDate ?? this.salesRangeStartDate,
      salesRangeEndDate: salesRangeEndDate ?? this.salesRangeEndDate,
      customSalesStartDate: customSalesStartDate ?? this.customSalesStartDate,
      customSalesEndDate: customSalesEndDate ?? this.customSalesEndDate,
      productSalesSummaries:
          productSalesSummaries ?? this.productSalesSummaries,
      financeEntries: financeEntries ?? this.financeEntries,
      visibleFinanceEntries:
          visibleFinanceEntries ?? this.visibleFinanceEntries,
      financePeriod: financePeriod ?? this.financePeriod,
      financeFilter: financeFilter ?? this.financeFilter,
      financeSearchQuery: financeSearchQuery ?? this.financeSearchQuery,
      financeSummary: financeSummary ?? this.financeSummary,
      financeChartMode: financeChartMode ?? this.financeChartMode,
      activeFinanceCashSession: clearActiveFinanceCashSession
          ? null
          : activeFinanceCashSession ?? this.activeFinanceCashSession,
      financeCashSessions: financeCashSessions ?? this.financeCashSessions,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SaleUiState &&
            isLoading == other.isLoading &&
            errorMessage == other.errorMessage &&
            query == other.query &&
            categoryFilter == other.categoryFilter &&
            recommendedOnly == other.recommendedOnly &&
            mapEquals(categoryCounts, other.categoryCounts) &&
            listEquals(products, other.products) &&
            catalogIngredientCount == other.catalogIngredientCount &&
            listEquals(catalogIngredients, other.catalogIngredients) &&
            listEquals(cartItems, other.cartItems) &&
            selectedCustomer == other.selectedCustomer &&
            paymentMethod == other.paymentMethod &&
            cashReceivedInput == other.cashReceivedInput &&
            receipt == other.receipt &&
            salesPeriod == other.salesPeriod &&
            salesRangeStartDate == other.salesRangeStartDate &&
            salesRangeEndDate == other.salesRangeEndDate &&
            customSalesStartDate == other.customSalesStartDate &&
            customSalesEndDate == other.customSalesEndDate &&
            mapEquals(productSalesSummaries, other.productSalesSummaries) &&
            listEquals(financeEntries, other.financeEntries) &&
            listEquals(visibleFinanceEntries, other.visibleFinanceEntries) &&
            financePeriod == other.financePeriod &&
            financeFilter == other.financeFilter &&
            financeSearchQuery == other.financeSearchQuery &&
            financeSummary == other.financeSummary &&
            financeChartMode == other.financeChartMode &&
            activeFinanceCashSession == other.activeFinanceCashSession &&
            listEquals(financeCashSessions, other.financeCashSessions);
  }

  @override
  int get hashCode => Object.hash(
    isLoading,
    errorMessage,
    query,
    categoryFilter,
    recommendedOnly,
    Object.hashAllUnordered(
      categoryCounts.entries.map(
        (entry) => Object.hash(entry.key, entry.value),
      ),
    ),
    Object.hashAll(products),
    catalogIngredientCount,
    Object.hashAll(catalogIngredients),
    Object.hashAll(cartItems),
    selectedCustomer,
    paymentMethod,
    cashReceivedInput,
    Object.hashAll([
      receipt,
      salesPeriod,
      salesRangeStartDate,
      salesRangeEndDate,
      customSalesStartDate,
      customSalesEndDate,
      Object.hashAllUnordered(
        productSalesSummaries.entries.map(
          (entry) => Object.hash(entry.key, entry.value),
        ),
      ),
      Object.hashAll(financeEntries),
      Object.hashAll(visibleFinanceEntries),
      financePeriod,
      financeFilter,
      financeSearchQuery,
      financeSummary,
      financeChartMode,
      activeFinanceCashSession,
      Object.hashAll(financeCashSessions),
    ]),
  );
}

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);
