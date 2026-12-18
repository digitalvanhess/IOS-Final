// Renders every screen of the super-app to PNG (for design review and the
// defense slides). Run: flutter test screenshots/shots_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:stipa/models/app_models.dart';
import 'package:stipa/models/product.dart';
import 'package:stipa/screens/login.dart';
import 'package:stipa/screens/money.dart';
import 'package:stipa/screens/product_detail.dart';
import 'package:stipa/screens/profile.dart';
import 'package:stipa/screens/shell.dart';
import 'package:stipa/screens/shop.dart';
import 'package:stipa/screens/staff.dart';
import 'package:stipa/screens/store_cart.dart';
import 'package:stipa/screens/study.dart';
import 'package:stipa/providers/app_state.dart';
import 'package:stipa/theme/stipa_theme.dart';

DateTime clock() => DateTime(2026, 12, 7, 12);

Future<void> _loadFonts() async {
  final manrope = FontLoader('Manrope')
    ..addFont(rootBundle.load('assets/fonts/Manrope-Variable.ttf'));
  await manrope.load();
  // A font with the ₸ sign: DejaVu on Linux, SF on macOS.
  final tenge = [
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
    '/System/Library/Fonts/SFNS.ttf',
  ].map(File.new).where((f) => f.existsSync()).firstOrNull;
  if (tenge != null) {
    final fb = FontLoader('TengeFallback')
      ..addFont(Future.value(ByteData.view(tenge.readAsBytesSync().buffer)));
    await fb.load();
  }
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    final f = File(
      '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (f.existsSync()) {
      final icons = FontLoader('MaterialIcons')
        ..addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer)));
      await icons.load();
    }
  }
}

Future<void> shot(
  WidgetTester t,
  String name,
  Widget screen, {
  AppState? state,
  bool dark = true,
  Future<void> Function(WidgetTester)? act,
}) async {
  final s =
      state ??
      (AppState(clock: clock, autoProgress: false)..login(Role.student));
  if (!dark) s.toggleTheme();
  t.view.physicalSize = const Size(1170, 2532);
  t.view.devicePixelRatio = 3;
  await t.pumpWidget(
    ChangeNotifierProvider<AppState>.value(
      value: s,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildStipaTheme(
          dark ? StipaColors.dark : StipaColors.light,
          dark ? Brightness.dark : Brightness.light,
        ),
        home: screen,
      ),
    ),
  );
  await t.pumpAndSettle();
  if (act != null) {
    await act(t);
    await t.pumpAndSettle();
  }
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$name.png'),
  );
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('01 login', (t) => shot(t, '01_login', const LoginScreen()));
  testWidgets('02 hub', (t) => shot(t, '02_hub', const StudentShell()));
  testWidgets(
    '03 hub light',
    (t) => shot(t, '03_hub_light', const StudentShell(), dark: false),
  );
  testWidgets(
    '04 add expense',
    (t) => shot(
      t,
      '04_add_expense',
      const AddExpenseScreen(),
      act: (t) async {
        await t.tap(find.byKey(const Key('key-1')));
        await t.tap(find.byKey(const Key('key-8')));
        await t.tap(find.byKey(const Key('key-0')));
        await t.tap(find.byKey(const Key('key-0')));
        await t.tap(find.byKey(const Key('cat-food')));
      },
    ),
  );
  testWidgets(
    '04b overspend',
    (t) => shot(
      t,
      '04b_overspend',
      const AddExpenseScreen(),
      act: (t) async {
        await t.tap(find.byKey(const Key('key-5')));
        await t.tap(find.byKey(const Key('key-000')));
        await t.tap(find.byKey(const Key('cat-cafe')));
      },
    ),
  );
  testWidgets(
    '05 overview',
    (t) => shot(t, '05_overview', const OverviewScreen()),
  );
  testWidgets(
    '06 stipend',
    (t) => shot(t, '06_stipend', const StipendScreen()),
  );
  testWidgets(
    '07 study',
    (t) => shot(t, '07_study', const Scaffold(body: StudyScreen())),
  );
  testWidgets('08 sport', (t) => shot(t, '08_sport', const SportScreen()));
  testWidgets(
    '09 shop',
    (t) => shot(t, '09_shop', const Scaffold(body: ShopScreen())),
  );
  testWidgets('10 menu with cart', (t) {
    final s = AppState(clock: clock, autoProgress: false)..login(Role.student);
    s.addToCart(AppState.menu[0]);
    s.addToCart(AppState.menu[0]);
    return shot(t, '10_menu', const CafeteriaScreen(), state: s);
  });
  testWidgets('11 checkout', (t) {
    final s = AppState(clock: clock, autoProgress: false)..login(Role.student);
    s.addToCart(AppState.menu[0]);
    s.addToCart(AppState.menu[5]);
    return shot(t, '11_checkout', const CheckoutScreen(), state: s);
  });
  testWidgets('12 order status', (t) {
    final s = AppState(clock: clock, autoProgress: false)..login(Role.student);
    s.addToCart(AppState.menu[0]);
    final o = s.placeOrder(afterClass: true);
    s.setOrderStatus(o, OrderStatus.cooking);
    return shot(t, '12_order', OrderStatusScreen(order: o), state: s);
  });
  testWidgets(
    '13 merch product',
    (t) => shot(
      t,
      '13_product',
      MerchProductScreen(item: AppState.merchCatalog[0]),
    ),
  );
  testWidgets(
    '14 profile',
    (t) => shot(t, '14_profile', const Scaffold(body: ProfileScreen())),
  );
  testWidgets(
    '15 notifications',
    (t) => shot(t, '15_notifications', const NotificationsScreen()),
  );
  testWidgets('16 vendor', (t) => shot(t, '16_vendor', const VendorScreen()));
  testWidgets('17 admin', (t) => shot(t, '17_admin', const AdminScreen()));
  testWidgets('18 move class', (t) {
    final s = AppState(clock: clock, autoProgress: false)..login(Role.admin);
    return shot(
      t,
      '18_move_class',
      MoveClassScreen(item: s.todayClasses[2]),
      state: s,
    );
  });
  testWidgets(
    '19 merch tab',
    (t) => shot(
      t,
      '19_merch',
      const Scaffold(body: ShopScreen()),
      act: (t) => t.tap(find.text('Мерч')),
    ),
  );
  testWidgets('20 checkout warning', (t) {
    final s = AppState(clock: clock, autoProgress: false)..login(Role.student);
    s.addToCart(AppState.menu[0]);
    s.addToCart(AppState.menu[0]);
    return shot(
      t,
      '20_warning',
      const CheckoutScreen(),
      state: s,
      act: (t) async {
        await t.ensureVisible(find.byKey(const Key('pay')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const Key('pay')));
      },
    );
  });

  final product = Product.fromJson({
    'id': 1,
    'title': 'Fjallraven Backpack, Fits 15 Laptops',
    'price': 109.95,
    'description':
        'Your perfect pack for everyday use and walks in the forest.',
    'category': "men's clothing",
    'image': '',
    'rating': {'rate': 3.9, 'count': 120},
  });
  testWidgets(
    '21 product',
    (t) => shot(t, '21_product', ProductDetailScreen(product: product)),
  );
  testWidgets('22 store cart', (t) {
    final s = AppState(clock: clock, autoProgress: false)..login(Role.student);
    s.addToStoreCart(product);
    return shot(t, '22_store_cart', const StoreCartScreen(), state: s);
  });
}
