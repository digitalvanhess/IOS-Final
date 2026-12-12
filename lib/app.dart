import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'models/app_models.dart';
import 'providers/app_state.dart';
import 'screens/login.dart';
import 'screens/shell.dart';
import 'screens/staff.dart';
import 'services/product_api.dart';
import 'theme/stipa_theme.dart';

/// Lets code outside the widget tree (the deep link listener) open screens.
final navigatorKey = GlobalKey<NavigatorState>();

/// Stipa: the root widget.
///
/// The providers sit ABOVE MaterialApp, so every screen and every pushed
/// route can reach the same [AppState] and [ProductApi].
class StipaSuperApp extends StatelessWidget {
  final AppState state;
  final ProductApi api;

  StipaSuperApp({super.key, AppState? state, ProductApi? api})
    : state = state ?? AppState(),
      api = api ?? ProductApi();

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>.value(value: state),
        Provider<ProductApi>.value(value: api),
      ],
      // Selector rebuilds MaterialApp only when the theme or the role
      // changes, not on every change in AppState.
      child: Selector<AppState, (bool, Role)>(
        selector: (_, s) => (s.isDark, s.role),
        builder: (_, v, _) => MaterialApp(
          title: 'Stipa',
          navigatorKey: navigatorKey,
          debugShowCheckedModeBanner: false,
          theme: buildStipaTheme(StipaColors.light, Brightness.light),
          darkTheme: buildStipaTheme(StipaColors.dark, Brightness.dark),
          themeMode: v.$1 ? ThemeMode.dark : ThemeMode.light,
          // The first screen depends on who is logged in.
          home: switch (v.$2) {
            Role.guest => const LoginScreen(),
            Role.student => const StudentShell(),
            Role.vendor => const VendorScreen(),
            Role.admin => const AdminScreen(),
          },
        ),
      ),
    );
  }
}
