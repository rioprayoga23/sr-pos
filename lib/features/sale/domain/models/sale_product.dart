enum SaleProductCategory { coffee, nonCoffee, snack }

/// Allocates monthly operational overhead to one product serving.
///
/// Both inputs use the same monthly period: [monthlyCostInRupiah] is the
/// total operational cost for one month and [monthlyServingTarget] is the
/// expected number of cups sold in that month.
int calculateOperationalCostPerServing({
  required int monthlyCostInRupiah,
  required int monthlyServingTarget,
}) {
  if (monthlyCostInRupiah <= 0 || monthlyServingTarget <= 0) return 0;
  return (monthlyCostInRupiah / monthlyServingTarget).round();
}

final class SaleProduct {
  SaleProduct({
    required this.id,
    required this.name,
    required this.category,
    required this.priceInRupiah,
    this.isPopular = false,
    this.monthlyOperationalServingTarget = 0,
    List<SaleProductRecipeIngredient> recipe = const [],
    List<SaleProductOperationalCost> operationalCosts = const [],
  }) : recipe = List<SaleProductRecipeIngredient>.unmodifiable(recipe),
       operationalCosts = List<SaleProductOperationalCost>.unmodifiable(
         operationalCosts,
       ),
       assert(priceInRupiah >= 0),
       assert(monthlyOperationalServingTarget >= 0);

  final List<SaleProductRecipeIngredient> recipe;
  final List<SaleProductOperationalCost> operationalCosts;

  final String id;
  final String name;
  final SaleProductCategory category;
  final int priceInRupiah;
  final bool isPopular;

  /// Estimated monthly servings used to allocate monthly overhead per serving.
  final int monthlyOperationalServingTarget;

  int get monthlyOperationalCostInRupiah => operationalCosts.fold(
    0,
    (total, cost) => total + cost.monthlyCostInRupiah,
  );

  /// Monthly overhead allocated to one serving.
  int get operationalCostInRupiah => calculateOperationalCostPerServing(
    monthlyCostInRupiah: monthlyOperationalCostInRupiah,
    monthlyServingTarget: monthlyOperationalServingTarget,
  );

  int get costOfGoodsInRupiah => recipe.fold(
    operationalCostInRupiah,
    (total, ingredient) => total + ingredient.costInRupiah,
  );
}

final class SaleProductRecipeIngredient {
  const SaleProductRecipeIngredient({
    required this.ingredientName,
    required this.quantity,
    required this.unit,
    required this.packagePurchasePriceInRupiah,
    required this.packageSizeLabel,
    required this.costInRupiah,
  }) : assert(quantity > 0),
       assert(packagePurchasePriceInRupiah >= 0),
       assert(costInRupiah >= 0);

  final String ingredientName;
  final double quantity;
  final String unit;
  final int packagePurchasePriceInRupiah;
  final String packageSizeLabel;
  final int costInRupiah;
}

final class SaleProductOperationalCost {
  const SaleProductOperationalCost({
    required this.name,
    required this.monthlyCostInRupiah,
  }) : assert(monthlyCostInRupiah > 0);

  final String name;
  final int monthlyCostInRupiah;
}
