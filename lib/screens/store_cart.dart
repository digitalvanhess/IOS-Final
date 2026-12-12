import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../providers/app_state.dart';
import '../theme/stipa_theme.dart';
import '../utils/format.dart';
import '../widgets/product_image.dart';
import '../widgets/ui.dart';

/// «Корзина» of the online store. The data lives in [AppState], so a
/// delete here updates the badge on every other screen at once.
class StoreCartScreen extends StatelessWidget {
  const StoreCartScreen({super.key});

  void _delete(BuildContext context, Product product) {
    final state = context.read<AppState>();
    final index = state.storeCart.indexWhere((p) => p.id == product.id);
    state.removeFromStoreCart(product);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Товар удалён'),
          action: SnackBarAction(
            label: 'Отменить',
            onPressed: () => state.restoreToStoreCart(product, index),
          ),
        ),
      );
  }

  void _checkout(BuildContext context) {
    final state = context.read<AppState>();
    final total = state.storeCartTotal;
    state.checkoutStoreCart();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Оплачено ${money(total)}. Записали в расходы')),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final state = context.watch<AppState>();
    final cart = state.storeCart;

    return Scaffold(
      appBar: BackBar(
        'Корзина',
        action: cart.isEmpty
            ? null
            : TextButton(
                key: const Key('clear-cart'),
                onPressed: () => context.read<AppState>().clearStoreCart(),
                child: Text(
                  'Очистить',
                  style: St.label.copyWith(color: c.error),
                ),
              ),
      ),
      body: cart.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.shopping_cart_outlined, size: 56, color: c.text2),
                  const SizedBox(height: Sp.s12),
                  Text(
                    'Корзина пуста',
                    style: St.heading.copyWith(color: c.text),
                  ),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              itemCount: cart.length,
              separatorBuilder: (_, _) => const SizedBox(height: Sp.s12),
              itemBuilder: (_, i) {
                final product = cart[i];
                return SCard(
                  radius: Rd.md,
                  padding: const EdgeInsets.all(Sp.s12),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(Rd.xs),
                        child: ProductImage(product.imageUrl, size: 56),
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
                            Text(
                              money(product.priceKzt),
                              style: St.caption.copyWith(color: c.accentText),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        key: Key('delete-${product.id}'),
                        tooltip: 'Удалить',
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          color: c.error,
                        ),
                        onPressed: () => _delete(context, product),
                      ),
                    ],
                  ),
                );
              },
            ),
      bottomNavigationBar: cart.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Итого',
                            style: St.body.copyWith(color: c.text2),
                          ),
                        ),
                        Text(
                          money(state.storeCartTotal),
                          key: const Key('cart-total'),
                          style: St.heading.copyWith(color: c.text),
                        ),
                      ],
                    ),
                    const SizedBox(height: Sp.s12),
                    SButton(
                      'Оплатить из стипендии',
                      key: const Key('checkout'),
                      onTap: () => _checkout(context),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
