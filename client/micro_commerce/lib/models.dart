class Product {
  final int id;
  final String name;
  final String description;
  final int priceCents;
  final int inventory;
  final bool isActive;

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.priceCents,
    required this.inventory,
    required this.isActive,
  });

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id: j['id'],
        name: j['name'],
        description: j['description'] ?? '',
        priceCents: j['price_cents'],
        inventory: j['inventory'],
        isActive: j['is_active'],
      );
}

class CartItemModel {
  final int id;
  final Product product;
  final int quantity;

  CartItemModel({required this.id, required this.product, required this.quantity});

  factory CartItemModel.fromJson(Map<String, dynamic> j) => CartItemModel(
        id: j['id'],
        product: Product.fromJson(j['product_detail'] ?? j['product']),
        quantity: j['quantity'],
      );
}

class OrderItemModel {
  final int id;
  final Product product;
  final int unitPriceCents;
  final int quantity;

  OrderItemModel({required this.id, required this.product, required this.unitPriceCents, required this.quantity});

  factory OrderItemModel.fromJson(Map<String, dynamic> j) => OrderItemModel(
        id: j['id'],
        product: Product.fromJson(j['product_detail'] ?? j['product']),
        unitPriceCents: j['unit_price_cents'],
        quantity: j['quantity'],
      );
}

class OrderModel {
  final int id;
  final int totalCents;
  final String status;
  final String createdAt;
  final List<OrderItemModel> items;

  OrderModel({required this.id, required this.totalCents, required this.status, required this.createdAt, required this.items});

  factory OrderModel.fromJson(Map<String, dynamic> j) => OrderModel(
        id: j['id'],
        totalCents: j['total_cents'],
        status: j['status'],
        createdAt: j['created_at'],
        items: (j['items'] as List<dynamic>? ?? []).map((e) => OrderItemModel.fromJson(e)).toList(),
      );
}
