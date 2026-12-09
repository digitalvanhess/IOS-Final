import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stipa/superapp/app.dart';
import 'package:stipa/superapp/models.dart';
import 'package:stipa/superapp/state.dart';

void main() {
  // A fixed clock: Monday 7 Dec 2026, 12:00 → 18 days to the 25th.
  DateTime clock() => DateTime(2026, 12, 7, 12);

  group('AppState logic (mirrors the Figma variables)', () {
    test('daily limit starts at 3 200 and recalculates after spending', () {
      final s = AppState(clock: clock, autoProgress: false);
      expect(s.daysLeft, 18);
      expect(s.dailyLimit, 3200);
      expect(s.dailyLeft, 3200);
      s.addExpense(1200, Category.food);
      expect(s.dailyLeft, 2000);
      expect(s.dailyLimit, 3200, reason: 'limit for today stays the same');
      expect(s.upcomingLimit, 3200, reason: 'within the limit nothing changes');
    });

    test('overspending lowers the limit for the following days', () {
      final s = AppState(clock: clock, autoProgress: false);
      expect(s.exceedsToday(5000), isTrue);
      final after = s.upcomingLimitAfter(5000);
      expect(after, lessThan(3200));
      s.addExpense(5000, Category.cafe);
      expect(s.dailyLeft, -1800);
      expect(s.upcomingLimit, after);
    });

    test('cart → order → expense → vendor marks ready', () {
      final s = AppState(clock: clock, autoProgress: false);
      final combo = AppState.menu.firstWhere((m) => m.id == 'combo');
      s.addToCart(combo);
      s.addToCart(combo);
      expect(s.cartCount, 2);
      expect(s.cartTotal, 3800);
      final balance = s.balance;
      final order = s.placeOrder(afterClass: true);
      expect(s.cartCount, 0);
      expect(s.balance, balance - 3800);
      expect(s.expenses.first.category, Category.cafe);
      expect(s.vendorQueue.first, order);
      s.setOrderStatus(order, OrderStatus.ready);
      expect(s.notifications.first.title, contains('готов'));
    });

    test('sport booking takes a spot and cancelling returns it', () {
      final s = AppState(clock: clock, autoProgress: false);
      final v = s.sport.first;
      final left = v.left;
      s.book(v);
      expect(v.left, left - 1);
      expect(v.booked, isTrue);
      s.cancelBooking(v);
      expect(v.left, left);
    });

    test('admin moves a class and students get a notification', () {
      final s = AppState(clock: clock, autoProgress: false);
      final cl = s.todayClasses[2];
      s.moveClass(cl, 'Корпус 3 · ауд. 118', 'Ремонт', notifyGroup: true);
      expect(cl.room, 'Корпус 3 · ауд. 118');
      expect(s.notifications.first.title, 'Пара перенесена');
    });
  });

  group('UI', () {
    Future<void> pumpApp(WidgetTester t, AppState s) async {
      t.view.physicalSize = const Size(1170, 2532);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await t.pumpWidget(StipaSuperApp(state: s));
      await t.pumpAndSettle();
    }

    testWidgets('login validates the email', (t) async {
      final s = AppState(clock: clock, autoProgress: false);
      await pumpApp(t, s);
      await t.enterText(find.byKey(const Key('login-email')), 'ivan@narxoz');
      await t.tap(find.byKey(const Key('login-student')));
      await t.pump();
      expect(find.text('Неверный формат почты'), findsOneWidget);
      expect(s.role, Role.guest);
    });

    testWidgets('student logs in, adds an expense, hub updates', (t) async {
      final s = AppState(clock: clock, autoProgress: false);
      await pumpApp(t, s);
      await t.tap(find.byKey(const Key('login-student')));
      await t.pumpAndSettle();
      expect(s.role, Role.student);
      expect(find.text('Сегодня можно потратить'), findsOneWidget);

      await t.tap(find.byKey(const Key('fab-add')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('key-1')));
      await t.tap(find.byKey(const Key('key-000')));
      await t.tap(find.byKey(const Key('cat-food')));
      await t.pump();
      await t.tap(find.byKey(const Key('save-expense')));
      await t.pumpAndSettle();
      expect(s.dailyLeft, 2200);
    });

    testWidgets('cafeteria order over the limit shows the warning', (t) async {
      final s = AppState(clock: clock, autoProgress: false);
      s.login(Role.student);
      await pumpApp(t, s);
      await t.ensureVisible(find.byKey(const Key('tile-cafeteria')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('tile-cafeteria')));
      await t.pumpAndSettle();
      for (var i = 0; i < 2; i++) {
        await t.tap(find.byKey(const Key('menu-combo')));
        await t.pump();
      }
      expect(s.cartTotal, 3800);
      await t.tap(find.byKey(const Key('cart-bar')));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const Key('pay')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('pay')));
      await t.pumpAndSettle();
      expect(find.text('Превышение лимита'), findsOneWidget);
      await t.tap(find.text('Оплатить').last);
      await t.pumpAndSettle();
      expect(s.activeOrder, isNotNull);
      expect(find.byKey(const Key('order-status')), findsOneWidget);
    });
  });
}
