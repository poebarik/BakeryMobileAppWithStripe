// lib/services/cart_service.dart
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/cart_item.dart';
import '../models/product.dart';

class CartService {
  static const String baseUrl = 'http://localhost:8090/api/cart';
  final String token;

  CartService({required this.token});

  Future<Map<String, String>> _getHeaders() async {
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };

    // 🔍 Debug: логирование заголовков (токен маскируется)
    if (kDebugMode) {
      final maskedToken = token.length > 10
          ? '${token.substring(0, 6)}...${token.substring(token.length - 4)}'
          : '***';
      print('[🌐 CartService] Headers: Authorization: Bearer $maskedToken');
    }

    return headers;
  }

  /// Получить все товары в корзине
  Future<List<CartItem>> getCart() async {
    try {
      final response = await http.get(
        Uri.parse(baseUrl),
        headers: await _getHeaders(),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => CartItem.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load cart: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  /// Добавить продукт в корзину
  Future<CartItem> addProductToCart(int productId, int quantity) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/products/$productId?quantity=$quantity'),
        headers: await _getHeaders(),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        return CartItem.fromJson(data);
      } else {
        throw Exception('Failed to add product to cart: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  /// Обновить количество товара
  Future<CartItem> updateCartItem(int itemId, int quantity) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/items/$itemId?quantity=$quantity'),
        headers: await _getHeaders(),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        return CartItem.fromJson(data);
      } else {
        throw Exception('Failed to update cart item: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  /// Удалить товар из корзины
  Future<void> removeFromCart(int itemId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/items/$itemId'),
        headers: await _getHeaders(),
      );

      if (response.statusCode != 204) {
        throw Exception('Failed to remove from cart: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  /// Очистить корзину
  Future<void> clearCart() async {
    try {
      final response = await http.delete(
        Uri.parse(baseUrl),
        headers: await _getHeaders(),
      );

      if (response.statusCode != 204) {
        throw Exception('Failed to clear cart: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  /// Получить общую сумму корзины
  Future<double> getCartTotal() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/total'),
        headers: await _getHeaders(),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        return (data['total'] as num).toDouble();
      } else {
        throw Exception('Failed to get cart total: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

}