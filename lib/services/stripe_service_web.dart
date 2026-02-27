// lib/services/stripe_service_web.dart
import 'dart:convert';
import 'dart:html' as html; // Web-only import
import 'package:http/http.dart' as http;
import 'stripe_service.dart';

class WebStripeService implements StripeService {
  static const String baseUrl = 'http://192.168.100.10:8090/api/payments';
  static const String successUrl = 'http://localhost:51037/#/order-success';
  static const String cancelUrl = 'http://localhost:51037/#/checkout?canceled=true';

  Future<Map<String, String>> _getHeaders(String token) async => {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $token',
  };


  @override
  Future<Map<String, String>> createPaymentSession({
    required int amount,
    String currency = 'usd',
    required String token,
    String? userId,
    String? deliveryAddress,
    String? deliveryDate,
  }) async {
    final body = {
      'amount': amount,
      'currency': currency,
      'successUrl': successUrl,
      'cancelUrl': cancelUrl,
      'userId': userId,
      'deliveryAddress': deliveryAddress,
      'deliveryDate': deliveryDate,
      'totalAmount': amount.toString(),
      if (userId != null) 'userId': userId,
      if (deliveryAddress != null) 'deliveryAddress': deliveryAddress,
      if (deliveryDate != null) 'deliveryDate': deliveryDate,
    };

    print('🔍 [WebStripe] Sending metadata: $body');

    final response = await http.post(
      Uri.parse('$baseUrl/create-checkout-session'),
      headers: await _getHeaders(token),
      body: jsonEncode(body),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return {'checkoutUrl': data['url'] as String};
    } else {
      throw Exception('Failed to create checkout session: ${response.body}');
    }
  }

  @override
  Future<bool> processPayment({
    required String sessionData,
    required String token,
  }) async {
    // 🔥 Редирект на Stripe Checkout
    html.window.location.href = sessionData;
    // Код ниже выполнится только при отмене
    return false;
  }

  @override
  bool get isSupported => true;
}

/// 🔥 Фабричная функция для web
StripeService getStripeService() => WebStripeService();