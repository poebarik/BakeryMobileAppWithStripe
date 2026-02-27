// lib/screens/checkout_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import '/providers/auth_provider.dart';
import '/providers/cart_provider.dart';
import '/providers/order_provider.dart';
import '/services/stripe_service.dart';


class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _addressController = TextEditingController();
  final _dateController = TextEditingController();

  String _paymentMethod = 'stripe';
  bool _isProcessing = false;
  late final StripeService _stripeService;

  @override
  void initState() {
    super.initState();
    _dateController.text = DateTime.now().add(const Duration(days: 1)).toString().split(' ')[0];
    _stripeService = getStripeService();

    // Проверка возврата с отменой (для Web)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final uri = Uri.base;
      if (uri.queryParameters.containsKey('canceled')) {
        print('❌ [Checkout] Returned with canceled=true');
        _showError('Оплата отменена пользователем');
      }
    });
  }

  @override
  void dispose() {
    _addressController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  Future<void> _handlePayment() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isProcessing = true);

    try {
      final context = this.context;
      final auth = context.read<AuthProvider>();
      final cart = context.read<CartProvider>();
      final token = auth.token;

      // 🔥 Получаем userId из AuthProvider
      final userId = auth.userId ?? '4'; // 🔥 Фолбэк на хардкод для теста

      if (token.isEmpty) {
        _showError('Вы не авторизованы');
        return;
      }

      if (!_stripeService.isSupported) {
        _showError('Оплата недоступна на этой платформе');
        return;
      }

      // 🔥 Передаём metadata в createPaymentSession
      final session = await _stripeService.createPaymentSession(
        token: token,
        amount: (cart.total * 100).toInt(),
        userId: userId,  // 🔥 Передаём userId
        deliveryAddress: _addressController.text,  // 🔥 Адрес из формы
        deliveryDate: _dateController.text,  // 🔥 Дата из формы
      );

      if (kIsWeb) {
        // 🌐 WEB: Редирект на Stripe Checkout
        final paymentSuccess = await _stripeService.processPayment(
          sessionData: session['checkoutUrl']!,
          token: token,
        );

        if (!paymentSuccess) {
          _showError('Оплата отменена');
          return;
        }

        // Для Web: показываем сообщение и ждём редирект
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ Оплата успешна! Перенаправляем...'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 3),
            ),
          );
        }
        return; // 🔥 Не создаём заказ на клиенте — это сделает webhook

      } else {
        // 📱 MOBILE: Создаём заказ на клиенте после PaymentSheet
        final paymentSuccess = await _stripeService.processPayment(
          sessionData: session['clientSecret']!,
          token: token,
        );

        if (!paymentSuccess) {
          _showError('Оплата не пройдена');
          return;
        }

        final orderProvider = context.read<OrderProvider>();
        final success = await orderProvider.processOrder(
          clientSecret: session['clientSecret'] ?? '',
          deliveryAddress: _addressController.text,
          deliveryDate: _dateController.text,
          paymentMethod: 'stripe',
        );

        if (success && mounted) {
          await cart.clearCart();
          Navigator.pushReplacementNamed(context, '/order-success', arguments: {
            'orderId': orderProvider.lastOrderId,
            'total': cart.total,
          });
        } else if (mounted) {
          _showError(orderProvider.error ?? 'Не удалось создать заказ');
        }
      }

    } catch (e, stackTrace) {
      print('❌ [Checkout] Error: $e');
      print('📋 Stack: $stackTrace');
      _showError('Ошибка: $e');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Оформление заказа'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: Consumer<CartProvider>(
        builder: (context, cartProvider, _) {
          if (cartProvider.items.isEmpty) {
            return const Center(child: Text('Корзина пуста'));
          }

          return Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildOrderSummary(cartProvider),
                  const SizedBox(height: 24),
                  _buildDeliveryForm(),
                  const SizedBox(height: 24),
                  _buildPaymentMethod(),
                  const SizedBox(height: 32),
                  _buildPayButton(cartProvider.total),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildOrderSummary(CartProvider cartProvider) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Заказ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 12),
            ...cartProvider.items.map((item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${item.product?.name} x${item.quantity}'),
                  Text('${(item.price * item.quantity).toStringAsFixed(0)} ₸'),
                ],
              ),
            )),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Итого:', style: TextStyle(fontWeight: FontWeight.bold)),
                Text('${cartProvider.total.toStringAsFixed(0)} ₸',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.pink)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeliveryForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Адрес доставки', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        const SizedBox(height: 16),
        TextFormField(
          controller: _addressController,
          decoration: const InputDecoration(
            labelText: 'Адрес',
            border: OutlineInputBorder(),
            filled: true,
            fillColor: Color(0xFFF9F9F9),
          ),
          validator: (v) => v?.isEmpty ?? true ? 'Введите адрес' : null,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _dateController,
          decoration: const InputDecoration(
            labelText: 'Дата доставки',
            border: OutlineInputBorder(),
            filled: true,
            fillColor: Color(0xFFF9F9F9),
            suffixIcon: Icon(Icons.calendar_today),
          ),
          readOnly: true,
          onTap: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: DateTime.now().add(const Duration(days: 1)),
              firstDate: DateTime.now().add(const Duration(days: 1)),
              lastDate: DateTime.now().add(const Duration(days: 30)),
            );
            if (date != null) _dateController.text = date.toString().split(' ')[0];
          },
          validator: (v) => v?.isEmpty ?? true ? 'Выберите дату' : null,
        ),
      ],
    );
  }

  Widget _buildPaymentMethod() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Способ оплаты', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        const SizedBox(height: 12),
        RadioListTile<String>(
          title: Text(kIsWeb
              ? '💳 Карта (Stripe Checkout)'
              : '💳 Карта (Secure Payment)'),
          value: 'stripe',
          groupValue: _paymentMethod,
          onChanged: (v) => setState(() => _paymentMethod = v!),
          activeColor: Colors.pink,
        ),
        if (kIsWeb)
          Padding(
            padding: const EdgeInsets.only(left: 56),
            child: Text(
              '🔒 Вы будете перенаправлены на защищённую страницу Stripe',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ),
      ],
    );
  }

  Widget _buildPayButton(double total) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isProcessing ? null : _handlePayment,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.pink,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
        child: _isProcessing
            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : Text(
          'Оплатить ${total.toStringAsFixed(0)} ₸',
          style: const TextStyle(fontFamily: 'Poppins', fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
        ),
      ),
    );
  }
}