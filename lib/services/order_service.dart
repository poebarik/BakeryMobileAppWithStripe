// lib/services/order_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;

class OrderService {
  static const String baseUrl = 'http://192.168.100.10:8090/api/orders';

  Future<Map<String, String>> _getHeaders(String token) async => {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $token',
  };

  Future<Map<String, dynamic>> createOrder({
    required String token,
    required String deliveryAddress,
    required String deliveryDate,
    required String paymentMethod,
    String? paymentIntentId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(baseUrl),
        headers: await _getHeaders(token),
        body: jsonEncode({
          'deliveryAddress': deliveryAddress,
          'deliveryDate': deliveryDate,
          'paymentMethod': paymentMethod,
          if (paymentIntentId != null) 'paymentIntentId': paymentIntentId,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to create order: ${response.body}');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }
}