import 'package:flutter/foundation.dart';

import 'models.dart';
import 'services.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService api;
  bool _authenticated = false;
  bool get authenticated => _authenticated;
  String? error;

  AuthProvider(this.api);

  Future<void> login(String username, String password) async {
    error = null;
    try {
      await api.login(username, password);
      _authenticated = true;
      notifyListeners();
    } catch (e) {
      error = e.toString();
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await api.clearToken();
    _authenticated = false;
    notifyListeners();
  }
}

class ProductProvider extends ChangeNotifier {
  final ApiService api;
  List<Product> items = [];
  bool loading = false;
  String? error;

  ProductProvider(this.api);

  Future<void> fetch({String? q}) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      items = await api.listProducts(q: q);
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }
}

class CartProvider extends ChangeNotifier {
  final ApiService api;
  List<CartItemModel> items = [];
  bool loading = false;
  String? error;

  CartProvider(this.api);

  Future<void> refresh() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      items = await api.listCart();
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> add(int productId, int quantity) async {
    await api.addToCart(productId, quantity);
    await refresh();
  }

  Future<void> updateQty(int cartItemId, int quantity) async {
    await api.updateCartItem(cartItemId, quantity);
    await refresh();
  }

  Future<void> remove(int cartItemId) async {
    await api.removeCartItem(cartItemId);
    await refresh();
  }
}
