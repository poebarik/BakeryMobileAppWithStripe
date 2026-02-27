import 'package:flutter/foundation.dart';
import '../services/cart_service.dart';
import '../models/cart_item.dart';

class CartProvider extends ChangeNotifier {
  final CartService Function(String token) _cartServiceFactory;
  final String Function() _getToken;

  List<CartItem> _items = [];
  double _total = 0.0;
  bool _isLoading = false;

  CartProvider({
    required CartService Function(String token) cartServiceFactory,
    required String Function() getToken,
  })  : _cartServiceFactory = cartServiceFactory,
        _getToken = getToken {
    _debugLog('✅ CartProvider initialized');
  }

  List<CartItem> get items => List.unmodifiable(_items);
  double get total => _total;
  bool get isLoading => _isLoading;
  int get itemCount => _items.fold(0, (sum, item) => sum + item.quantity);

  CartService _getCartService() {
    final token = _getToken();

    _debugLog('🔑 getToken() called → token: ${_maskToken(token)}');

    if (token.isEmpty) {
      _debugLog('❌ ERROR: Token is empty!');
      throw Exception('No auth token');
    }

    _debugLog('✅ Creating CartService with token');
    return _cartServiceFactory(token);
  }

  Future<void> loadCart() async {
    _debugLog('📦 loadCart() started');

    if (_isLoading) {
      _debugLog('⏳ loadCart() already in progress, skipping');
      return;
    }

    try {
      _isLoading = true;
      notifyListeners();

      final service = _getCartService();
      _debugLog('🌐 Fetching cart data from API...');

      final results = await Future.wait<dynamic>([
        service.getCart(),
        service.getCartTotal(),
      ]);

      _items = results[0] as List<CartItem>;
      _total = (results[1] as num).toDouble();

      _debugLog('✅ Cart loaded: ${_items.length} items, total: $_total');
    } catch (e) {
      _debugLog('❌ loadCart() error: $e');
      _items = [];
      _total = 0.0;
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
      _debugLog('🔄 notifyListeners() called');
    }
  }

  Future<void> addProduct(int productId, int quantity) async {
    _debugLog('🛒 addProduct($productId, qty: $quantity)');

    try {
      final service = _getCartService();
      final newItem = await service.addProductToCart(productId, quantity);

      final existingIndex = _items.indexWhere((item) => item.id == newItem.id);
      if (existingIndex >= 0) {
        _items[existingIndex] = newItem;
        _debugLog('📝 Updated existing item #${newItem.id}');
      } else {
        _items.add(newItem);
        _debugLog('➕ Added new item #${newItem.id}');
      }

      _total = await service.getCartTotal();
      _debugLog('💰 New total: $_total');

      notifyListeners();
      _debugLog('🔄 Cart updated, UI will rebuild');
    } catch (e) {
      _debugLog('❌ addProduct() error: $e');
      rethrow;
    }
  }

  Future<void> updateQuantity(int itemId, int quantity) async {
    _debugLog('✏️ updateQuantity(item: $itemId, qty: $quantity)');

    if (quantity < 1) {
      _debugLog('🗑️ Quantity < 1, removing item');
      await removeItem(itemId);
      return;
    }

    try {
      final service = _getCartService();
      final updated = await service.updateCartItem(itemId, quantity);

      final index = _items.indexWhere((item) => item.id == itemId);
      if (index >= 0) {
        _items[index] = updated;
        _total = await service.getCartTotal();
        notifyListeners();
        _debugLog('✅ Item updated, total: $_total');
      } else {
        _debugLog('⚠️ Item #$itemId not found in local list');
      }
    } catch (e) {
      _debugLog('❌ updateQuantity() error: $e');
      rethrow;
    }
  }

  Future<void> removeItem(int itemId) async {
    _debugLog('🗑️ removeItem($itemId)');

    try {
      final service = _getCartService();
      await service.removeFromCart(itemId);

      _items.removeWhere((item) => item.id == itemId);
      _total = await service.getCartTotal();
      notifyListeners();

      _debugLog('✅ Item removed, remaining: ${_items.length}, total: $_total');
    } catch (e) {
      _debugLog('❌ removeItem() error: $e');
      rethrow;
    }
  }

  Future<void> clearCart() async {
    _debugLog('🧹 clearCart()');

    try {
      final service = _getCartService();
      await service.clearCart();

      _items.clear();
      _total = 0.0;
      notifyListeners();

      _debugLog('✅ Cart cleared');
    } catch (e) {
      _debugLog('❌ clearCart() error: $e');
      rethrow;
    }
  }

  void reset() {
    _debugLog('🔄 CartProvider reset()');
    _items.clear();
    _total = 0.0;
    _isLoading = false;
    notifyListeners();
  }

  // 🔍 Утилиты для отладки
  String _maskToken(String token) {
    if (token.isEmpty) return '(empty)';
    if (token.length <= 10) return '***';
    return '${token.substring(0, 6)}...${token.substring(token.length - 4)}';
  }

  void _debugLog(String message) {
    if (kDebugMode) {
      final time = DateTime.now().toString().substring(11, 19);
      print('[🛒 CartProvider] [$time] $message');
    }
  }

  // 🧪 Публичный метод для ручной проверки токена (только для отладки!)
  @visibleForTesting
  String debugGetToken() {
    final token = _getToken();
    _debugLog('🔍 debugGetToken() → ${_maskToken(token)}');
    return token;
  }
}