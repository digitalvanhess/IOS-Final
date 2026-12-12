import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'providers/app_state.dart';
import 'screens/product_detail.dart';
import 'services/deep_links.dart';
import 'services/local_storage.dart';
import 'services/session_storage.dart';

/// Entry point of Stipa.
///
/// Order matters:
/// 1. `ensureInitialized()` — plugins (disk, Keychain) need the engine.
/// 2. Read the disk BEFORE `runApp()`: theme, cart, expenses and the saved
///    login. So the very first frame is already in the saved theme, with no
///    light → dark flash, and a logged-in user skips the login screen.
/// 3. `runApp()`.
/// 4. Start listening for deep links (narxoz://store/product/5).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final session = SessionStorage();
  final state = AppState(storage: LocalStorage(prefs), session: session);

  final saved = await session.load();
  if (saved != null) state.login(saved.role, mail: saved.email);

  runApp(StipaSuperApp(state: state));

  DeepLinks.listen(openProductFromLink);
}

/// Opens the product screen for a deep link.
void openProductFromLink(int productId) {
  final navigator = navigatorKey.currentState;
  if (navigator == null) {
    // The app is still starting: try again after the first frame.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => openProductFromLink(productId),
    );
    return;
  }
  navigator.push(
    MaterialPageRoute(builder: (_) => ProductLinkScreen(productId: productId)),
  );
}
