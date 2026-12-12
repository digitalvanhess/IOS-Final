import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../services/product_api.dart';
import '../theme/stipa_theme.dart';
import '../utils/format.dart';
import '../widgets/cart_badge.dart';
import '../widgets/product_image.dart';
import '../widgets/ui.dart';
import 'product_detail.dart';

/// The three states of a screen that loads data from the internet.
enum LoadState { loading, success, error }

/// «Онлайн-магазин»: products from the real REST API
/// https://fakestoreapi.com/products.
///
/// Loading spinner → list of products → or an error with «Повторить».
/// Pull down to refresh, type in the search field to filter.
class StoreScreen extends StatefulWidget {
  const StoreScreen({super.key});

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  LoadState _state = LoadState.loading;
  List<Product> _products = [];
  String _error = '';

  /// Search text, applied 400 ms after the user stops typing (debounce).
  String _query = '';
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel(); // never leave a timer running after the screen
    super.dispose();
  }

  /// First load, and the «Повторить» button.
  Future<void> _load() async {
    setState(() => _state = LoadState.loading);
    try {
      final products = await context.read<ProductApi>().fetchProducts();
      if (!mounted) return; // the user may have left the screen already
      setState(() {
        _products = products;
        _state = LoadState.success;
      });
    } on ProductApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _state = LoadState.error;
      });
    }
  }

  /// Pull-to-refresh. If it fails, the old list stays on the screen.
  Future<void> _refresh() async {
    try {
      final products = await context.read<ProductApi>().fetchProducts();
      if (!mounted) return;
      setState(() => _products = products);
    } on ProductApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Не обновилось: ${e.message}')));
    }
  }

  /// Debounce: every new letter cancels the old timer, so the list is
  /// filtered only once, 400 ms after the last key press.
  void _onSearchChanged(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      setState(() => _query = text.trim().toLowerCase());
    });
  }

  List<Product> get _visibleProducts {
    if (_query.isEmpty) return _products;
    return _products
        .where(
          (p) =>
              p.title.toLowerCase().contains(_query) ||
              p.category.toLowerCase().contains(_query),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BackBar('Онлайн-магазин', action: StoreCartButton()),
      body: switch (_state) {
        LoadState.loading => _buildLoading(),
        LoadState.error => _buildError(),
        LoadState.success => _buildList(),
      },
    );
  }

  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: context.c.accent),
          const SizedBox(height: Sp.s16),
          Text(
            'Загружаем товары…',
            style: St.body.copyWith(color: context.c.text2),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    final c = context.c;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Sp.s24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded, size: 56, color: c.text2),
            const SizedBox(height: Sp.s16),
            Text(
              'Нет связи с магазином',
              textAlign: TextAlign.center,
              style: St.heading.copyWith(color: c.text),
            ),
            const SizedBox(height: Sp.s8),
            Text(
              _error,
              key: const Key('store-error'),
              textAlign: TextAlign.center,
              style: St.body.copyWith(color: c.text2),
            ),
            const SizedBox(height: Sp.s24),
            SButton(
              'Повторить',
              key: const Key('store-retry'),
              icon: Icons.refresh_rounded,
              onTap: _load,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList() {
    final c = context.c;
    final products = _visibleProducts;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: TextField(
            key: const Key('store-search'),
            onChanged: _onSearchChanged,
            style: St.body.copyWith(color: c.text),
            decoration: InputDecoration(
              hintText: 'Поиск товара',
              hintStyle: St.body.copyWith(color: c.text2),
              prefixIcon: Icon(Icons.search_rounded, color: c.text2),
              filled: true,
              fillColor: c.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Rd.sm),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: c.accent,
            onRefresh: _refresh,
            child: products.isEmpty
                // A ListView even when empty, so pull-to-refresh still works.
                ? ListView(
                    children: [
                      const SizedBox(height: Sp.s48),
                      Center(
                        child: Text(
                          'Ничего не найдено',
                          style: St.body.copyWith(color: c.text2),
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: products.length,
                    separatorBuilder: (_, _) => const SizedBox(height: Sp.s12),
                    itemBuilder: (_, i) => _ProductRow(product: products[i]),
                  ),
          ),
        ),
      ],
    );
  }
}

/// One product in the list: photo, title, rating, price.
class _ProductRow extends StatelessWidget {
  final Product product;
  const _ProductRow({required this.product});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SCard(
      key: Key('product-${product.id}'),
      radius: Rd.md,
      padding: const EdgeInsets.all(Sp.s12),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ProductDetailScreen(product: product),
        ),
      ),
      child: Row(
        children: [
          // Hero: the same tag on the detail screen, so the photo "flies"
          // from the list to the next screen.
          Hero(
            tag: 'product-image-${product.id}',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Rd.xs),
              child: ProductImage(product.imageUrl, size: 72),
            ),
          ),
          const SizedBox(width: Sp.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: St.bodyStrong.copyWith(color: c.text),
                ),
                const SizedBox(height: Sp.s4),
                Row(
                  children: [
                    Icon(Icons.star_rounded, size: 16, color: c.warning),
                    const SizedBox(width: 2),
                    Flexible(
                      child: Text(
                        '${product.rating} · ${product.reviewCount} отзывов',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: St.caption.copyWith(color: c.text2),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Sp.s4),
                Text(
                  money(product.priceKzt),
                  style: St.bodyStrong.copyWith(color: c.accentText),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
