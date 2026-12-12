import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_models.dart';
import '../utils/format.dart';
import '../providers/app_state.dart';
import '../theme/stipa_theme.dart';
import '../widgets/ui.dart';
import 'store.dart';
import 'store_cart.dart';

/// Tab "Магазин": cafeterias, university merch (Figma S7) and the online
/// store with products from the REST API.
class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = context.watch<AppState>();
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text('Магазин', style: St.title.copyWith(color: c.text)),
          const SizedBox(height: Sp.s12),
          SSegmented(
            labels: const ['Кафетерии', 'Мерч', 'Онлайн'],
            index: _tab,
            onChanged: (i) => setState(() => _tab = i),
          ),
          const SizedBox(height: Sp.s16),
          if (_tab == 0) ...[
            if (s.activeOrder != null) ...[
              ListRow(
                icon: Icons.receipt_long_outlined,
                iconColor: c.accentText,
                title: 'Заказ #${s.activeOrder!.number}',
                subtitle: s.activeOrder!.status.label,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => OrderStatusScreen(order: s.activeOrder!),
                  ),
                ),
              ),
              const SizedBox(height: Sp.s12),
            ],
            _PointCard(
              title: 'Кафетерий · 1 корпус',
              meta: 'Очередь ~10 мин · 8:00–18:00',
              busy: 0.7,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CafeteriaScreen()),
              ),
            ),
            const SizedBox(height: Sp.s12),
            _PointCard(
              title: 'Кофейня · 3 корпус',
              meta: 'Закрыто на обслуживание до завтра',
              busy: 0,
              closed: true,
              onTap: null,
            ),
          ] else if (_tab == 2) ...[
            ListRow(
              key: const Key('open-store'),
              icon: Icons.storefront_outlined,
              iconColor: c.accentText,
              title: 'Онлайн-магазин',
              subtitle: 'Товары из fakestoreapi.com · цены в ₸',
              onTap: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const StoreScreen())),
            ),
            const SizedBox(height: Sp.s12),
            ListRow(
              icon: Icons.shopping_cart_outlined,
              iconColor: c.catCafe,
              title: 'Корзина',
              subtitle: s.storeCartCount == 0
                  ? 'Пока пусто'
                  : '${s.storeCartCount} ${plural(s.storeCartCount, 'товар', 'товара', 'товаров')} · ${money(s.storeCartTotal)}',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const StoreCartScreen()),
              ),
            ),
          ] else ...[
            SCard(
              color: c.secondary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'У тебя ${s.bonusPoints} ${plural(s.bonusPoints, 'балл', 'балла', 'баллов')}',
                    style: St.heading.copyWith(color: Colors.white),
                  ),
                  Text(
                    'Баллы за спорт и ивенты = скидка до 30% на мерч',
                    style: St.caption.copyWith(color: Colors.white),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Sp.s16),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 0.72,
              children: [
                for (final m in AppState.merchCatalog)
                  _MerchCard(
                    item: m,
                    stock: s.merchStock[m.id] ?? 0,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => MerchProductScreen(item: m),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _PointCard extends StatelessWidget {
  final String title;
  final String meta;
  final double busy;
  final bool closed;
  final VoidCallback? onTap;
  const _PointCard({
    required this.title,
    required this.meta,
    required this.busy,
    this.closed = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Opacity(
      opacity: closed ? 0.5 : 1,
      child: SCard(
        onTap: onTap,
        child: Row(
          children: [
            IconBox(Icons.storefront_outlined, color: c.catCafe, size: 48),
            const SizedBox(width: Sp.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: St.bodyStrong.copyWith(color: c.text)),
                  Text(meta, style: St.caption.copyWith(color: c.text2)),
                  if (!closed) ...[
                    const SizedBox(height: 8),
                    Track(value: busy, color: c.catCafe, height: 4),
                  ],
                ],
              ),
            ),
            if (!closed) Icon(Icons.chevron_right_rounded, color: c.text2),
          ],
        ),
      ),
    );
  }
}

/// Figma P2 "Кафетерий · меню" with a cart bar (cartCount, cartTotal).
class CafeteriaScreen extends StatefulWidget {
  final bool guest;
  const CafeteriaScreen({super.key, this.guest = false});

  @override
  State<CafeteriaScreen> createState() => _CafeteriaScreenState();
}

class _CafeteriaScreenState extends State<CafeteriaScreen> {
  int _section = 0;
  static const _sections = ['Комбо', 'Горячее', 'Напитки'];

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = context.watch<AppState>();
    final items = AppState.menu
        .where((m) => m.section == _sections[_section])
        .toList();
    final pickup = s.suggestedPickup;
    return Scaffold(
      appBar: const BackBar('Кафетерий · 1 корпус'),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
            children: [
              Row(
                children: [
                  Icon(Icons.schedule_rounded, size: 16, color: c.text2),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Очередь ~10 мин · закажи сейчас — заберёшь в ${hm(pickup)}',
                      style: St.caption.copyWith(color: c.text2),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Sp.s12),
              SSegmented(
                labels: _sections,
                index: _section,
                onChanged: (i) => setState(() => _section = i),
              ),
              const SizedBox(height: Sp.s16),
              if (widget.guest)
                Padding(
                  padding: const EdgeInsets.only(bottom: Sp.s12),
                  child: SCard(
                    radius: Rd.md,
                    child: Row(
                      children: [
                        Icon(Icons.lock_outline_rounded, color: c.text2),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Гостевой режим: чтобы заказать, войди как студент',
                            style: St.caption.copyWith(color: c.text2),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 0.68,
                children: [
                  for (final m in items)
                    _MenuCard(
                      item: m,
                      qty: s.qty(m.id),
                      readOnly: widget.guest,
                      onAdd: () => s.addToCart(m),
                      onRemove: () => s.removeFromCart(m),
                    ),
                ],
              ),
            ],
          ),
          if (!widget.guest && s.cartCount > 0)
            Positioned(
              left: 16,
              right: 16,
              bottom: 24,
              child: SafeArea(
                top: false,
                child: Material(
                  color: c.accent,
                  borderRadius: BorderRadius.circular(Rd.md),
                  child: InkWell(
                    key: const Key('cart-bar'),
                    borderRadius: BorderRadius.circular(Rd.md),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const CheckoutScreen()),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.shopping_cart_outlined, color: c.onAccent),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Корзина · ${s.cartCount} шт',
                                  style: St.bodyStrong.copyWith(
                                    color: c.onAccent,
                                  ),
                                ),
                                Text(
                                  money(s.cartTotal),
                                  key: const Key('cart-total'),
                                  style: St.caption.copyWith(color: c.onAccent),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            'Оформить →',
                            style: St.bodyStrong.copyWith(color: c.onAccent),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Figma "ProductCard" + "QtyStepper".
class _MenuCard extends StatelessWidget {
  final MenuItem item;
  final int qty;
  final bool readOnly;
  final VoidCallback onAdd;
  final VoidCallback onRemove;
  const _MenuCard({
    required this.item,
    required this.qty,
    required this.readOnly,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Opacity(
      opacity: item.inStock ? 1 : 0.5,
      child: SCard(
        key: Key('menu-${item.id}'),
        padding: const EdgeInsets.all(8),
        onTap: readOnly || !item.inStock ? null : onAdd,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: c.surface2,
                  borderRadius: BorderRadius.circular(Rd.md),
                ),
                child: Icon(item.icon, size: 48, color: c.catFood),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: St.bodyStrong.copyWith(color: c.text),
                  ),
                  Text(
                    item.inStock ? item.meta : 'Нет в наличии',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: St.caption.copyWith(color: c.text2),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          money(item.price),
                          style: St.bodyStrong.copyWith(color: c.text),
                        ),
                      ),
                      if (!readOnly && item.inStock)
                        _Qty(qty: qty, onAdd: onAdd, onRemove: onRemove),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Qty extends StatelessWidget {
  final int qty;
  final VoidCallback onAdd;
  final VoidCallback onRemove;
  const _Qty({required this.qty, required this.onAdd, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget round(
      IconData i,
      Color bg,
      Color fg,
      VoidCallback onTap,
      String label,
    ) => Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
          child: Icon(i, size: 18, color: fg),
        ),
      ),
    );
    if (qty == 0) {
      return round(Icons.add_rounded, c.accent, c.onAccent, onAdd, 'Добавить');
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        round(Icons.remove_rounded, c.surface2, c.text, onRemove, 'Убрать'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text('$qty', style: St.bodyStrong.copyWith(color: c.text)),
        ),
        round(Icons.add_rounded, c.accent, c.onAccent, onAdd, 'Добавить'),
      ],
    );
  }
}

/// Figma P3 "Корзина и оплата" + O1 overlay "Превышение лимита".
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  bool _afterClass = true;

  Future<void> _pay() async {
    final s = context.read<AppState>();
    final total = s.cartTotal;
    if (s.exceedsToday(total)) {
      final ok = await showStipaModal(
        context,
        warning: true,
        title: 'Превышение лимита',
        body:
            'Заказ на ${money(total)} больше, чем можно потратить сегодня (${money(s.dailyLeft)}). '
            'Лимит на следующие дни снизится с ${money(s.upcomingLimit)} до ${money(s.upcomingLimitAfter(total))}.',
        confirm: 'Оплатить',
      );
      if (!ok || !mounted) return;
    }
    final order = s.placeOrder(afterClass: _afterClass);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => OrderStatusScreen(order: order)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = context.watch<AppState>();
    final lines = s.cart.entries
        .map((e) => (AppState.menu.firstWhere((m) => m.id == e.key), e.value))
        .toList();
    final cls = s.currentOrNextClass;
    return Scaffold(
      appBar: const BackBar('Оформление заказа'),
      body: lines.isEmpty
          ? _EmptyCart(onMenu: () => Navigator.pop(context))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                SCard(
                  child: Column(
                    children: [
                      for (final l in lines)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${l.$1.title} × ${l.$2}',
                                  style: St.body.copyWith(color: c.text),
                                ),
                              ),
                              Text(
                                money(l.$1.price * l.$2),
                                style: St.bodyStrong.copyWith(color: c.text),
                              ),
                            ],
                          ),
                        ),
                      Divider(color: c.line, height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Лимит на сегодня',
                              style: St.body.copyWith(color: c.text2),
                            ),
                          ),
                          Text(
                            money(s.dailyLeft),
                            style: St.bodyStrong.copyWith(color: c.text),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Итого',
                              style: St.bodyStrong.copyWith(color: c.text2),
                            ),
                          ),
                          Text(
                            money(s.cartTotal),
                            style: St.title.copyWith(
                              color: s.exceedsToday(s.cartTotal)
                                  ? c.warning
                                  : c.text,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SectionTitle('Получение'),
                const SizedBox(height: 4),
                _Radio(
                  selected: _afterClass,
                  label: cls != null
                      ? 'К ${hm(s.suggestedPickup)} — после пары «${cls.title}»'
                      : 'К ${hm(s.suggestedPickup)}',
                  onTap: () => setState(() => _afterClass = true),
                ),
                _Radio(
                  selected: !_afterClass,
                  label: 'Сейчас, в порядке очереди',
                  onTap: () => setState(() => _afterClass = false),
                ),
                const SectionTitle('Оплата'),
                const SizedBox(height: 8),
                ListRow(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'Способ оплаты',
                  subtitle: 'Карта ·· 4417 (демо, без списания)',
                ),
                const SizedBox(height: Sp.s12),
                Text(
                  'Покупка автоматически попадёт в трекер трат (категория «Кафе»), а дневной лимит пересчитается.',
                  style: St.caption.copyWith(color: c.text2),
                ),
                const SizedBox(height: Sp.s24),
                SButton(
                  'Оплатить ${money(s.cartTotal)}',
                  key: const Key('pay'),
                  onTap: _pay,
                ),
              ],
            ),
    );
  }
}

class _Radio extends StatelessWidget {
  final bool selected;
  final String label;
  final VoidCallback onTap;
  const _Radio({
    required this.selected,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: c.surface,
                border: Border.all(
                  color: selected ? c.accent : c.line,
                  width: selected ? 2 : 1.5,
                ),
              ),
              alignment: Alignment.center,
              child: selected
                  ? Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: c.accent,
                        shape: BoxShape.circle,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label, style: St.body.copyWith(color: c.text)),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyCart extends StatelessWidget {
  final VoidCallback onMenu;
  const _EmptyCart({required this.onMenu});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(color: c.surface, shape: BoxShape.circle),
            child: Icon(Icons.shopping_cart_outlined, size: 40, color: c.text2),
          ),
          const SizedBox(height: 16),
          Text('Корзина пуста', style: St.heading.copyWith(color: c.text)),
          const SizedBox(height: 8),
          Text(
            'Закажи обед к перемене — заберёшь без очереди',
            textAlign: TextAlign.center,
            style: St.body.copyWith(color: c.text2),
          ),
          const SizedBox(height: 24),
          SButton('Открыть меню', onTap: onMenu),
        ],
      ),
    );
  }
}

/// Figma P4 "Статус заказа".
class OrderStatusScreen extends StatelessWidget {
  final Order order;
  const OrderStatusScreen({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = context.watch<AppState>();
    final ready = order.status == OrderStatus.ready;
    return Scaffold(
      appBar: BackBar('Заказ #${order.number}'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          SCard(
            child: Column(
              children: [
                Text(
                  order.status.label,
                  key: const Key('order-status'),
                  textAlign: TextAlign.center,
                  style: St.heading.copyWith(
                    color: ready ? c.accentText : c.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Заберёшь в ${hm(order.pickupAt)} · касса №2, 1 корпус',
                  style: St.caption.copyWith(color: c.text2),
                ),
                const SizedBox(height: Sp.s16),
                OrderStepper(step: order.status.step),
                const SizedBox(height: Sp.s16),
                AnimatedOpacity(
                  opacity: ready ? 1 : 0.35,
                  duration: const Duration(milliseconds: 300),
                  child: FakeQr(seed: order.number),
                ),
                const SizedBox(height: 8),
                Text(
                  ready
                      ? 'Покажи QR на кассе'
                      : 'QR станет активным, когда заказ будет готов',
                  style: St.caption.copyWith(color: c.text2),
                ),
              ],
            ),
          ),
          const SizedBox(height: Sp.s12),
          SCard(
            color: c.surface2,
            radius: Rd.md,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.summary,
                  style: St.bodyStrong.copyWith(color: c.text),
                ),
                const SizedBox(height: 4),
                Text(
                  'Добавлено в траты · Кафе · −${money(order.total)}',
                  style: St.caption.copyWith(color: c.text2),
                ),
                Text(
                  'Осталось на сегодня: ${money(s.dailyLeft)}',
                  style: St.caption.copyWith(
                    color: s.dailyLeft < 0 ? c.warning : c.accentText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Sp.s24),
          if (ready)
            SButton(
              'Я забрал заказ',
              style: BtnStyle.secondary,
              onTap: () {
                s.setOrderStatus(order, OrderStatus.issued);
                Navigator.of(context).popUntil((r) => r.isFirst);
              },
            )
          else
            Text(
              'Статус обновится сам: сотрудник отметит заказ готовым',
              textAlign: TextAlign.center,
              style: St.caption.copyWith(color: c.text2),
            ),
          const SizedBox(height: Sp.s12),
          SButton(
            'На главную',
            onTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
          ),
        ],
      ),
    );
  }
}

class _MerchCard extends StatelessWidget {
  final MerchItem item;
  final int stock;
  final VoidCallback onTap;
  const _MerchCard({
    required this.item,
    required this.stock,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final out = stock <= 0;
    return Opacity(
      opacity: out ? 0.55 : 1,
      child: SCard(
        padding: const EdgeInsets.all(8),
        onTap: out ? null : onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: c.surface2,
                  borderRadius: BorderRadius.circular(Rd.md),
                ),
                child: Icon(item.icon, size: 52, color: c.secondary),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: St.bodyStrong.copyWith(color: c.text),
                  ),
                  Text(
                    out ? 'Нет в наличии' : item.meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: St.caption.copyWith(color: c.text2),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    money(item.price),
                    style: St.bodyStrong.copyWith(color: c.text),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Figma S8 "Мерч · Товар".
class MerchProductScreen extends StatefulWidget {
  final MerchItem item;
  const MerchProductScreen({super.key, required this.item});

  @override
  State<MerchProductScreen> createState() => _MerchProductScreenState();
}

class _MerchProductScreenState extends State<MerchProductScreen> {
  String? _size;
  bool _bonus = true;

  @override
  void initState() {
    super.initState();
    final sizes = widget.item.sizes;
    if (sizes.isNotEmpty) _size = sizes[sizes.length ~/ 2];
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = context.watch<AppState>();
    final m = widget.item;
    final discount = _bonus ? s.bonusDiscount(m.price) : 0;
    final pay = m.price - discount;
    final stock = s.merchStock[m.id] ?? 0;
    return Scaffold(
      appBar: BackBar(m.title),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Container(
            height: 260,
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(Rd.xl),
            ),
            child: Icon(m.icon, size: 120, color: c.secondary),
          ),
          const SizedBox(height: Sp.s16),
          Row(
            children: [
              Expanded(
                child: Text(m.title, style: St.heading.copyWith(color: c.text)),
              ),
              Text(
                money(m.price),
                style: St.heading.copyWith(color: c.accentText),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${m.meta} · в наличии $stock шт',
            style: St.body.copyWith(color: c.text2),
          ),
          if (m.sizes.isNotEmpty) ...[
            const SizedBox(height: Sp.s16),
            Text('Размер', style: St.label.copyWith(color: c.text2)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final z in m.sizes)
                  SChip(
                    z,
                    selected: _size == z,
                    onTap: () => setState(() => _size = z),
                  ),
              ],
            ),
          ],
          const SizedBox(height: Sp.s16),
          Text('Получение', style: St.label.copyWith(color: c.text2)),
          _Radio(
            selected: true,
            label: 'Самовывоз · 1 корпус, студ. офис',
            onTap: () {},
          ),
          InkWell(
            onTap: s.bonusPoints > 0
                ? () => setState(() => _bonus = !_bonus)
                : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: _bonus ? c.accent : c.surface,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(
                        color: _bonus ? c.accent : c.line,
                        width: 1.5,
                      ),
                    ),
                    child: _bonus
                        ? Icon(Icons.check_rounded, size: 16, color: c.onAccent)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      s.bonusPoints > 0
                          ? 'Списать баллы (−${money(s.bonusDiscount(m.price))})'
                          : 'Баллов пока нет',
                      style: St.body.copyWith(color: c.text),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Sp.s24),
          SButton(
            'Купить · ${money(pay)}',
            onTap: stock <= 0
                ? null
                : () async {
                    final ok = await showStipaModal(
                      context,
                      title: 'Оформить заказ?',
                      body:
                          '${m.title}${_size != null ? ', размер $_size' : ''}. '
                          'К оплате ${money(pay)}. Покупка попадёт в трекер трат.',
                      confirm: 'Оформить',
                    );
                    if (!ok || !context.mounted) return;
                    s.buyMerch(m, _size, useBonus: _bonus && s.bonusPoints > 0);
                    Navigator.pop(context);
                    showToast(
                      context,
                      'Заказ оформлен',
                      subtitle: 'Заберёшь в студ. офисе, 1 корпус',
                    );
                  },
          ),
        ],
      ),
    );
  }
}
