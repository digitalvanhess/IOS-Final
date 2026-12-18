import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/product.dart';

/// Error with a message we can show to the user as is.
class ProductApiException implements Exception {
  final String message;
  const ProductApiException(this.message);

  @override
  String toString() => message;
}

/// Talks to the real cloud REST API https://fakestoreapi.com.
class ProductApi {
  static const baseUrl = 'https://fakestoreapi.com';
  static const timeout = Duration(seconds: 10);

  /// Tests pass a fake client (MockClient), the app uses the real one.
  final http.Client client;
  ProductApi({http.Client? client}) : client = client ?? http.Client();

  /// GET /products → list of products.
  Future<List<Product>> fetchProducts() async {
    final data = await _get('/products');
    if (data is! List) {
      throw const ProductApiException('Сервер прислал не список');
    }
    return data
        .whereType<Map<String, dynamic>>()
        .map(Product.fromJson)
        .toList();
  }

  /// GET /products/{id} → one product (used by the deep link).
  Future<Product> fetchProduct(int id) async {
    final data = await _get('/products/$id');
    if (data is! Map<String, dynamic>) {
      throw const ProductApiException('Товар не найден');
    }
    return Product.fromJson(data);
  }

  /// Sends the request and turns every kind of failure into a
  /// [ProductApiException] with a Russian message.
  Future<Object?> _get(String path) async {
    final http.Response response;
    try {
      response = await client.get(Uri.parse('$baseUrl$path')).timeout(timeout);
    } on SocketException {
      // No internet: airplane mode, Wi-Fi off, DNS can't resolve the host.
      // (http 1.x throws an error that is both ClientException and
      // SocketException, so this branch catches it first.)
      throw const ProductApiException('Нет подключения к интернету');
    } on TimeoutException {
      throw const ProductApiException('Сервер не ответил за 10 секунд');
    } on http.ClientException {
      // Any other connection error (closed client, broken response...).
      throw const ProductApiException('Нет подключения к интернету');
    }

    if (response.statusCode == 404) {
      throw const ProductApiException('Не найдено (404)');
    }
    if (response.statusCode >= 500) {
      throw ProductApiException('Ошибка сервера (${response.statusCode})');
    }
    if (response.statusCode != 200) {
      throw ProductApiException('Ошибка запроса (${response.statusCode})');
    }
    // fakestoreapi answers 200 with an empty body for an unknown id.
    if (response.body.trim().isEmpty) {
      throw const ProductApiException('Не найдено');
    }
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const ProductApiException('Сервер прислал неверные данные');
    }
  }
}
