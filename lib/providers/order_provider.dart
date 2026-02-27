// lib/providers/order_provider.dart
import 'package:flutter/foundation.dart';
import '../services/order_service.dart';
import '../services/payment_service.dart';
import 'auth_provider.dart';

class OrderProvider extends ChangeNotifier {
  final OrderService _orderService;
  final PaymentService _paymentService;
  final String Function() _getToken;

  bool _isProcessing = false;
  String? _lastOrderId;
  String? _error;

  OrderProvider({
    required OrderService orderService,
    required PaymentService paymentService,
    required String Function() getToken,
  })  : _orderService = orderService,
        _paymentService = paymentService,
        _getToken = getToken;

  bool get isProcessing => _isProcessing;
  String? get lastOrderId => _lastOrderId;
  String? get error => _error;

  Future<bool> processOrder({
    required String clientSecret,
    required String deliveryAddress,
    required String deliveryDate,
    required String paymentMethod,
  }) async {
    try {
      _isProcessing = true;
      _error = null;
      notifyListeners();

      final token = _getToken();
      if (token.isEmpty) throw Exception('No auth token');

      // 🔥 Создаём заказ на бэкенде
      final orderResult = await _orderService.createOrder(
        token: token,
        deliveryAddress: deliveryAddress,
        deliveryDate: deliveryDate,
        paymentMethod: paymentMethod,
      );

      _lastOrderId = orderResult['id']?.toString();

      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  void reset() {
    _lastOrderId = null;
    _error = null;
    _isProcessing = false;
    notifyListeners();
  }
}