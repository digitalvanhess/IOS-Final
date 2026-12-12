import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../screens/store_cart.dart';
import 'ui.dart';

/// Cart icon with a live counter. It sits in the top bar of the store, the
/// product screen and the cart, and always shows the same number.
///
/// `context.select` rebuilds this widget ONLY when the count changes, not
/// on every change in AppState.
class StoreCartButton extends StatelessWidget {
  const StoreCartButton({super.key});

  @override
  Widget build(BuildContext context) {
    final count = context.select<AppState, int>((s) => s.storeCartCount);
    return CircleIconButton(
      Icons.shopping_cart_outlined,
      key: const Key('store-cart-button'),
      tooltip: 'Корзина',
      badge: count,
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const StoreCartScreen())),
    );
  }
}
