// lib/services/stripe_service.dart
import 'package:flutter/foundation.dart';
import 'stripe_service_mobile.dart'
if (dart.library.html) 'stripe_service_web.dart' as stripe_impl;

abstract class StripeService {
  Future<Map<String, String>> createPaymentSession({
    required String token,
    required int amount,
    String currency = 'usd',
    required String userId,              // 🔥 Добавили в интерфейс
    required String deliveryAddress,     // 🔥
    required String deliveryDate,        // 🔥
  });

  Future<bool> processPayment({
    required String sessionData,
    required String token,
  });

  bool get isSupported;
}

StripeService getStripeService() => stripe_impl.getStripeService();