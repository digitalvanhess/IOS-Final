/// A product from the public REST API https://fakestoreapi.com/products.
///
/// Example of one item in the JSON answer:
/// ```json
/// {"id": 1, "title": "Backpack", "price": 109.95, "description": "...",
///  "category": "men's clothing", "image": "https://...jpg",
///  "rating": {"rate": 3.9, "count": 120}}
/// ```
class Product {
  /// API prices are in US dollars. Stipa counts money in tenge, so we
  /// convert with a fixed demo rate.
  static const int usdToKzt = 520;

  final int id;
  final String title;
  final double price; // in USD, as the API sends it
  final String description;
  final String category;
  final String imageUrl;
  final double rating;
  final int reviewCount;

  const Product({
    required this.id,
    required this.title,
    required this.price,
    required this.description,
    required this.category,
    required this.imageUrl,
    required this.rating,
    required this.reviewCount,
  });

  /// Price in tenge, rounded to a whole number.
  int get priceKzt => (price * usdToKzt).round();

  /// Link that opens this product in the app (bonus: deep linking).
  String get deepLink => 'narxoz://store/product/$id';

  /// JSON → Product. Every field has a fallback, so a missing or odd value
  /// never crashes the app.
  ///
  /// Numbers are read as `num` first: the API may send `"price": 22`
  /// (an int) or `"price": 22.5` (a double). `as double` would crash on
  /// the int, `(... as num).toDouble()` works for both.
  factory Product.fromJson(Map<String, dynamic> json) {
    final rating = json['rating'] is Map<String, dynamic>
        ? json['rating'] as Map<String, dynamic>
        : <String, dynamic>{};
    return Product(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title'] as String? ?? 'Без названия',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      description: json['description'] as String? ?? '',
      category: json['category'] as String? ?? 'другое',
      imageUrl: json['image'] as String? ?? '',
      rating: (rating['rate'] as num?)?.toDouble() ?? 0.0,
      reviewCount: (rating['count'] as num?)?.toInt() ?? 0,
    );
  }

  /// Product → JSON, the same shape as the API. Used to save the cart.
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'price': price,
    'description': description,
    'category': category,
    'image': imageUrl,
    'rating': {'rate': rating, 'count': reviewCount},
  };
}
