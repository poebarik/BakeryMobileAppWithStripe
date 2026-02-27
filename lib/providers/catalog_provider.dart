import 'package:flutter/material.dart';
import '../models/product.dart';
import '../models/category.dart'; // Импортируем модель категории
import '../services/api_service.dart';

enum SortOption { defaultSort, priceAsc, priceDesc, rating, name }

class CatalogProvider extends ChangeNotifier {
  final ApiService _apiService;

  String _searchQuery = '';
  String _selectedCategoryId = 'all'; // Храним ID выбранной категории
  SortOption _sortOption = SortOption.defaultSort;
  double _maxPrice = 8.0;
  bool _showOutOfStock = true;

  // Данные с бэкенда
  List<Product> _allProducts = [];
  List<Category> _categories = []; // Список категорий с бэкенда
  bool _isLoading = false;
  String? _error;

  // Кэш для маппинга ID категорий в названия
  final Map<String, String> _categoryNames = {'all': 'All'};

  CatalogProvider({required ApiService apiService}) : _apiService = apiService {
    loadInitialData();
  }

  // Геттеры
  String get searchQuery => _searchQuery;
  String get selectedCategoryId => _selectedCategoryId;
  String get selectedCategoryName => _categoryNames[_selectedCategoryId] ?? 'All';
  SortOption get sortOption => _sortOption;
  double get maxPrice => _maxPrice;
  bool get showOutOfStock => _showOutOfStock;

  // Список названий категорий для UI
  List<String> get categoryNames {
    return ['All', ..._categories.map((c) => c.name).toList()];
  }

  // Список ID категорий (для внутреннего использования)
  List<String> get categoryIds {
    return ['all', ..._categories.map((c) => c.id.toString()).toList()];
  }

  bool get isLoading => _isLoading;
  String? get error => _error;

  int get activeFiltersCount {
    int count = 0;
    if (_sortOption != SortOption.defaultSort) count++;
    if (_maxPrice < 8.0) count++;
    if (!_showOutOfStock) count++;
    return count;
  }

  List<Product> get filteredProducts {
    if (_allProducts.isEmpty) return [];

    List<Product> result = List.from(_allProducts);

    // Поиск по названию (локально, если не используем поиск через API)
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      result = result
          .where((p) => p.name.toLowerCase().contains(q))
          .toList();
    }

    // Фильтр по категории (локально, так как мы уже загрузили все продукты)
    if (_selectedCategoryId != 'all') {
      final categoryId = int.tryParse(_selectedCategoryId);
      if (categoryId != null) {
        result = result.where((p) => p.categoryId == categoryId).toList();
      }
    }

    // Price filter
    result = result.where((p) => p.price <= _maxPrice).toList();

    // Stock filter
    if (!_showOutOfStock) {
      result = result.where((p) => p.inStock).toList();
    }

    // Sort
    switch (_sortOption) {
      case SortOption.priceAsc:
        result.sort((a, b) => a.price.compareTo(b.price));
        break;
      case SortOption.priceDesc:
        result.sort((a, b) => b.price.compareTo(a.price));
        break;
      case SortOption.rating:
        result.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      case SortOption.name:
        result.sort((a, b) => a.name.compareTo(b.name));
        break;
      default:
        break;
    }

    return result;
  }

  // Загрузка начальных данных
  Future<void> loadInitialData() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Загружаем категории
      try {
        _categories = await _apiService.getCategories();
        // Обновляем кэш названий категорий
        _categoryNames.clear();
        _categoryNames['all'] = 'All';
        for (var category in _categories) {
          _categoryNames[category.id.toString()] = category.name;
        }
      } catch (e) {
        debugPrint('Error loading categories: $e');
        // Если не удалось загрузить категории, оставляем пустой список
        _categories = [];
      }

      // Загружаем продукты
      await loadProducts();

    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Загрузка продуктов с текущими фильтрами
  Future<void> loadProducts() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Формируем фильтры для API
      final filters = <String, dynamic>{};

      if (_searchQuery.isNotEmpty) {
        // Если есть поисковый запрос, используем поисковый API
        _allProducts = await _apiService.searchProducts(_searchQuery);
      } else {
        // Иначе загружаем с фильтрами
        if (_selectedCategoryId != 'all') {
          filters['categoryId'] = int.parse(_selectedCategoryId);
        }

        filters['maxPrice'] = _maxPrice;

        if (!_showOutOfStock) {
          filters['inStock'] = true;
        }

        _allProducts = await _apiService.getFilteredProducts(filters);
      }

    } catch (e) {
      _error = e.toString();
      debugPrint('Error loading products: $e');
      _allProducts = []; // Очищаем список при ошибке
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Методы для обновления состояния
  void setSearch(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    loadProducts(); // Перезагружаем с новым поисковым запросом
  }

  void setCategory(String categoryName) {
    // Находим ID категории по названию
    String newCategoryId = 'all';

    if (categoryName != 'All') {
      final category = _categories.firstWhere(
            (c) => c.name == categoryName,
        orElse: () => Category(id: -1, name: '', description: ''),
      );
      if (category.id != -1) {
        newCategoryId = category.id.toString();
      }
    }

    if (_selectedCategoryId == newCategoryId) return;
    _selectedCategoryId = newCategoryId;
    loadProducts(); // Перезагружаем с новой категорией
  }

  void setSortOption(SortOption option) {
    if (_sortOption == option) return;
    _sortOption = option;
    notifyListeners(); // Сортировка применяется локально
  }

  void setMaxPrice(double price) {
    if (_maxPrice == price) return;
    _maxPrice = price;
    loadProducts(); // Перезагружаем с новым фильтром цены
  }

  void toggleShowOutOfStock() {
    _showOutOfStock = !_showOutOfStock;
    loadProducts(); // Перезагружаем с новым фильтром наличия
  }

  Future<void> resetFilters() async {
    _sortOption = SortOption.defaultSort;
    _maxPrice = 8.0;
    _showOutOfStock = true;
    _selectedCategoryId = 'all';
    _searchQuery = '';

    // Перезагружаем все продукты без фильтров
    await loadProducts();
  }

  // Метод для ручной перезагрузки
  Future<void> refresh() async {
    await loadInitialData();
  }

  // Получить название категории по ID продукта
  String getCategoryNameForProduct(Product product) {
    return _categoryNames[product.categoryId.toString()] ?? 'Unknown';
  }
}