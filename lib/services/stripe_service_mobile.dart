// lib/services/stripe_service_mobile.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart' as stripe;
import 'package:http/http.dart' as http;
import 'stripe_service.dart';

class MobileStripeService implements StripeService {
  static const String baseUrl = 'http://192.168.100.10:8090/api/payments';

  Future<Map<String, String>> _getHeaders(String token) async => {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $token',
  };

  @override
  Future<Map<String, String>> createPaymentSession({
    required String token,
    required int amount,
    String currency = 'usd',
    required String userId,
    required String deliveryAddress,
    required String deliveryDate,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/create-intent'),
      headers: await _getHeaders(token),
      body: jsonEncode({
        'amount': amount,
        'currency': currency,
        'userId': userId,  // 🔥 Для консистентности
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return {'clientSecret': data['clientSecret'] as String};
    } else {
      throw Exception('Failed to create payment intent: ${response.body}');
    }
  }

  @override
  Future<bool> processPayment({
    required String sessionData,
    required String token,
  }) async {
    await stripe.Stripe.instance.initPaymentSheet(
      paymentSheetParameters: stripe.SetupPaymentSheetParameters(
        paymentIntentClientSecret: sessionData,
        merchantDisplayName: 'Crumbl App',
        style: ThemeMode.light,
      ),
    );
    await stripe.Stripe.instance.presentPaymentSheet();
    return true;
  }

  @override
  bool get isSupported => true;
}

StripeService getStripeService() => MobileStripeService();