// Tests for the final-project rubric: REST API, 3 UI states, search with
// debounce, Hero/PageView, global cart badge, disk storage (kill & restart),
// secure login storage, deep links, and zero overflow on every screen.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stipa/app.dart';
import 'package:stipa/models/app_models.dart';
import 'package:stipa/models/product.dart';
import 'package:stipa/providers/app_state.dart';
import 'package:stipa/screens/login.dart';
import 'package:stipa/screens/money.dart';
import 'package:stipa/screens/product_detail.dart';
import 'package:stipa/screens/profile.dart';
import 'package:stipa/screens/shell.dart';
import 'package:stipa/screens/shop.dart';
import 'package:stipa/screens/staff.dart';
import 'package:stipa/screens/store.dart';
import 'package:stipa/screens/store_cart.dart';
import 'package:stipa/screens/study.dart';
import 'package:stipa/services/deep_links.dart';
import 'package:stipa/services/local_storage.dart';
import 'package:stipa/services/product_api.dart';
import 'package:stipa/services/session_storage.dart';
import 'package:stipa/theme/stipa_theme.dart';

DateTime clock() => DateTime(2026, 12, 7, 12);

/// What fakestoreapi.com sends, shortened. Product 2 has an int price.
final productsJson = [
  {
    'id': 1,
    'title': 'Fjallraven Backpack',
    'price': 109.95,
    'description': 'Your perfect pack for everyday use.',
    'category': "men's clothing",
    'image': 'https://fakestoreapi.com/img/1.jpg',
    'rating': {'rate': 3.9, 'count': 120},
  },
  {
    'id': 2,
    'title': 'Mens Casual T-Shirt',
    'price': 22,
    'description': 'Slim-fitting style.',
    'category': "men's clothing",
    'image': 'https://fakestoreapi.com/img/2.jpg',
    'rating': {'rate': 4, 'count': 259},
  },
  {
    'id': 3,
    'title': 'Gold Ring',
    'price': 9.99,
    'description': 'A ring.',
    'category': 'jewelery',
    'image': 'https://fakestoreapi.com/img/3.jpg',
    'rating': {'rate': 3.0, 'count': 400},
  },
];

/// A fake server: no real network in tests.
ProductApi fakeApi({int status = 200, bool offline = false}) {
  return ProductApi(
    client: MockClient((request) async {
      if (offline) throw http.ClientException('no internet');
      if (status != 200) return http.Response('', status);
      final path = request.url.path;
      if (path == '/products') {
        return http.Response(jsonEncode(productsJson), 200);
      }
      final id = int.parse(path.split('/').last);
      final item = productsJson.where((p) => p['id'] == id);
      return http.Response(item.isEmpty ? '' : jsonEncode(item.first), 200);
    }),
  );
}

Product sampleProduct() =>
    Product.fromJson(productsJson.first.cast<String, dynamic>());

const phoneSizes = {
  'iPhone SE (1st gen)': Size(320, 568),
  'iPhone SE': Size(375, 667),
  'iPhone 15': Size(393, 852),
  'iPad': Size(1024, 1366),
  'Landscape phone': Size(844, 390),
};

void setSize(WidgetTester t, Size size) {
  t.view.physicalSize = size * 3;
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
}

/// Shows one screen with the same providers and theme as the real app.
Future<void> pumpScreen(
  WidgetTester t,
  Widget screen, {
  AppState? state,
  ProductApi? api,
}) async {
  final s =
      state ??
      (AppState(clock: clock, autoProgress: false)..login(Role.student));
  await t.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>.value(value: s),
        Provider<ProductApi>.value(value: api ?? fakeApi()),
      ],
      child: MaterialApp(
        theme: buildStipaTheme(StipaColors.dark, Brightness.dark),
        home: screen,
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('Product.fromJson', () {
    test('reads double and int prices (as num).toDouble()', () {
      final list = productsJson.map((j) => Product.fromJson(j.cast())).toList();
      expect(list[0].price, 109.95);
      expect(list[1].price, 22.0, reason: '"price": 22 must not crash');
      expect(list[1].rating, 4.0);
      expect(list[0].priceKzt, (109.95 * 520).round());
    });

    test('missing fields get fallbacks', () {
      final p = Product.fromJson({});
      expect(p.id, 0);
      expect(p.title, 'Без названия');
      expect(p.price, 0.0);
      expect(p.rating, 0.0);
    });

    test('toJson → fromJson gives the same product', () {
      final p = Product.fromJson(sampleProduct().toJson());
      expect(p.id, 1);
      expect(p.price, 109.95);
      expect(p.reviewCount, 120);
    });
  });

  group('ProductApi', () {
    test('200 → list of products', () async {
      final list = await fakeApi().fetchProducts();
      expect(list.length, 3);
    });

    test('404, 500 and no internet → readable errors', () async {
      expect(
        () => fakeApi(status: 404).fetchProducts(),
        throwsA(isA<ProductApiException>()),
      );
      await expectLater(
        fakeApi(status: 500).fetchProducts(),
        throwsA(predicate((e) => '$e' == 'Ошибка сервера (500)')),
      );
      await expectLater(
        fakeApi(offline: true).fetchProducts(),
        throwsA(predicate((e) => '$e' == 'Нет подключения к интернету')),
      );
    });

    test('fetchProduct by id (used by deep links)', () async {
      final p = await fakeApi().fetchProduct(2);
      expect(p.title, 'Mens Casual T-Shirt');
      expect(
        () => fakeApi().fetchProduct(99),
        throwsA(isA<ProductApiException>()),
      );
    });
  });

  group('Online store UI', () {
    testWidgets('loading → list, search with debounce', (t) async {
      setSize(t, const Size(393, 852));
      final s = AppState(clock: clock, autoProgress: false)
        ..login(Role.student);
      await t.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AppState>.value(value: s),
            Provider<ProductApi>.value(value: fakeApi()),
          ],
          child: MaterialApp(
            theme: buildStipaTheme(StipaColors.dark, Brightness.dark),
            home: const StoreScreen(),
          ),
        ),
      );
      // First frame: the spinner.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await t.pumpAndSettle();
      expect(find.text('Fjallraven Backpack'), findsOneWidget);
      expect(find.text('Gold Ring'), findsOneWidget);

      await t.enterText(find.byKey(const Key('store-search')), 'ring');
      await t.pump(const Duration(milliseconds: 100));
      expect(
        find.text('Fjallraven Backpack'),
        findsOneWidget,
        reason: 'debounce: nothing filtered before 400 ms',
      );
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('Fjallraven Backpack'), findsNothing);
      expect(find.text('Gold Ring'), findsOneWidget);
    });

    testWidgets('error → Повторить → list', (t) async {
      setSize(t, const Size(393, 852));
      var fail = true;
      final api = ProductApi(
        client: MockClient(
          (_) async => fail
              ? http.Response('', 500)
              : http.Response(jsonEncode(productsJson), 200),
        ),
      );
      await pumpScreen(t, const StoreScreen(), api: api);
      expect(find.text('Нет связи с магазином'), findsOneWidget);
      expect(find.text('Ошибка сервера (500)'), findsOneWidget);
      fail = false;
      await t.tap(find.byKey(const Key('store-retry')));
      await t.pumpAndSettle();
      expect(find.text('Fjallraven Backpack'), findsOneWidget);
    });

    test('no internet (SocketException) → readable message', () async {
      final api = ProductApi(
        client: MockClient(
          (_) async => throw const SocketException('Failed host lookup'),
        ),
      );
      await expectLater(
        api.fetchProducts(),
        throwsA(
          isA<ProductApiException>().having(
            (e) => e.message,
            'message',
            'Нет подключения к интернету',
          ),
        ),
      );
    });

    test('store builds a new list instead of changing the old one', () {
      final s = AppState(clock: clock, autoProgress: false);
      final before = s.storeCart;
      s.addToStoreCart(
        Product.fromJson(productsJson.first as Map<String, dynamic>),
      );
      expect(identical(before, s.storeCart), isFalse);
      expect(before, isEmpty, reason: 'the old list stays as it was');
      expect(s.storeCart, hasLength(1));

      final expensesBefore = s.expenses;
      s.addExpense(500, Category.food);
      expect(identical(expensesBefore, s.expenses), isFalse);
      expect(s.expenses.length, expensesBefore.length + 1);
    });

    testWidgets('pull-to-refresh reloads the list', (t) async {
      setSize(t, const Size(393, 852));
      var calls = 0;
      final api = ProductApi(
        client: MockClient((_) async {
          calls++;
          return http.Response(jsonEncode(productsJson), 200);
        }),
      );
      await pumpScreen(t, const StoreScreen(), api: api);
      await t.fling(
        find.text('Fjallraven Backpack'),
        const Offset(0, 400),
        1000,
      );
      await t.pumpAndSettle();
      expect(calls, 2);
    });

    testWidgets('detail: carousel, add to cart, badge on every screen', (
      t,
    ) async {
      setSize(t, const Size(393, 852));
      final s = AppState(clock: clock, autoProgress: false)
        ..login(Role.student);
      await t.pumpWidget(StipaSuperApp(state: s, api: fakeApi()));
      await t.pumpAndSettle();

      // Hub → online store → product.
      await t.ensureVisible(find.byKey(const Key('tile-store')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('tile-store')));
      await t.pumpAndSettle();
      await t.tap(find.text('Fjallraven Backpack'));
      await t.pumpAndSettle();

      // PageView carousel.
      expect(find.text('1 / 3'), findsOneWidget);
      await t.drag(find.byKey(const Key('carousel')), const Offset(-500, 0));
      await t.pumpAndSettle();
      expect(find.text('2 / 3'), findsOneWidget);

      // Add to cart → the badge on this screen shows 1.
      await t.tap(find.byKey(const Key('add-to-cart')));
      await t.pumpAndSettle();
      expect(s.storeCartCount, 1);
      expect(find.byKey(const Key('open-cart')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('store-cart-button')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );

      // Back to the store list: the same badge there.
      navigatorKey.currentState!.pop();
      await t.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('store-cart-button')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );

      // And on the bottom tab bar of the hub.
      navigatorKey.currentState!.pop();
      await t.pumpAndSettle();
      final tabBadge = t.widget<Badge>(find.byKey(const Key('tab-badge-2')));
      expect(tabBadge.isLabelVisible, isTrue);
    });

    testWidgets('cart: delete + undo, total, checkout becomes an expense', (
      t,
    ) async {
      setSize(t, const Size(393, 852));
      final s = AppState(clock: clock, autoProgress: false)
        ..login(Role.student);
      final products = productsJson
          .map((j) => Product.fromJson(j.cast()))
          .toList();
      s.addToStoreCart(products[0]);
      s.addToStoreCart(products[1]);
      await pumpScreen(t, const StoreCartScreen(), state: s);
      expect(find.text('Корзина'), findsOneWidget);

      await t.tap(find.byKey(const Key('delete-1')));
      await t.pumpAndSettle();
      expect(s.storeCartCount, 1);
      await t.tap(find.text('Отменить'));
      await t.pumpAndSettle();
      expect(s.storeCartCount, 2);
      expect(s.storeCart.first.id, 1, reason: 'undo puts it back in place');

      final balance = s.balance;
      final total = s.storeCartTotal;
      await t.tap(find.byKey(const Key('checkout')));
      await t.pumpAndSettle();
      expect(s.storeCartCount, 0);
      expect(s.balance, balance - total);
      expect(s.expenses.first.title, startsWith('Онлайн-магазин'));
    });

    testWidgets('share sheet shows the deep link', (t) async {
      setSize(t, const Size(393, 852));
      await pumpScreen(t, ProductDetailScreen(product: sampleProduct()));
      await t.tap(find.byKey(const Key('share-button')));
      await t.pumpAndSettle();
      expect(find.text('narxoz://store/product/1'), findsOneWidget);
    });
  });

  group('Deep links', () {
    test('narxoz://store/product/5 → 5', () {
      expect(productIdFromLink(Uri.parse('narxoz://store/product/5')), 5);
      expect(productIdFromLink(Uri.parse('narxoz://store/cart')), isNull);
      expect(productIdFromLink(Uri.parse('https://store/product/5')), isNull);
      expect(
        productIdFromLink(Uri.parse('narxoz://store/product/abc')),
        isNull,
      );
    });

    testWidgets('link screen loads the product by id', (t) async {
      setSize(t, const Size(393, 852));
      await pumpScreen(t, const ProductLinkScreen(productId: 2));
      expect(find.text('Mens Casual T-Shirt'), findsOneWidget);
    });
  });

  group('Local storage (kill & restart)', () {
    test('theme, cart and expenses survive a restart', () async {
      final prefs = await SharedPreferences.getInstance();

      // First run.
      final first = AppState(
        clock: clock,
        autoProgress: false,
        storage: LocalStorage(prefs),
      );
      expect(first.isDark, isTrue, reason: 'dark by default');
      first.toggleTheme();
      first.addToStoreCart(sampleProduct());
      first.addExpense(1500, Category.food, title: 'Обед');
      final balance = first.balance;

      // "Kill the app": a brand-new AppState reads the same disk.
      final second = AppState(
        clock: clock,
        autoProgress: false,
        storage: LocalStorage(prefs),
      );
      expect(second.isDark, isFalse);
      expect(second.storeCartCount, 1);
      expect(second.storeCart.first.title, 'Fjallraven Backpack');
      expect(second.expenses.first.title, 'Обед');
      expect(second.balance, balance);
    });

    test('theme is read before the first frame', () async {
      SharedPreferences.setMockInitialValues({LocalStorage.darkModeKey: false});
      final prefs = await SharedPreferences.getInstance();
      // The constructor already knows the theme, before runApp().
      final s = AppState(clock: clock, storage: LocalStorage(prefs));
      expect(s.isDark, isFalse);
    });

    test('broken JSON on disk → empty cart, no crash', () async {
      SharedPreferences.setMockInitialValues({
        LocalStorage.storeCartKey: '{oops',
      });
      final prefs = await SharedPreferences.getInstance();
      expect(LocalStorage(prefs).loadStoreCart(), isEmpty);
    });

    test('Expense JSON round trip', () {
      final e = Expense(
        id: 7,
        title: 'Кофе',
        amount: 700,
        category: Category.cafe,
        at: clock(),
      );
      final back = Expense.fromJson(e.toJson());
      expect(back.title, 'Кофе');
      expect(back.category, Category.cafe);
      expect(back.at, clock());
    });

    testWidgets('light theme from disk is used on the very first frame', (
      t,
    ) async {
      SharedPreferences.setMockInitialValues({LocalStorage.darkModeKey: false});
      final prefs = await SharedPreferences.getInstance();
      final s = AppState(
        clock: clock,
        autoProgress: false,
        storage: LocalStorage(prefs),
      );
      await t.pumpWidget(StipaSuperApp(state: s, api: fakeApi()));
      final app = t.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.light);
    });
  });

  group('Secure session storage', () {
    test('login is saved, logout removes it', () async {
      final session = SessionStorage();
      final s = AppState(clock: clock, autoProgress: false, session: session);
      s.login(Role.vendor, mail: 'cafe@narxoz.kz');
      await Future<void>.delayed(Duration.zero);

      final saved = await SessionStorage().load();
      expect(saved?.role, Role.vendor);
      expect(saved?.email, 'cafe@narxoz.kz');

      s.logout();
      await Future<void>.delayed(Duration.zero);
      expect(await SessionStorage().load(), isNull);
    });
  });

  group('Zero RenderFlex overflow', () {
    final screens = <String, Widget Function(AppState)>{
      'Вход': (_) => const LoginScreen(),
      'Сегодня (хаб)': (_) => const StudentShell(),
      'Новый расход': (_) => const AddExpenseScreen(),
      'Обзор': (_) => const OverviewScreen(),
      'Стипендия': (_) => const StipendScreen(),
      'Учёба': (_) => const Scaffold(body: StudyScreen()),
      'Спорт': (_) => const SportScreen(),
      'Магазин': (_) => const Scaffold(body: ShopScreen()),
      'Кафетерий': (_) => const CafeteriaScreen(),
      'Оплата': (_) => const CheckoutScreen(),
      'Мерч': (_) => MerchProductScreen(item: AppState.merchCatalog[0]),
      'Профиль': (_) => const Scaffold(body: ProfileScreen()),
      'Уведомления': (_) => const NotificationsScreen(),
      'Кафе (продавец)': (_) => const VendorScreen(),
      'Админ': (_) => const AdminScreen(),
      'Перенос пары': (s) => MoveClassScreen(item: s.todayClasses[2]),
      'Онлайн-магазин': (_) => const StoreScreen(),
      'Товар': (_) => ProductDetailScreen(product: sampleProduct()),
      'Корзина': (_) => const StoreCartScreen(),
    };

    for (final size in phoneSizes.entries) {
      for (final screen in screens.entries) {
        testWidgets('${screen.key} on ${size.key}', (t) async {
          setSize(t, size.value);
          final s = AppState(clock: clock, autoProgress: false)
            ..login(Role.student);
          s.addToCart(AppState.menu[0]);
          s.addToStoreCart(sampleProduct());
          await pumpScreen(t, screen.value(s), state: s);
          // An overflow is reported as an exception; the test fails on it.
          expect(t.takeException(), isNull);
        });
      }
    }
  });
}
