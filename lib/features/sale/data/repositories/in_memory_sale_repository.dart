import 'package:sr_pos/features/sale/domain/models/sale_product.dart';
import 'package:sr_pos/features/sale/domain/repositories/sale_repository.dart';

final class InMemorySaleRepository implements SaleRepository {
  const InMemorySaleRepository();

  static final _products = <SaleProduct>[
    SaleProduct(
      id: 'kopi-susu-gula-aren',
      name: 'Kopi Susu Gula Aren',
      category: SaleProductCategory.coffee,
      priceInRupiah: 18000,
      isPopular: true,
      recipe: [
        SaleProductRecipeIngredient(
          ingredientName: 'Expresso 70r:30a',
          quantity: 25,
          unit: 'ml',
          packagePurchasePriceInRupiah: 163000,
          packageSizeLabel: '3300',
          costInRupiah: 1235,
        ),
        SaleProductRecipeIngredient(
          ingredientName: 'Rich Creame 08',
          quantity: 20,
          unit: 'g',
          packagePurchasePriceInRupiah: 57000,
          packageSizeLabel: '1000 g',
          costInRupiah: 1140,
        ),
        SaleProductRecipeIngredient(
          ingredientName: 'Susu Grandairy',
          quantity: 60,
          unit: 'ml',
          packagePurchasePriceInRupiah: 19500,
          packageSizeLabel: '950 ml',
          costInRupiah: 1232,
        ),
        SaleProductRecipeIngredient(
          ingredientName: 'Gula cair',
          quantity: 10,
          unit: 'g',
          packagePurchasePriceInRupiah: 75000,
          packageSizeLabel: '3 kg',
          costInRupiah: 250,
        ),
        SaleProductRecipeIngredient(
          ingredientName: 'Es batu',
          quantity: 150,
          unit: 'g',
          packagePurchasePriceInRupiah: 10000,
          packageSizeLabel: '10 kg',
          costInRupiah: 150,
        ),
        SaleProductRecipeIngredient(
          ingredientName: 'Cup',
          quantity: 1,
          unit: 'pcs',
          packagePurchasePriceInRupiah: 1000,
          packageSizeLabel: '1 pcs',
          costInRupiah: 1000,
        ),
        SaleProductRecipeIngredient(
          ingredientName: 'Sirup Gula Aren',
          quantity: 20,
          unit: 'ml',
          packagePurchasePriceInRupiah: 111000,
          packageSizeLabel: '1 L',
          costInRupiah: 2220,
        ),
        SaleProductRecipeIngredient(
          ingredientName: 'santan',
          quantity: 2,
          unit: 'g',
          packagePurchasePriceInRupiah: 5000,
          packageSizeLabel: '65 g',
          costInRupiah: 154,
        ),
      ],
    ),
  ];

  @override
  Future<List<SaleProduct>> getProducts() {
    return Future<List<SaleProduct>>.value(
      List<SaleProduct>.unmodifiable(_products),
    );
  }
}
