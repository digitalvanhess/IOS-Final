import 'package:flutter/material.dart';

import '../theme/stipa_theme.dart';

/// Product photo from the internet with a spinner while it loads and an
/// icon if it fails (no internet, broken link).
class ProductImage extends StatelessWidget {
  final String url;
  final double? size;
  const ProductImage(this.url, {super.key, this.size});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      width: size,
      height: size,
      color: Colors.white, // the store photos have a white background
      padding: const EdgeInsets.all(8),
      child: Image.network(
        url,
        fit: BoxFit.contain,
        loadingBuilder: (context, child, progress) => progress == null
            ? child
            : Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: c.accent,
                  ),
                ),
              ),
        errorBuilder: (_, _, _) => const Center(
          child: Icon(Icons.image_not_supported_outlined, color: Colors.grey),
        ),
      ),
    );
  }
}
