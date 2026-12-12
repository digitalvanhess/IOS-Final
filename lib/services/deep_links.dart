import 'package:app_links/app_links.dart';

/// Reads the product id from a link like `narxoz://store/product/5`.
/// Returns null for any other link.
int? productIdFromLink(Uri uri) {
  if (uri.scheme != 'narxoz' || uri.host != 'store') return null;
  final parts = uri.pathSegments; // ['product', '5']
  if (parts.length != 2 || parts[0] != 'product') return null;
  return int.tryParse(parts[1]);
}

/// Bonus: deep linking. Listens for links that open the app
/// (the very first one when the app was closed, and every next one).
class DeepLinks {
  static void listen(void Function(int productId) openProduct) {
    AppLinks().uriLinkStream.listen(
      (uri) {
        final id = productIdFromLink(uri);
        if (id != null) openProduct(id);
      },
      onError: (_) {}, // a broken link must never crash the app
    );
  }
}
