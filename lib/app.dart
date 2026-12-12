import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'models/app_models.dart';
import 'screens/login.dart';
import 'screens/shell.dart';
import 'screens/staff.dart';
import 'providers/app_state.dart';
import 'theme/stipa_theme.dart';

/// Stipa super-app: the coded version of the Figma file
/// (pages 02_DESIGNER_VERSION, 05_SCREENS, 06_PROTOTYPE_VARIABLES).
class StipaSuperApp extends StatelessWidget {
  final AppState? state;
  const StipaSuperApp({super.key, this.state});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppState>(
      create: (_) => state ?? AppState(),
      child: Selector<AppState, (bool, Role)>(
        selector: (_, s) => (s.isDark, s.role),
        builder: (_, v, _) => MaterialApp(
          title: 'Stipa',
          debugShowCheckedModeBanner: false,
          theme: buildStipaTheme(StipaColors.light, Brightness.light),
          darkTheme: buildStipaTheme(StipaColors.dark, Brightness.dark),
          themeMode: v.$1 ? ThemeMode.dark : ThemeMode.light,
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
