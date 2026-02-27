import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';
import '../models/cart_item.dart';
import '../models/product.dart';

class CartScreen extends StatelessWidget {  // 🔥 StatelessWidget, без миксинов!
  const CartScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<CartProvider>(
      builder: (context, cartProvider, child) {
        _debugLog('🔄 Consumer rebuild: ${cartProvider.items
            .length} items, total: ${cartProvider.total}');
        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            title: Image.asset(
              'assets/images/logo2.png',
              height: 80,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) =>
              const Text(
                'Cart',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
            ),
            centerTitle: true,
            backgroundColor: Colors.white,
            foregroundColor: Colors.black,
            elevation: 0,
            actions: [
              if (cartProvider.items.isNotEmpty)
                TextButton(
                  onPressed: () => cartProvider.clearCart(),
                  child: const Text(
                    'Delete',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 16,
                      color: Colors.red,
                    ),
                  ),
                ),
            ],
          ),
          body: cartProvider.isLoading
              ? const Center(child: CircularProgressIndicator())
              : cartProvider.items.isEmpty
              ? _buildEmptyCart()
              : RefreshIndicator(
            onRefresh: () => cartProvider.loadCart(),
            child: _buildCartList(
                context, cartProvider), // ← передаём cartProvider
          ),
        );
      },
    );
  }

  Widget _buildEmptyCart() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
              Icons.shopping_cart_outlined, size: 100, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text(
            'Ваша корзина пуста',
            style: TextStyle(
                fontFamily: 'Poppins', fontSize: 18, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildCartList(BuildContext context, CartProvider cartProvider) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 🔥 Debug-индикатор — добавляем ВНУТРЬ children
            if (kDebugMode)
              Container(
                color: Colors.green,
                padding: const EdgeInsets.all(4),
                child: Text(
                  '🔄 Rebuilt: ${DateTime.now().second}',
                  style: const TextStyle(color: Colors.white, fontSize: 10),
                ),
              ),

            // 🔥 Остальные виджеты
            const Text(
              'Cart',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 24),

            Expanded(
              child: ListView.builder(
                itemCount: cartProvider.items.length,
                itemBuilder: (context, index) {
                  final item = cartProvider.items[index];
                  final product = item.product;
                  return _buildCartItem(context, item, product, cartProvider);
                },
              ),
            ),

            const SizedBox(height: 24),
            _buildTotalRow(cartProvider.total),
            const SizedBox(height: 24),
            _buildConstructorButtons(context),
            const SizedBox(height: 16),
            _buildCheckoutButton(context, cartProvider.items.isNotEmpty),
          ],
        ),
      ),
    );
  }

  Widget _buildCartItem(BuildContext context,
      CartItem item,
      Product? product,
      CartProvider cartProvider,) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[300]!),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          _buildProductImage(product),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product?.name ?? 'Без названия',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${item.price.toStringAsFixed(0)} ₸',
                  style: TextStyle(fontFamily: 'Poppins',
                      fontSize: 14,
                      color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          _buildQuantityControls(context, item, cartProvider),
        ],
      ),
    );
  }

  Widget _buildProductImage(Product? product) {
    final imageUrl = product?.imageUrl ?? '';
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: imageUrl.startsWith('assets/')
          ? Image.asset(imageUrl, width: 60, height: 60, fit: BoxFit.cover)
          : Image.network(
        imageUrl.isNotEmpty ? imageUrl : 'https://via.placeholder.com/60',
        width: 60,
        height: 60,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) =>
            Container(
              width: 60,
              height: 60,
              color: Colors.grey[200],
              child: const Icon(Icons.cake, size: 30),
            ),
      ),
    );
  }

  Widget _buildQuantityControls(BuildContext context,
      CartItem item,
      CartProvider cartProvider,) {
    return Column(
      children: [
        Row(
          children: [
            _quantityButton(
              icon: item.quantity > 1 ? Icons.remove : Icons.delete,
              color: item.quantity > 1 ? Colors.black : Colors.red,
              onPressed: () =>
              item.quantity > 1
                  ? cartProvider.updateQuantity(item.id, item.quantity - 1)
                  : cartProvider.removeItem(item.id),
            ),
            const SizedBox(width: 8),
            Text(
              '${item.quantity}',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            const SizedBox(width: 8),
            _quantityButton(
              icon: Icons.add,
              color: Colors.black,
              onPressed: () =>
                  cartProvider.updateQuantity(item.id, item.quantity + 1),
            ),
          ],
        ),
      ],
    );
  }

  Widget _quantityButton({
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: Colors.pink[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: IconButton(
        padding: EdgeInsets.zero,
        onPressed: onPressed,
        icon: Icon(icon, size: 16, color: color),
      ),
    );
  }

  Widget _buildTotalRow(double total) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Total:',
          style: TextStyle(
              fontFamily: 'Poppins', fontSize: 16, color: Colors.black),
        ),
        Text(
          '${total.toStringAsFixed(0)} ₸',
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      ],
    );
  }

  Widget _buildConstructorButtons(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton(
            onPressed: () => Navigator.pushNamed(context, '/layer'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.pink,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text(
              'Конструктор торта',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: ElevatedButton(
            onPressed: () => Navigator.pushNamed(context, '/boxdesign'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.pink[300],
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text(
              'Конструктор коробки',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCheckoutButton(BuildContext context, bool enabled) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: enabled
            ? () {
          // 🔥 Навигация на CheckoutScreen
          Navigator.pushNamed(context, '/checkout');
        }
            : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.pink,
          disabledBackgroundColor: Colors.grey[300],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
        child: const Text(
          'Оформить заказ',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  void _debugLog(String msg) {
    if (kDebugMode) print('[🛒 CartScreen] $msg');
  }
}