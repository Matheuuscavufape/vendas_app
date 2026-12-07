import 'package:flutter/material.dart';
import 'package:vendas_app/src/data/repositories/product/product_repository.dart';
import 'package:vendas_app/src/models/product_model.dart';

enum ProductSort { nameAscending, nameDescending, priceAscending, priceDescending }

class ProductViewModel extends ChangeNotifier {
  final ProductRepository _repository;

  List<ProductModel> _allProducts = [];
  List<ProductModel> _filteredProducts = [];

  bool _isLoading = false;
  String _currentCategory = 'Todos';
  ProductSort? _sortOrder;

  ProductViewModel(this._repository);

  List<ProductModel> get products => _filteredProducts;
  bool get isLoading => _isLoading;
  String get currentCategory => _currentCategory;
  ProductSort? get sortOrder => _sortOrder;

  List<String> get categories {
    final cats = _allProducts.map((p) => p.category).toSet().toList();
    cats.insert(0, 'Todos');
    cats.insert(1, 'Favoritos');
    return cats;
  }

  Future<void> loadProducts() async {
    _isLoading = true;
    notifyListeners();

    _allProducts = await _repository.getAll();
    _applyFilters();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> addProduct(ProductModel product) async {
    await _repository.add(product);
    await loadProducts();
  }

  Future<void> updateProduct(ProductModel product) async {
    await _repository.update(product);
    await loadProducts();
  }

  Future<void> deleteProduct(String productId) async {
    await _repository.delete(productId);
    await loadProducts();
  }

  Future<void> toggleFavorite(String productId) async {
    final index = _allProducts.indexWhere((p) => p.id == productId);
    if (index != -1) {
      final product = _allProducts[index];
      final updatedProduct = product.copyWith(isFavorite: !product.isFavorite);
      await _repository.update(updatedProduct);
      await loadProducts();
    }
  }

  void filterByCategory(String category) {
    _currentCategory = category;
    _applyFilters();
    notifyListeners();
  }

  void sortByName({bool ascending = true}) {
    sortProducts(ascending ? ProductSort.nameAscending : ProductSort.nameDescending);
  }

  void sortByPrice({bool ascending = true}) {
    sortProducts(ascending ? ProductSort.priceAscending : ProductSort.priceDescending);
  }

  void sortProducts(ProductSort order) {
    _sortOrder = order;
    _applyFilters();
    notifyListeners();
  }

  void _applyFilters() {
    if (_currentCategory == 'Todos') {
      _filteredProducts = List.from(_allProducts);
    } else if (_currentCategory == 'Favoritos') {
      _filteredProducts = _allProducts.where((p) => p.isFavorite).toList();
    } else {
      _filteredProducts = _allProducts.where((p) => p.category == _currentCategory).toList();
    }
    final order = _sortOrder;
    if (order == null) return;
    _filteredProducts.sort((a, b) {
      return switch (order) {
        ProductSort.nameAscending => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        ProductSort.nameDescending => b.name.toLowerCase().compareTo(a.name.toLowerCase()),
        ProductSort.priceAscending => a.price.compareTo(b.price),
        ProductSort.priceDescending => b.price.compareTo(a.price),
      };
    });
  }
}
