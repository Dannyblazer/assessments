import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';
import 'models.dart';

class ApiService {
  final http.Client _client;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(kAuthTokenKey);
  }

  Future<Map<String, String>> _headers() async {
    final token = await _getToken();
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (token != null) headers['Authorization'] = 'Bearer $token';
    return headers;
  }

  Future<void> setToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kAuthTokenKey, token);
  }

  Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(kAuthTokenKey);
  }

  // Auth
  Future<void> register(String username, String email, String password) async {
    final res = await _client.post(Uri.parse('$kBaseApiUrl/auth/register/'),
        headers: await _headers(), body: jsonEncode({'username': username, 'email': email, 'password': password}));
    if (res.statusCode != 201) {
      throw Exception('Register failed: ${res.body}');
    }
  }

  Future<void> login(String username, String password) async {
    final res = await _client.post(Uri.parse('$kBaseApiUrl/auth/token/'),
        headers: await _headers(), body: jsonEncode({'username': username, 'password': password}));
    if (res.statusCode != 200) {
      throw Exception('Login failed: ${res.body}');
    }
    final data = jsonDecode(res.body);
    await setToken(data['access']);
  }

  // Products
  Future<List<Product>> listProducts({String? q, int page = 1}) async {
    final uri = Uri.parse('$kBaseApiUrl/products/').replace(queryParameters: {
      if (q != null && q.isNotEmpty) 'q': q,
      'page': '$page',
    });
    final res = await _client.get(uri, headers: await _headers());
    if (res.statusCode != 200) {
      throw Exception('Products failed: ${res.body}');
    }
    final data = jsonDecode(res.body);
    final results = (data['results'] as List<dynamic>).map((e) => Product.fromJson(e)).toList();
    return results;
  }

  Future<void> createProduct({
    required String name,
    String description = '',
    required int priceCents,
    required int inventory,
    bool isActive = true,
  }) async {
    final res = await _client.post(
      Uri.parse('$kBaseApiUrl/products/'),
      headers: await _headers(),
      body: jsonEncode({
        'name': name,
        'description': description,
        'price_cents': priceCents,
        'inventory': inventory,
        'is_active': isActive,
      }),
    );
    if (res.statusCode != 201) {
      throw Exception('Create product failed: ${res.body}');
    }
  }

  // Cart
  Future<List<CartItemModel>> listCart() async {
    final res = await _client.get(Uri.parse('$kBaseApiUrl/cart/'), headers: await _headers());
    if (res.statusCode != 200) {
      throw Exception('Cart failed: ${res.body}');
    }
    final decoded = jsonDecode(res.body);
    final list = decoded is List ? decoded : (decoded['results'] as List<dynamic>? ?? <dynamic>[]);
    return list.map((e) => CartItemModel.fromJson(e)).toList();
  }

  Future<void> addToCart(int productId, int quantity) async {
    final res = await _client.post(Uri.parse('$kBaseApiUrl/cart/'),
        headers: await _headers(), body: jsonEncode({'product': productId, 'quantity': quantity}));
    if (res.statusCode != 201) {
      throw Exception('Add to cart failed: ${res.body}');
    }
  }

  Future<void> updateCartItem(int cartItemId, int quantity) async {
    final res = await _client.patch(Uri.parse('$kBaseApiUrl/cart/$cartItemId/'),
        headers: await _headers(), body: jsonEncode({'quantity': quantity}));
    if (res.statusCode != 200) {
      throw Exception('Update cart failed: ${res.body}');
    }
  }

  Future<void> removeCartItem(int cartItemId) async {
    final res = await _client.delete(Uri.parse('$kBaseApiUrl/cart/$cartItemId/'), headers: await _headers());
    if (res.statusCode != 204) {
      throw Exception('Remove cart failed: ${res.body}');
    }
  }

  // Orders
  Future<OrderModel> checkout() async {
    final res = await _client.post(Uri.parse('$kBaseApiUrl/orders/checkout/'), headers: await _headers());
    if (res.statusCode != 201) {
      throw Exception('Checkout failed: ${res.body}');
    }
    final data = jsonDecode(res.body);
    return OrderModel.fromJson(data);
  }

  Future<List<OrderModel>> listOrders() async {
    final res = await _client.get(Uri.parse('$kBaseApiUrl/orders/'), headers: await _headers());
    if (res.statusCode != 200) {
      throw Exception('Orders failed: ${res.body}');
    }
    final decoded = jsonDecode(res.body);
    final list = decoded is List ? decoded : (decoded['results'] as List<dynamic>? ?? <dynamic>[]);
    return list.map((e) => OrderModel.fromJson(e)).toList();
  }
}
