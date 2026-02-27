// lib/services/payment_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;

class PaymentService {
  static const String baseUrl = 'http://192.168.100.10:8090/api/payments';

  Future<Map<String, String>> _getHeaders(String token) async => {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $token',
  };

  Future<String?> createPaymentIntent({
    required String token,
    required int amount, // в центах
    String currency = 'usd',
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/create-intent'),
        headers: await _getHeaders(token),
        body: jsonEncode({'amount': amount, 'currency': currency}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['clientSecret'] as String?;
      } else {
        throw Exception('Failed to create payment intent: ${response.body}');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }
}