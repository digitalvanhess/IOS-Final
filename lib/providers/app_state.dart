import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/app_models.dart';
import '../models/product.dart';
import '../services/local_storage.dart';
import '../services/session_storage.dart';
import '../utils/format.dart';

/// The whole app state. Its fields mirror the Figma prototype variables
/// (collection "App State"): dailyLeft, balance, cartCount, cartTotal,
/// orderStatus, spotsLeft, isBooked, isDark, role.
///
/// This is the app's one global store (Provider + ChangeNotifier):
/// screens read it with `context.watch<AppState>()` in build() and call its
/// methods with `context.read<AppState>()` in button handlers. Every method
/// that changes data ends with `notifyListeners()`, so all screens that
/// watch the store rebuild at once.
class AppState extends ChangeNotifier {
  AppState({
    DateTime Function()? clock,
    this.autoProgress = true,
    this.storage,
    this.session,
  }) : _clock = clock ?? DateTime.now {
    _seed();
    _loadFromDisk();
  }

  /// Disk storage (theme, cart, expenses). null in pure logic tests.
  final LocalStorage? storage;

  /// Encrypted login storage. null in pure logic tests.
  final SessionStorage? session;

  final DateTime Function() _clock;

  /// Order status moves by itself (accepted → cooking → ready) on timers.
  /// Tests switch this off so no timer is left pending.
  final bool autoProgress;
  final List<Timer> _timers = [];

  DateTime get now => _clock();
  DateTime get today => DateTime(now.year, now.month, now.day);

  // ---------------------------------------------------------------- session
  Role role = Role.guest;
  String userName = 'Иван';
  String fullName = 'Иван Каневский';
  String email = '';
  bool isDark = true;
  bool pushEnabled = true;

  /// [remember] = the «Запомнить меня» checkbox: only then the login is
  /// saved to secure storage and survives a restart.
  void login(Role r, {String mail = 'ivan@narxoz.kz', bool remember = true}) {
    role = r;
    email = mail;
    if (remember) session?.save(r, mail);
    notifyListeners();
  }

  void logout() {
    role = Role.guest;
    session?.clear();
    notifyListeners();
  }

  void toggleTheme() {
    isDark = !isDark;
    storage?.saveDarkMode(isDark);
    notifyListeners();
  }

  void setPush(bool v) {
    pushEnabled = v;
    notifyListeners();
  }

  // ------------------------------------------------------------------ money
  /// Money left for the period, after every expense so far.
  late int balance;
  final int stipendAmount = 42000;
  final int payDay = 25;
  /// Lists in the store are never changed in place: every change builds a
  /// NEW list (`[e, ...expenses]`) and assigns it. So the old and the new
  /// state are different objects, `context.select` / `==` notice the change,
  /// and a screen holding the old list does not see it change under it.
  List<Expense> expenses = [];
  final List<Income> incomes = [];
  int _nextExpenseId = 1;
  double gpa = 3.42;
  final double gpaForIncreased = 3.5;

  DateTime get nextPayment {
    final t = today;
    final thisMonth = DateTime(t.year, t.month, payDay);
    return t.isBefore(thisMonth)
        ? thisMonth
        : DateTime(t.year, t.month + 1, payDay);
  }

  /// Days until the next stipend, today included.
  int get daysLeft => math.max(1, nextPayment.difference(today).inDays);

  int get spentToday => expenses
      .where((e) => !e.at.isBefore(today))
      .fold(0, (s, e) => s + e.amount);

  /// Today's limit: the money there was this morning spread evenly over the
  /// days left until the stipend.
  int get dailyLimit => ((balance + spentToday) / daysLeft).floor();

  /// What can still be spent today (negative = overspent).
  int get dailyLeft => dailyLimit - spentToday;

  /// The daily limit for the following days if today's budget is used up.
  int get upcomingLimit => daysLeft <= 1
      ? balance
      : ((balance - math.max(dailyLeft, 0)) / (daysLeft - 1)).floor();

  /// Limit for the following days after spending [amount] now.
  int upcomingLimitAfter(int amount) {
    if (daysLeft <= 1) return balance - amount;
    final leftToday = math.max(dailyLeft - amount, 0);
    return ((balance - amount - leftToday) / (daysLeft - 1)).floor();
  }

  bool exceedsToday(int amount) => amount > dailyLeft;

  Expense addExpense(int amount, Category category, {String? title}) {
    final e = Expense(
      id: _nextExpenseId++,
      title: title ?? category.label,
      amount: amount,
      category: category,
      at: now,
    );
    expenses = [e, ...expenses];
    balance -= amount;
    _saveMoney();
    if (dailyLeft < 0) {
      _notify(
        'Лимит на сегодня превышен',
        'Лимит на следующие дни: ${money(upcomingLimit)}',
        NoteKind.money,
      );
    } else if (dailyLeft < 500) {
      _notify(
        'Лимит почти исчерпан',
        'Осталось ${money(dailyLeft)} на сегодня',
        NoteKind.money,
      );
    }
    notifyListeners();
    return e;
  }

  void removeExpense(Expense e) {
    if (expenses.contains(e)) {
      expenses = expenses.where((x) => x != e).toList();
      balance += e.amount;
      _saveMoney();
      notifyListeners();
    }
  }

  /// Undo for a deleted expense: puts it back in date order.
  void restoreExpense(Expense e) {
    if (expenses.contains(e)) return;
    expenses = [...expenses, e]..sort((a, b) => b.at.compareTo(a.at));
    balance -= e.amount;
    _saveMoney();
    notifyListeners();
  }

  List<Expense> expensesSince(DateTime from) =>
      expenses.where((e) => !e.at.isBefore(from)).toList();

  Map<Category, int> totalsSince(DateTime from) {
    final m = <Category, int>{};
    for (final e in expensesSince(from)) {
      m[e.category] = (m[e.category] ?? 0) + e.amount;
    }
    return m;
  }

  /// Average spend per day over the last 7 days, used for the forecast.
  int get avgPerDay {
    final from = today.subtract(const Duration(days: 6));
    final total = expensesSince(from).fold(0, (s, e) => s + e.amount);
    return (total / 7).round();
  }

  /// Day when the money runs out at the current pace (null = it lasts).
  DateTime? get runOutDate {
    final avg = avgPerDay;
    if (avg <= 0) return null;
    final days = (balance / avg).floor();
    final d = today.add(Duration(days: days));
    return d.isBefore(nextPayment) ? d : null;
  }

  // ------------------------------------------------------------- cafeteria
  static const menu = [
    MenuItem(
      'combo',
      'Комбо «Студент»',
      'Плов, салат, чай',
      1900,
      'Комбо',
      Icons.lunch_dining_outlined,
    ),
    MenuItem(
      'combo2',
      'Комбо «Лёгкое»',
      'Суп, лепёшка, морс',
      1500,
      'Комбо',
      Icons.ramen_dining_outlined,
    ),
    MenuItem(
      'lagman',
      'Лагман',
      'Говядина, 350 г',
      1600,
      'Горячее',
      Icons.ramen_dining_outlined,
    ),
    MenuItem(
      'manty',
      'Манты',
      '5 шт, со сметаной',
      1400,
      'Горячее',
      Icons.rice_bowl_outlined,
    ),
    MenuItem(
      'samsa',
      'Самса',
      'С говядиной',
      450,
      'Горячее',
      Icons.bakery_dining_outlined,
    ),
    MenuItem(
      'americano',
      'Американо',
      '300 мл',
      700,
      'Напитки',
      Icons.local_cafe_outlined,
    ),
    MenuItem(
      'tea',
      'Чай с лимоном',
      '400 мл',
      300,
      'Напитки',
      Icons.emoji_food_beverage_outlined,
    ),
    MenuItem(
      'juice',
      'Свежевыжатый сок',
      'Апельсин, 300 мл',
      1100,
      'Напитки',
      Icons.local_drink_outlined,
      inStock: false,
    ),
  ];

  Map<String, int> cart = {};
  Order? activeOrder;
  final List<Order> vendorQueue = [];
  int _orderNo = 128;

  int get cartCount => cart.values.fold(0, (s, q) => s + q);
  int get cartTotal => cart.entries.fold(
    0,
    (s, e) => s + menu.firstWhere((m) => m.id == e.key).price * e.value,
  );
  int qty(String id) => cart[id] ?? 0;

  void addToCart(MenuItem item) {
    if (!item.inStock) return;
    cart = {...cart, item.id: qty(item.id) + 1};
    notifyListeners();
  }

  void removeFromCart(MenuItem item) {
    final q = qty(item.id);
    cart = q <= 1
        ? (Map.of(cart)..remove(item.id))
        : {...cart, item.id: q - 1};
    notifyListeners();
  }

  /// Pickup time: right after the current or next class, else in 15 min.
  DateTime get suggestedPickup {
    final cls = currentOrNextClass;
    if (cls != null && cls.end.difference(now).inMinutes < 120) {
      return cls.end.add(const Duration(minutes: 5));
    }
    return now.add(const Duration(minutes: 15));
  }

  Order placeOrder({required bool afterClass}) {
    final lines = cart.entries
        .map((e) => (menu.firstWhere((m) => m.id == e.key), e.value))
        .toList();
    final total = cartTotal;
    final order = Order(
      number: _orderNo++,
      lines: lines,
      total: total,
      pickupAt: afterClass
          ? suggestedPickup
          : now.add(const Duration(minutes: 10)),
      afterClass: afterClass,
    );
    activeOrder = order;
    vendorQueue.insert(0, order);
    cart = {};
    addExpense(
      total,
      Category.cafe,
      title: 'Кафетерий · заказ #${order.number}',
    );
    if (autoProgress) {
      _timers.add(
        Timer(const Duration(seconds: 4), () {
          if (order.status == OrderStatus.accepted) {
            setOrderStatus(order, OrderStatus.cooking);
          }
        }),
      );
      _timers.add(
        Timer(const Duration(seconds: 25), () {
          if (order.status == OrderStatus.cooking) {
            setOrderStatus(order, OrderStatus.ready);
          }
        }),
      );
    }
    notifyListeners();
    return order;
  }

  void setOrderStatus(Order order, OrderStatus status) {
    order.status = status;
    if (status == OrderStatus.ready) {
      _notify(
        'Заказ #${order.number} готов',
        'Касса №2 · 1 корпус · покажи QR',
        NoteKind.food,
      );
    }
    if (status == OrderStatus.issued && activeOrder == order) {
      activeOrder = null;
    }
    notifyListeners();
  }

  // ------------------------------------------------------ online store
  /// Products from the REST API that the user put in the cart.
  List<Product> storeCart = [];

  int get storeCartCount => storeCart.length;
  int get storeCartTotal => storeCart.fold(0, (sum, p) => sum + p.priceKzt);
  bool isInStoreCart(Product p) => storeCart.any((x) => x.id == p.id);

  void addToStoreCart(Product p) {
    if (isInStoreCart(p)) return;
    storeCart = [...storeCart, p];
    storage?.saveStoreCart(storeCart);
    notifyListeners();
  }

  void removeFromStoreCart(Product p) {
    storeCart = storeCart.where((x) => x.id != p.id).toList();
    storage?.saveStoreCart(storeCart);
    notifyListeners();
  }

  /// Undo after a delete: puts the product back where it was.
  void restoreToStoreCart(Product p, int index) {
    if (isInStoreCart(p)) return;
    final at = index.clamp(0, storeCart.length);
    storeCart = [...storeCart.take(at), p, ...storeCart.skip(at)];
    storage?.saveStoreCart(storeCart);
    notifyListeners();
  }

  void clearStoreCart() {
    storeCart = [];
    storage?.saveStoreCart(storeCart);
    notifyListeners();
  }

  /// Pays for the cart: it becomes one expense and the cart is emptied.
  void checkoutStoreCart() {
    if (storeCart.isEmpty) return;
    final count = storeCart.length;
    final total = storeCartTotal;
    storeCart = [];
    storage?.saveStoreCart(storeCart);
    addExpense(
      total,
      Category.other,
      title:
          'Онлайн-магазин · $count ${plural(count, 'товар', 'товара', 'товаров')}',
    );
  }

  // ------------------------------------------------------------------ merch
  static const merchCatalog = [
    MerchItem(
      'hoodie',
      'Худи Narxoz',
      'Оверсайз, 80% хлопок',
      14900,
      Icons.checkroom_outlined,
      ['XS', 'S', 'M', 'L', 'XL'],
      6,
    ),
    MerchItem(
      'tee',
      'Футболка',
      'Белая, хлопок',
      6500,
      Icons.dry_cleaning_outlined,
      ['S', 'M', 'L', 'XL'],
      12,
    ),
    MerchItem(
      'mug',
      'Кружка',
      '350 мл, керамика',
      3200,
      Icons.coffee_outlined,
      [],
      20,
    ),
    MerchItem(
      'bag',
      'Шоппер Narxoz',
      'Плотный хлопок',
      3500,
      Icons.shopping_bag_outlined,
      [],
      0,
    ),
  ];
  final Map<String, int> merchStock = {
    for (final m in merchCatalog) m.id: m.stock,
  };
  int bonusPoints = 340;

  /// 1 point = 10 ₸, at most 30% of the price.
  int bonusDiscount(int price) =>
      math.min(bonusPoints * 10, (price * 0.3).floor());

  void buyMerch(MerchItem item, String? size, {required bool useBonus}) {
    final discount = useBonus ? bonusDiscount(item.price) : 0;
    final pay = item.price - discount;
    if (useBonus) bonusPoints -= (discount / 10).ceil();
    merchStock[item.id] = (merchStock[item.id] ?? 1) - 1;
    addExpense(
      pay,
      Category.other,
      title: 'Мерч · ${item.title}${size != null ? ' ($size)' : ''}',
    );
    _notify(
      'Заказ мерча оформлен',
      '${item.title} · самовывоз в студ. офисе, 1 корпус',
      NoteKind.money,
    );
    notifyListeners();
  }

  // --------------------------------------------------------------- schedule
  final List<ClassItem> todayClasses = [];
  int selectedDay = 0; // 0 = today

  void selectDay(int i) {
    selectedDay = i;
    notifyListeners();
  }

  List<ClassItem> classesFor(int dayOffset) {
    if (dayOffset == 0) return todayClasses;
    final d = today.add(Duration(days: dayOffset));
    if (d.weekday == DateTime.sunday) return [];
    final variants = [
      ['Базы данных', 'Ахметова А.', 'Корпус 2 · ауд. 305'],
      ['Английский язык', 'Smith J.', 'Корпус 1 · ауд. 404'],
      ['Компьютерные сети', 'Каримов Е.', 'Корпус 1 · ауд. 214'],
      ['UI/UX дизайн', 'Сейткали Д.', 'Онлайн · Teams'],
      ['Мобильная разработка', 'Ли В.', 'Корпус 3 · ауд. 118'],
    ];
    final list = <ClassItem>[];
    final starts = [
      const Duration(hours: 9),
      const Duration(hours: 10, minutes: 40),
      const Duration(hours: 12, minutes: 20),
    ];
    for (var i = 0; i < 3; i++) {
      final v = variants[(dayOffset + i) % variants.length];
      final s = d.add(starts[i]);
      list.add(
        ClassItem(
          id: 'd$dayOffset-$i',
          title: v[0],
          teacher: v[1],
          room: v[2],
          start: s,
          end: s.add(const Duration(minutes: 80)),
          online: v[2].startsWith('Онлайн'),
        ),
      );
    }
    return list;
  }

  ClassItem? get currentOrNextClass {
    for (final c in todayClasses) {
      if (now.isBefore(c.end)) return c;
    }
    return null;
  }

  /// Free gap of 60+ minutes between two classes today.
  (DateTime, Duration)? get nextWindow {
    for (var i = 0; i < todayClasses.length - 1; i++) {
      final gap = todayClasses[i + 1].start.difference(todayClasses[i].end);
      if (gap.inMinutes >= 60 && now.isBefore(todayClasses[i + 1].start)) {
        return (todayClasses[i].end, gap);
      }
    }
    return null;
  }

  /// Admin: move a class to another room and (optionally) notify the group.
  void moveClass(
    ClassItem c,
    String newRoom,
    String reason, {
    required bool notifyGroup,
  }) {
    final old = c.room;
    c.room = newRoom;
    c.changeNote = 'Перенесена: $old → $newRoom';
    if (notifyGroup) {
      _notify(
        'Пара перенесена',
        '${c.title}: $newRoom · $reason',
        NoteKind.study,
      );
    }
    notifyListeners();
  }

  // ------------------------------------------------------------------ sport
  final List<SportSlot> sport = [];
  int attendance = 12;
  final int attendanceNeeded = 15;

  void book(SportSlot s) {
    if (s.booked || s.left <= 0) return;
    s.taken++;
    s.booked = true;
    s.waiting = false;
    _notify(
      'Запись подтверждена',
      '${s.title} · ${hm(s.start)}',
      NoteKind.sport,
    );
    notifyListeners();
  }

  void cancelBooking(SportSlot s) {
    if (!s.booked) return;
    s.taken--;
    s.booked = false;
    notifyListeners();
  }

  void toggleWaitlist(SportSlot s) {
    s.waiting = !s.waiting;
    notifyListeners();
  }

  SportSlot? get nextBooked {
    for (final s in sport) {
      if (s.booked && now.isBefore(s.end)) return s;
    }
    return null;
  }

  // ---------------------------------------------------------- notifications
  final List<AppNotification> notifications = [];
  int get unread => notifications.where((n) => !n.read).length;

  void markAllRead() {
    for (final n in notifications) {
      n.read = true;
    }
    notifyListeners();
  }

  void _notify(String title, String body, NoteKind kind) {
    if (!pushEnabled && kind != NoteKind.money) return;
    notifications.insert(0, AppNotification(title, body, now, kind));
  }

  // ------------------------------------------------------------------- disk
  /// Replaces the demo data with what was saved on the last run.
  void _loadFromDisk() {
    final disk = storage;
    if (disk == null) return;
    isDark = disk.loadDarkMode();
    storeCart = disk.loadStoreCart();
    final savedExpenses = disk.loadExpenses();
    final savedBalance = disk.loadBalance();
    if (savedExpenses != null && savedBalance != null) {
      expenses = savedExpenses;
      balance = savedBalance;
      for (final e in savedExpenses) {
        if (e.id >= _nextExpenseId) _nextExpenseId = e.id + 1;
      }
    }
  }

  void _saveMoney() => storage?.saveMoney(expenses, balance);

  // ------------------------------------------------------------------- seed
  void _seed() {
    final t = today;
    final n = now;
    // Start every demo with a limit of exactly 3 200 ₸ for today.
    balance = 3200 * daysLeft;

    final y = t.subtract(const Duration(days: 1));
    final past = <(String, int, Category, DateTime)>[
      (
        'Столовая кампуса',
        1200,
        Category.food,
        y.add(const Duration(hours: 13, minutes: 20)),
      ),
      (
        'Magnum',
        3400,
        Category.groceries,
        y.add(const Duration(hours: 19, minutes: 5)),
      ),
      (
        'Проезд · Onay',
        240,
        Category.transport,
        y.add(const Duration(hours: 8, minutes: 10)),
      ),
      (
        'Кофе с одногруппниками',
        1800,
        Category.cafe,
        t.subtract(const Duration(days: 2)).add(const Duration(hours: 16)),
      ),
      (
        'Кино',
        2500,
        Category.fun,
        t.subtract(const Duration(days: 3)).add(const Duration(hours: 20)),
      ),
      (
        'Донер у общежития',
        1800,
        Category.food,
        t
            .subtract(const Duration(days: 3))
            .add(const Duration(hours: 21, minutes: 10)),
      ),
      (
        'Small',
        2600,
        Category.groceries,
        t.subtract(const Duration(days: 4)).add(const Duration(hours: 18)),
      ),
      (
        'Кафе «Кампус»',
        2200,
        Category.cafe,
        t.subtract(const Duration(days: 5)).add(const Duration(hours: 15)),
      ),
      (
        'Такси',
        1600,
        Category.transport,
        t.subtract(const Duration(days: 6)).add(const Duration(hours: 23)),
      ),
    ];
    for (final p in past) {
      expenses.add(
        Expense(
          id: _nextExpenseId++,
          title: p.$1,
          amount: p.$2,
          category: p.$3,
          at: p.$4,
        ),
      );
    }

    incomes.addAll([
      Income(
        'Академическая стипендия',
        stipendAmount,
        DateTime(t.year, t.month - 1, payDay),
      ),
      Income('Перевод от родителей', 20000, DateTime(t.year, t.month - 1, 12)),
      Income(
        'Академическая стипендия',
        stipendAmount,
        DateTime(t.year, t.month - 2, payDay),
      ),
    ]);

    // Today's classes are placed around "now", so the demo always has a
    // class in progress, one coming up and one moved to another room.
    DateTime at(int minutes) => n.add(Duration(minutes: minutes));
    todayClasses.addAll([
      ClassItem(
        id: 'c1',
        title: 'UI/UX дизайн',
        teacher: 'Сейткали Д.',
        start: at(-200),
        end: at(-120),
        room: 'Онлайн · Teams',
        online: true,
      ),
      ClassItem(
        id: 'c2',
        title: 'Компьютерные сети',
        teacher: 'Каримов Е.',
        start: at(-35),
        end: at(45),
        room: 'Корпус 1 · ауд. 214',
      ),
      ClassItem(
        id: 'c3',
        title: 'Базы данных',
        teacher: 'Ахметова А.',
        start: at(65),
        end: at(145),
        room: 'Корпус 2 · ауд. 305',
      ),
      ClassItem(
        id: 'c4',
        title: 'Английский язык',
        teacher: 'Smith J.',
        start: at(235),
        end: at(315),
        room: 'Корпус 1 · ауд. 112',
        changeNote: 'Перенесена: ауд. 404 → 112',
      ),
    ]);

    final evening = t.add(const Duration(hours: 18));
    sport.addAll([
      SportSlot(
        id: 's1',
        title: 'Волейбол',
        place: 'Спортзал · 1 корпус',
        start: evening,
        end: evening.add(const Duration(minutes: 90)),
        capacity: 20,
        taken: 16,
      ),
      SportSlot(
        id: 's2',
        title: 'Тренажёрный зал',
        place: 'Корпус 3',
        start: evening.add(const Duration(hours: 1)),
        end: evening.add(const Duration(hours: 2, minutes: 30)),
        capacity: 15,
        taken: 11,
      ),
      SportSlot(
        id: 's3',
        title: 'Йога',
        place: 'Зал 2',
        start: evening.add(const Duration(hours: 2)),
        end: evening.add(const Duration(hours: 3)),
        capacity: 12,
        taken: 12,
      ),
      SportSlot(
        id: 's4',
        title: 'Футбол',
        place: 'Стадион',
        start: evening.add(const Duration(days: 1)),
        end: evening.add(const Duration(days: 1, hours: 2)),
        capacity: 22,
        taken: 9,
      ),
    ]);

    vendorQueue.addAll([
      Order(
        number: 126,
        lines: [(menu[2], 2)],
        total: 3200,
        pickupAt: at(20),
        afterClass: true,
        status: OrderStatus.cooking,
      ),
      Order(
        number: 127,
        lines: [(menu[4], 3), (menu[6], 1)],
        total: 1650,
        pickupAt: at(25),
        afterClass: true,
      ),
    ]);

    notifications.addAll([
      AppNotification(
        'Пара перенесена',
        'Английский: ауд. 404 → 112',
        n.subtract(const Duration(minutes: 40)),
        NoteKind.study,
      ),
      AppNotification(
        'Дедлайн завтра',
        'Лаба по сетям · до 23:59',
        n.subtract(const Duration(hours: 3)),
        NoteKind.study,
      ),
      AppNotification(
        'Стипендия зачислена',
        '+${money(stipendAmount)}',
        DateTime(t.year, t.month - 1, payDay, 10),
        NoteKind.money,
        read: true,
      ),
    ]);
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }
}
