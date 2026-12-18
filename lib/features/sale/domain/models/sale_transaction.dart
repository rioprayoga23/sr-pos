import 'package:sr_pos/features/sale/domain/models/sale_product.dart';

/// Immutable product details captured when a cashier transaction is completed.
final class SaleTransactionLine {
  const SaleTransactionLine({
    required this.productId,
    required this.name,
    required this.category,
    required this.quantity,
    required this.unitPriceInRupiah,
    required this.unitCostInRupiah,
    this.discountInRupiah = 0,
    this.taxInRupiah = 0,
  }) : assert(quantity > 0),
       assert(unitPriceInRupiah >= 0),
       assert(unitCostInRupiah >= 0),
       assert(discountInRupiah >= 0),
       assert(taxInRupiah >= 0);

  final String productId;
  final String name;
  final SaleProductCategory category;
  final int quantity;
  final int unitPriceInRupiah;
  final int unitCostInRupiah;
  final int discountInRupiah;
  final int taxInRupiah;

  int get grossRevenueInRupiah => unitPriceInRupiah * quantity;

  int get netSalesInRupiah => grossRevenueInRupiah - discountInRupiah;

  int get costOfGoodsInRupiah => unitCostInRupiah * quantity;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SaleTransactionLine &&
          productId == other.productId &&
          name == other.name &&
          category == other.category &&
          quantity == other.quantity &&
          unitPriceInRupiah == other.unitPriceInRupiah &&
          unitCostInRupiah == other.unitCostInRupiah &&
          discountInRupiah == other.discountInRupiah &&
          taxInRupiah == other.taxInRupiah;

  @override
  int get hashCode => Object.hash(
    productId,
    name,
    category,
    quantity,
    unitPriceInRupiah,
    unitCostInRupiah,
    discountInRupiah,
    taxInRupiah,
  );
}

/// A completed cashier sale kept in the current in-memory application session.
final class SaleTransaction {
  SaleTransaction({
    required this.id,
    required this.completedAt,
    required List<SaleTransactionLine> items,
  }) : items = List<SaleTransactionLine>.unmodifiable(items);

  final int id;
  final DateTime completedAt;
  final List<SaleTransactionLine> items;

  int get itemCount => items.fold(0, (total, item) => total + item.quantity);

  int get grossRevenueInRupiah =>
      items.fold(0, (total, item) => total + item.grossRevenueInRupiah);

  int get discountInRupiah =>
      items.fold(0, (total, item) => total + item.discountInRupiah);

  int get netSalesInRupiah =>
      items.fold(0, (total, item) => total + item.netSalesInRupiah);

  int get costOfGoodsInRupiah =>
      items.fold(0, (total, item) => total + item.costOfGoodsInRupiah);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! SaleTransaction ||
        id != other.id ||
        completedAt != other.completedAt ||
        items.length != other.items.length) {
      return false;
    }
    for (var index = 0; index < items.length; index++) {
      if (items[index] != other.items[index]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(id, completedAt, Object.hashAll(items));
}
