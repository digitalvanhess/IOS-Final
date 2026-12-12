import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_models.dart';
import '../utils/format.dart';
import '../providers/app_state.dart';
import '../theme/stipa_theme.dart';
import '../widgets/ui.dart';
import 'money.dart';
import 'profile.dart';
import 'shop.dart';
import 'store.dart';
import 'study.dart';

/// Bottom navigation from Figma "TabBar": Сегодня, Учёба, +, Магазин, Профиль.
class StudentShell extends StatefulWidget {
  const StudentShell({super.key});

  @override
  State<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends State<StudentShell> {
  int _tab = 0;

  void go(int i) => setState(() => _tab = i);

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          HomeScreen(onOpenTab: go),
          const StudyScreen(),
          const ShopScreen(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: c.bg,
          border: Border(top: BorderSide(color: c.line)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 68,
            child: Row(
              children: [
                _tabItem(0, Icons.home_outlined, Icons.home_rounded, 'Сегодня'),
                _tabItem(
                  1,
                  Icons.menu_book_outlined,
                  Icons.menu_book_rounded,
                  'Учёба',
                ),
                Expanded(
                  child: Center(
                    child: Semantics(
                      button: true,
                      label: 'Добавить расход',
                      child: GestureDetector(
                        key: const Key('fab-add'),
                        onTap: () => openAddExpense(context),
                        child: Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: c.accent,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: c.accent.withValues(alpha: 0.35),
                                blurRadius: 16,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.add_rounded,
                            color: c.onAccent,
                            size: 28,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                _tabItem(
                  2,
                  Icons.shopping_bag_outlined,
                  Icons.shopping_bag_rounded,
                  'Магазин',
                  badge: context.select<AppState, int>((s) => s.storeCartCount),
                ),
                _tabItem(
                  3,
                  Icons.person_outline_rounded,
                  Icons.person_rounded,
                  'Профиль',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// One bottom tab. [badge] > 0 shows a red counter on the icon
  /// (the online store cart, so it is visible from every tab).
  Widget _tabItem(
    int i,
    IconData icon,
    IconData active,
    String label, {
    int badge = 0,
  }) {
    final c = context.c;
    final on = _tab == i;
    return Expanded(
      child: InkResponse(
        onTap: () => go(i),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Badge(
              key: Key('tab-badge-$i'),
              isLabelVisible: badge > 0,
              label: Text('$badge'),
              backgroundColor: c.error,
              child: Icon(
                on ? active : icon,
                color: on ? c.text : c.text2,
                size: 24,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: St.caption.copyWith(
                color: on ? c.text : c.text2,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Figma P1 "Сегодня (хаб)".
class HomeScreen extends StatelessWidget {
  final ValueChanged<int> onOpenTab;
  const HomeScreen({super.key, required this.onOpenTab});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = context.watch<AppState>();
    final now = s.now;
    final cls = s.currentOrNextClass;
    final order = s.activeOrder;
    final sportSlot =
        s.nextBooked ??
        s.sport.firstWhere((x) => x.left > 0, orElse: () => s.sport.first);
    final recent = s.expenses.take(4).toList();
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          MainBar(
            onBell: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            ),
            onAvatar: () => onOpenTab(3),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${weekdaysLong[now.weekday - 1]}, ${now.day} ${monthsGen[now.month - 1]}',
                            style: St.caption.copyWith(color: c.text2),
                          ),
                          Text(
                            'Привет, ${s.userName}',
                            style: St.heading.copyWith(color: c.text),
                          ),
                        ],
                      ),
                    ),
                    Text('Тема', style: St.caption.copyWith(color: c.text2)),
                    const SizedBox(width: 8),
                    Switch(
                      key: const Key('theme-switch'),
                      value: s.isDark,
                      activeThumbColor: c.onAccent,
                      activeTrackColor: c.accent,
                      onChanged: (_) => s.toggleTheme(),
                    ),
                  ],
                ),
                const SizedBox(height: Sp.s12),
                // ---- limit card
                SCard(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const OverviewScreen()),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Сегодня можно потратить',
                        style: St.caption.copyWith(color: c.text2),
                      ),
                      const SizedBox(height: Sp.s12),
                      LimitRing(
                        key: const Key('limit-ring'),
                        left: s.dailyLeft,
                        limit: s.dailyLimit,
                      ),
                      const SizedBox(height: Sp.s12),
                      SBadge(
                        'Потрачено сегодня ${money(s.spentToday)}',
                        bg: c.surface2,
                        fg: c.text2,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Sp.s12),
                Row(
                  children: [
                    Expanded(
                      child: SCard(
                        radius: Rd.md,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const StipendScreen(),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${s.daysLeft} ${plural(s.daysLeft, 'день', 'дня', 'дней')}',
                              style: St.heading.copyWith(color: c.text),
                            ),
                            Text(
                              'до стипендии · ${s.nextPayment.day} ${monthsGen[s.nextPayment.month - 1]}',
                              style: St.caption.copyWith(color: c.text2),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: Sp.s12),
                    Expanded(
                      child: SCard(
                        radius: Rd.md,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              money(s.balance),
                              key: const Key('balance'),
                              style: St.heading.copyWith(color: c.text),
                            ),
                            Text(
                              'осталось на период',
                              style: St.caption.copyWith(color: c.text2),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (cls != null) ...[
                  const SectionTitle('Учёба'),
                  const SizedBox(height: Sp.s8),
                  GestureDetector(
                    onTap: () => onOpenTab(1),
                    child: ClassCard(cls, now: now),
                  ),
                ],
                const SectionTitle('Кампус'),
                const SizedBox(height: Sp.s8),
                ListRow(
                  key: const Key('tile-cafeteria'),
                  icon: Icons.restaurant_rounded,
                  iconColor: c.catCafe,
                  title: 'Кафетерий · заказ к перемене',
                  subtitle: order == null
                      ? 'Нет активных заказов'
                      : 'Заказ #${order.number}: ${order.status.label}',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => order == null
                          ? const CafeteriaScreen()
                          : OrderStatusScreen(order: order),
                    ),
                  ),
                ),
                const SizedBox(height: Sp.s12),
                ListRow(
                  key: const Key('tile-store'),
                  icon: Icons.storefront_outlined,
                  iconColor: c.accentText,
                  title: 'Онлайн-магазин',
                  subtitle: s.storeCartCount == 0
                      ? 'Товары из интернета в ₸'
                      : 'В корзине: ${s.storeCartCount}',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const StoreScreen()),
                  ),
                ),
                const SizedBox(height: Sp.s12),
                SportSlotCard(
                  sportSlot,
                  onBook: () => s.book(sportSlot),
                  onCancel: () => s.cancelBooking(sportSlot),
                  onWaitlist: () => s.toggleWaitlist(sportSlot),
                ),
                SectionTitle(
                  'Последние траты',
                  action: 'Все',
                  onAction: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const OverviewScreen()),
                  ),
                ),
                for (final e in recent) ExpenseRow(e, today: s.today),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
