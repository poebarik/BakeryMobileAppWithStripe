// lib/models/cart_item.dart
import 'product.dart';

class CartItem {
  final int id;
  final Product? product;
  final int quantity;
  final double price;

  CartItem({
    required this.id,
    this.product,
    required this.quantity,
    required this.price,
  });

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      id: json['id'] ?? 0,
      product: json['product'] != null ? Product.fromJson(json['product']) : null,
      quantity: json['quantity'] ?? 1,
      price: (json['price'] is int ? (json['price'] as int).toDouble() : json['price']) ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'product': product?.toJson(),
      'quantity': quantity,
      'price': price,
    };
  }

  /// Получить общую цену для этого элемента (цена * количество)
  double get totalPrice => price * quantity;

  /// Увеличить количество
  CartItem copyWithIncrementedQuantity() {
    return CartItem(
      id: id,
      product: product,
      quantity: quantity + 1,
      price: price,
    );
  }

  /// Уменьшить количество
  CartItem copyWithDecrementedQuantity() {
    return CartItem(
      id: id,
      product: product,
      quantity: quantity > 1 ? quantity - 1 : 1,
      price: price,
    );
  }
}