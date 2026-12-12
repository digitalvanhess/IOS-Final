# Stipa · student super-app

> Flutter final project for the iOS Development course (Narxoz University).

**Stipa** helps a student make the stipend last until the next payment and
puts campus life in one app. The main screen answers one question:
**"How much can I spend today?"** The money left for the period is divided
by the days until the stipend, and every expense updates the limit at once.

Around that sit the campus services: the class schedule, sport sign-ups,
cafeteria pre-orders, university merch and an online store. Everything paid
in the app becomes an expense, so the daily limit always tells the truth.

Design: [Figma file](https://www.figma.com/design/44LZ72awoqjPIbBBQ4QCl1)
(pages 02_DESIGNER_VERSION, 05_FINAL_PROTOTYPE). Colors, spacing and text
styles in [`stipa_theme.dart`](lib/theme/stipa_theme.dart) are copied from
the Figma tokens.

A detailed walkthrough in Russian for the defense:
[docs/DEFENSE_RU.md](docs/DEFENSE_RU.md).

## Run it

Requirements: Flutter 3.38 or newer (stable channel), Xcode for the iOS
Simulator or Android Studio for an emulator.

```bash
git clone https://github.com/digitalvanhess/IOS-Final.git
cd IOS-Final
flutter pub get
open -a Simulator          # or start an Android emulator
flutter run                # the final app (lib/main.dart)
```

Log in with the filled-in demo account `ivan@narxoz.kz` / `stipa2026` and
pick a role with one of the buttons: student, cafeteria staff or admin.

Checks:

```bash
flutter analyze
flutter test               # 200+ tests, no real network needed
```

Try the deep link on a running simulator or emulator:

```bash
xcrun simctl openurl booted "narxoz://store/product/1"                          # iOS
adb shell am start -a android.intent.action.VIEW -d "narxoz://store/product/1"  # Android
```

## Final rubric → where it is in the code

### 1. Architecture & code cleanliness

| Requirement | Where |
|---|---|
| Folders `models/`, `providers/`, `screens/`, `widgets/` | [`lib/`](lib): plus `services/` (network, disk), `theme/`, `utils/` |
| Clean Dart, null safety, `const` | `flutter analyze` has no errors or warnings; `const` constructors on every widget that allows it |
| Public repo, 10+ commits, README | this file, the full git history since October |

### 2. UI/UX, responsiveness & flow

| Requirement | Where |
|---|---|
| 3+ connected screens with `Navigator` | Login → hub with 4 tabs → 15+ pushed screens (`Navigator.push`, `pop`, `pushReplacement`, `popUntil`) |
| Zero RenderFlex overflow | checked by tests on 5 sizes (iPhone SE 1st gen, iPhone SE, iPhone 15, iPad, phone in landscape) for all 19 screens: [`test/final_test.dart`](test/final_test.dart) |
| Hero, PageView carousel, pull-to-refresh | [`store.dart`](lib/screens/store.dart): `RefreshIndicator`, `Hero` on the photo; [`product_detail.dart`](lib/screens/product_detail.dart): the same `Hero` tag, `PageView.builder` with a «1 / 3» counter and dots |

### 3. Global state management

| Requirement | Where |
|---|---|
| Centralized store with Provider (`ChangeNotifier`) | [`app_state.dart`](lib/providers/app_state.dart): `AppState extends ChangeNotifier`, provided above `MaterialApp` in [`app.dart`](lib/app.dart) |
| Multi-screen sync with a badge | add a product on «Товар» → the counter updates on the product screen, the store list, the cart and the «Магазин» tab: [`cart_badge.dart`](lib/widgets/cart_badge.dart), [`shell.dart`](lib/screens/shell.dart) |
| `context.watch` in build, `context.read` in handlers | e.g. [`product_detail.dart`](lib/screens/product_detail.dart): `watch` for the button state, `read` in `onTap`; `context.select` for the badges |

### 4. Networking & REST API

| Requirement | Where |
|---|---|
| Live HTTP calls to a real REST API | [`product_api.dart`](lib/services/product_api.dart): `http` GET `https://fakestoreapi.com/products` and `/products/{id}`, 10 s timeout, status codes |
| Type-safe `Product.fromJson` with `(json['price'] as num).toDouble()` | [`product.dart`](lib/models/product.dart) |
| 3 UI states: loading → success → error with retry | `enum LoadState` + `switch` in [`store.dart`](lib/screens/store.dart): spinner, list, «Нет связи с магазином» + **Повторить** |

### 5. Local storage & offline persistence

| Requirement | Where |
|---|---|
| Dark/light theme loaded before `runApp()` | [`main.dart`](lib/main.dart): `await SharedPreferences.getInstance()` → `AppState` reads the theme → `runApp()` |
| Cart / expenses cached with `jsonEncode` | [`local_storage.dart`](lib/services/local_storage.dart): store cart and expenses as JSON strings in SharedPreferences |
| Kill & restart | theme, cart, expenses and balance come back after a force-quit; the login too (see bonus) |

### Bonus

| Feature | Where |
|---|---|
| `flutter_secure_storage` (Keychain / KeyStore) | [`session_storage.dart`](lib/services/session_storage.dart): the login is saved when «Запомнить меня» is on, so the app opens without the login screen |
| Deep link `narxoz://store/product/{id}` | [`deep_links.dart`](lib/services/deep_links.dart) (`app_links`), intent filter in [`AndroidManifest.xml`](android/app/src/main/AndroidManifest.xml), `CFBundleURLTypes` in [`Info.plist`](ios/Runner/Info.plist); the share sheet on «Товар» shows the link |
| Real-time search with debounce | [`store.dart`](lib/screens/store.dart): `Timer` of 400 ms, restarted on every key press |
| App icon and splash | `flutter_launcher_icons` + `flutter_native_splash`, configs at the end of [`pubspec.yaml`](pubspec.yaml), sources in [`assets/icon/`](assets/icon) |

## Project structure

```
lib/
├── main.dart                 # Start: read disk and login → runApp → deep links
├── app.dart                  # Providers + MaterialApp, first screen by role
├── models/
│   ├── app_models.dart       # Expense (+ JSON), menu, merch, classes, sport, roles
│   └── product.dart          # Store product + fromJson / toJson
├── providers/
│   └── app_state.dart        # AppState (ChangeNotifier): the one global store
├── services/
│   ├── product_api.dart      # HTTP to fakestoreapi.com, errors in Russian
│   ├── local_storage.dart    # SharedPreferences: theme, cart, expenses (JSON)
│   ├── session_storage.dart  # flutter_secure_storage: saved login
│   └── deep_links.dart       # narxoz://store/product/{id}
├── screens/
│   ├── login.dart            # Login with validation, 3 roles
│   ├── shell.dart            # Bottom tabs + «Сегодня» hub
│   ├── money.dart            # New expense, overview, stipend
│   ├── study.dart            # Schedule, sport sign-up
│   ├── shop.dart             # Cafeteria, checkout, order status, merch
│   ├── store.dart            # Online store: API list, search, refresh
│   ├── product_detail.dart   # Product: Hero, carousel, share, add to cart
│   ├── store_cart.dart       # Store cart: delete + undo, total, pay
│   ├── profile.dart          # Profile, theme, notifications, log out
│   └── staff.dart            # Vendor queue, admin: move a class
├── widgets/
│   ├── ui.dart               # Design-system components from Figma
│   ├── cart_badge.dart       # Cart button with a live counter
│   └── product_image.dart    # Network photo with loading / error
├── theme/stipa_theme.dart    # Figma tokens: colors, spacing, text styles
├── utils/format.dart         # ₸ formatting, Russian dates and plurals
└── labs/                     # Lab works 7–13, a separate app (docs/LABS.md)
test/
├── final_test.dart           # Final rubric tests
├── superapp_test.dart        # Budget logic and main flows
└── labs/                     # Lab tests
```

## Lab works

Labs 7–13 (navigation, lists and grids, provider cart, REST API, SharedPreferences,
BLoC/Cubit, camera and GPS) are kept as a separate app in `lib/labs/`:
`flutter run -t lib/labs/main_labs.dart`. Details: [docs/LABS.md](docs/LABS.md).
