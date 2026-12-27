import 'product_model.dart';

class CartModel {
  final String? id;
  final String? userId;
  final List<CartItemModel> items;
  final List<CartItemModel> savedItems;
  final int totalAmount; // paise
  final int totalItems;

  CartModel({
    this.id,
    this.userId,
    this.items = const [],
    this.savedItems = const [],
    this.totalAmount = 0,
    this.totalItems = 0,
  });

  double get totalInRupees => totalAmount / 100;

  factory CartModel.fromJson(Map<String, dynamic> json) {
    final items = (json['items'] as List?)?.map((e) => CartItemModel.fromJson(e)).toList() ?? [];
    final savedItems = (json['savedItems'] as List?)?.map((e) => CartItemModel.fromJson(e)).toList() ?? [];
    return CartModel(
      id: json['_id'] ?? json['id'],
      userId: json['user'] is String ? json['user'] : (json['user'] is Map ? json['user']['_id'] : null),
      items: items,
      savedItems: savedItems,
      totalAmount: json['totalAmount'] ?? json['totalPrice'] ?? items.fold(0, (sum, item) => sum + item.subtotal),
      totalItems: json['totalItems'] ?? items.fold(0, (sum, item) => sum + item.quantity),
    );
  }
}

class CartItemModel {
  final String? id;
  final ProductModel? product;
  final String? productId;
  final String? variantId;
  final Map<String, dynamic>? variant;
  final int quantity;
  final int price; // paise
  final int subtotal; // paise

  CartItemModel({
    this.id, this.product, this.productId, this.variantId,
    this.variant, this.quantity = 1, this.price = 0, this.subtotal = 0,
  });

  double get priceInRupees => price / 100;
  double get subtotalInRupees => subtotal / 100;

  factory CartItemModel.fromJson(Map<String, dynamic> json) {
    final price = json['price'] ?? 0;
    final qty = json['quantity'] ?? 1;
    return CartItemModel(
      id: json['_id'] ?? json['id'],
      product: json['product'] is Map ? ProductModel.fromJson(json['product']) : null,
      productId: json['product'] is String ? json['product'] : (json['product'] is Map ? json['product']['_id'] : null),
      variantId: json['variantId'],
      variant: json['variant'] is Map ? Map<String, dynamic>.from(json['variant']) : null,
      quantity: qty,
      price: price,
      subtotal: json['subtotal'] ?? (price * qty),
    );
  }
}
