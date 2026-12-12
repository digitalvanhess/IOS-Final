import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../providers/app_state.dart';
import '../services/product_api.dart';
import '../theme/stipa_theme.dart';
import '../utils/format.dart';
import '../widgets/cart_badge.dart';
import '../widgets/product_image.dart';
import '../widgets/ui.dart';
import 'store_cart.dart';

/// «Товар»: photo carousel, description and the «В корзину» button.
class ProductDetailScreen extends StatefulWidget {
  final Product product;
  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  /// The API gives one photo per product, so the carousel shows it in
  /// three frames: whole, closer, and closest.
  static const _zoomLevels = [1.0, 1.6, 2.4];

  final _pageController = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _showShareSheet() {
    final link = widget.product.deepLink;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.c.surface,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Sp.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Поделиться товаром',
                style: St.heading.copyWith(color: context.c.text),
              ),
              const SizedBox(height: Sp.s12),
              SelectableText(
                link,
                key: const Key('deep-link-text'),
                style: St.body.copyWith(color: context.c.accentText),
              ),
              const SizedBox(height: Sp.s16),
              SButton(
                'Копировать ссылку',
                icon: Icons.copy_rounded,
                onTap: () {
                  Clipboard.setData(ClipboardData(text: link));
                  Navigator.pop(sheetContext);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Ссылка скопирована')),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final product = widget.product;
    // watch: the button must change when the product goes into the cart.
    final inCart = context.watch<AppState>().isInStoreCart(product);

    return Scaffold(
      appBar: BackBar(
        'Товар',
        action: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleIconButton(
              Icons.share_outlined,
              key: const Key('share-button'),
              tooltip: 'Поделиться',
              onTap: _showShareSheet,
            ),
            const SizedBox(width: Sp.s8),
            const StoreCartButton(),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          _buildCarousel(),
          const SizedBox(height: Sp.s12),
          _buildDots(),
          const SizedBox(height: Sp.s16),
          Align(
            alignment: Alignment.centerLeft,
            child: SBadge(product.category, bg: c.surface2, fg: c.text2),
          ),
          const SizedBox(height: Sp.s8),
          Text(product.title, style: St.heading.copyWith(color: c.text)),
          const SizedBox(height: Sp.s8),
          Row(
            children: [
              Icon(Icons.star_rounded, size: 18, color: c.warning),
              const SizedBox(width: 4),
              Text(
                '${product.rating} · ${product.reviewCount} отзывов',
                style: St.caption.copyWith(color: c.text2),
              ),
            ],
          ),
          const SizedBox(height: Sp.s12),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: Sp.s8,
            children: [
              Text(
                money(product.priceKzt),
                style: St.title.copyWith(color: c.accentText),
              ),
              Text(
                '\$${product.price.toStringAsFixed(2)}',
                style: St.body.copyWith(color: c.text2),
              ),
            ],
          ),
          const SizedBox(height: Sp.s16),
          Text(product.description, style: St.body.copyWith(color: c.text2)),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: inCart
              ? SButton(
                  'В корзине · открыть',
                  key: const Key('open-cart'),
                  style: BtnStyle.secondary,
                  icon: Icons.check_rounded,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const StoreCartScreen()),
                  ),
                )
              : SButton(
                  'В корзину · ${money(product.priceKzt)}',
                  key: const Key('add-to-cart'),
                  icon: Icons.add_shopping_cart_rounded,
                  // read: we only call a method, we don't need rebuilds.
                  onTap: () => context.read<AppState>().addToStoreCart(product),
                ),
        ),
      ),
    );
  }

  /// PageView photo carousel with a «1 / 3» counter.
  Widget _buildCarousel() {
    final product = widget.product;
    return SizedBox(
      height: 280,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Rd.lg),
        child: Stack(
          children: [
            PageView.builder(
              key: const Key('carousel'),
              controller: _pageController,
              itemCount: _zoomLevels.length,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (_, i) {
                final photo = Transform.scale(
                  scale: _zoomLevels[i],
                  child: ProductImage(product.imageUrl),
                );
                // Only the first photo is the Hero, it matches the list.
                if (i == 0) {
                  return Hero(tag: 'product-image-${product.id}', child: photo);
                }
                return ClipRect(child: photo);
              },
            ),
            Positioned(
              right: 12,
              top: 12,
              child: SBadge(
                '${_page + 1} / ${_zoomLevels.length}',
                key: const Key('carousel-counter'),
                bg: Colors.black54,
                fg: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Dots under the carousel. The active one stretches into a lime pill.
  Widget _buildDots() {
    final c = context.c;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < _zoomLevels.length; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == _page ? 20 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == _page ? c.accent : c.surface2,
              borderRadius: BorderRadius.circular(Rd.full),
            ),
          ),
      ],
    );
  }
}

/// Opened by a deep link narxoz://store/product/{id}: we only know the id,
/// so we load the product first, then show the normal product screen.
class ProductLinkScreen extends StatefulWidget {
  final int productId;
  const ProductLinkScreen({super.key, required this.productId});

  @override
  State<ProductLinkScreen> createState() => _ProductLinkScreenState();
}

class _ProductLinkScreenState extends State<ProductLinkScreen> {
  late Future<Product> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<ProductApi>().fetchProduct(widget.productId);
  }

  void _retry() {
    setState(() {
      _future = context.read<ProductApi>().fetchProduct(widget.productId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return FutureBuilder<Product>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return ProductDetailScreen(product: snapshot.data!);
        }
        return Scaffold(
          appBar: const BackBar('Товар'),
          body: Center(
            child: snapshot.hasError
                ? Padding(
                    padding: const EdgeInsets.all(Sp.s24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${snapshot.error}',
                          textAlign: TextAlign.center,
                          style: St.body.copyWith(color: c.text2),
                        ),
                        const SizedBox(height: Sp.s16),
                        SButton('Повторить', onTap: _retry),
                      ],
                    ),
                  )
                : CircularProgressIndicator(color: c.accent),
          ),
        );
      },
    );
  }
}
