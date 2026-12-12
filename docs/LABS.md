# Lab works 7–13 (iOS course)

These labs live in [`lib/labs/`](../lib/labs). Run them as a separate app:

```bash
flutter run -t lib/labs/main_labs.dart
```

Their tests are in [`test/labs/`](../test/labs). The final app (Stipa super-app) is described in the [README](../README.md).

## Requirements checklist

### Milestone 1 (Weeks 5–7)

| Requirement | Where |
|---|---|
| Feed screen with `Column`, `Row`, `Card` | [`today_screen.dart`](../lib/labs/screens/today_screen.dart), [`expense_tile.dart`](../lib/labs/widgets/expense_tile.dart) |
| Detail screen with a `Stack` overlay banner | `_Banner` in [`expense_detail_screen.dart`](../lib/labs/screens/expense_detail_screen.dart) |
| Tags | `Wrap` of [`TagChip`](../lib/labs/widgets/tag_chip.dart) on the detail screen |
| Responsive layout | `LayoutBuilder` in the Today and Detail screens, `Expanded` in rows, `FittedBox` for large amounts |
| `StatefulWidget` + `setState()` | favorite star ([`favorite_button.dart`](../lib/labs/widgets/favorite_button.dart)), keypad and categories ([`add_expense_screen.dart`](../lib/labs/screens/add_expense_screen.dart)), week/month toggle ([`overview_screen.dart`](../lib/labs/screens/overview_screen.dart)), switches in Profile, "Все / Свернуть" in the feed |
| Clean folder structure | see below |
| Zero RenderFlex overflows | checked by widget tests on iPhone SE, iPhone 15 and iPad sizes ([`test/app_test.dart`](../test/labs/app_test.dart)) |

### Lab #7: Navigation & Tabs

| Requirement | Where |
|---|---|
| Root screen with `BottomNavigationBar` (Feed, Favorites, Profile) | [`root_screen.dart`](../lib/labs/screens/root_screen.dart): Сегодня, Обзор, ➕, Избранное, Профиль |
| Feed with items: image, title, price, date | `ExpenseTile`: photo, title, "Сегодня · Еда", amount |
| `Navigator.push` with the full object | `_openDetail(Expense)` passes the whole `Expense` (title, description, image, amount, category…) to `ExpenseDetailScreen` |
| `Navigator.pop` from the AppBar **and** an in-body button | back arrow in the AppBar and the **"К тратам"** button |
| State is kept after going back | tabs live in an `IndexedStack`; favorites and expenses live in `RootScreen` |
| Bonus: data back from a screen | `AddExpenseScreen` pops with the new `Expense`, detail pops with `true` on delete |

### Lab #8: Dynamic Lists, Grids & Touch Gestures

Screen **«Все траты»** ([`history_screen.dart`](../lib/labs/screens/history_screen.dart)), opened by the receipt icon in the top bar of «Сегодня».

| Requirement | Where |
|---|---|
| `ListView.separated` with thin dividers | `_buildList()`: `Divider(height: 1, thickness: 0.5)` between [`ExpenseListRow`](../lib/labs/widgets/expense_list_row.dart)s (avatar, title, category tag, star, price) |
| 2-column `GridView.builder`, `childAspectRatio: 0.72` | `_buildGrid()` with [`ExpenseGridCard`](../lib/labs/widgets/expense_grid_card.dart): photo in `Expanded`, fixed text lines, so no overflow |
| List / Grid toggle | AppBar `IconButton` («Сеткой» / «Списком») |
| Pull-to-refresh | `RefreshIndicator` → `_refresh()`: `await Future.delayed(1500 ms)`, then `_items.insert(0, MockData.randomExpense())` in `setState` |
| Swipe-to-delete | `Dismissible(key: ValueKey(expense.id), direction: endToStart)` with a red background and `Icons.delete` |
| UNDO | floating `SnackBar` with «ОТМЕНИТЬ», `_items.insert(index, expense)` puts it back at its original index |
| Empty state | «Catalog is Empty» with an icon and a **Reset Catalog** button that restores the seed data |
| Tests | list/grid without overflow on 3 sizes, swipe + undo, refresh, empty state ([`test/app_test.dart`](../test/labs/app_test.dart)) |

### Lab #9: Multi-Screen Global Cart with Live Badge (provider)

Screen **«Покупки»** ([`catalog_screen.dart`](../lib/labs/screens/catalog_screen.dart)), opened by the shopping bag icon in the top bar of «Сегодня», and **«Корзина»** ([`cart_screen.dart`](../lib/labs/screens/cart_screen.dart)).

| Requirement | Where |
|---|---|
| `provider` package | `pubspec.yaml` — the only new dependency |
| `CartProvider extends ChangeNotifier` | [`cart_provider.dart`](../lib/labs/providers/cart_provider.dart): `items`, `add` / `remove` / `toggle` / `clear`, `isInCart`, `count`, `totalPrice` |
| `ChangeNotifierProvider` above `MaterialApp` | [`labs_app.dart`](../lib/labs/labs_app.dart), so every pushed route reads the same cart |
| Catalog of 6 items with a «В корзину» switch | `MockData.plannedPurchases` (planned student purchases in ₸), each row uses `context.select((c) => c.isInCart(item))` |
| Live badge in the AppBar | [`CartBadgeButton`](../lib/labs/widgets/cart_badge_button.dart): `context.select((c) => c.count)` + `ScaleTransition` pop when the count changes |
| Cart: list, delete with «Отменить», total in ₸ | `context.watch<CartProvider>()`; UNDO puts the item back at its old index |
| «Очистить всё» with confirmation | `AlertDialog` (Отмена / Очистить) |
| Empty state | «Корзина пуста» with a «К покупкам» button |
| Delete in the cart updates the catalog | no local state on the catalog: switches and badge come from the provider |
| Tests | both screens without overflow on 3 sizes; badge, total, delete + undo, clear all and sync back to the catalog ([`test/app_test.dart`](../test/labs/app_test.dart)) |

### Lab #10: Cloud Product Explorer & Detail Carousel (REST API)

Screen **«Онлайн-магазин»** ([`products_screen.dart`](../lib/labs/screens/products_screen.dart)), opened by the storefront icon in the AppBar of «Покупки», and **«Товар»** ([`product_detail_screen.dart`](../lib/labs/screens/product_detail_screen.dart)). Data: `GET https://fakestoreapi.com/products`.

| Requirement | Where |
|---|---|
| `http: ^1.2.0` | `pubspec.yaml`; `INTERNET` permission in the Android manifest for release builds |
| Model `Product` (`id`, `title`, `price`, `description`, `category`, `imageUrl`, `rating`, `reviewCount`) | [`product.dart`](../lib/labs/models/product.dart) |
| `Product.fromJson` with null-safe fallbacks and numeric safety | every number read as `num` then `.toDouble()` / `.toInt()` (`"price": 22` does not crash), `?? fallback` for missing fields |
| Async fetch, 10 s timeout, `try-catch`, status codes | [`product_api.dart`](../lib/labs/services/product_api.dart): `.timeout(10 s)`, `200` → list, `404` / `5xx` / no network / timeout / bad JSON → `ProductApiException` with a Russian message |
| 3 UI states | `enum LoadState { loading, success, error }` + `switch` in `build`: spinner → `ListView.separated` (thumbnail, title, stars, price) → «Нет связи с магазином» with **Повторить** |
| Pull-to-refresh | `RefreshIndicator`; on failure the old list stays and a SnackBar explains why |
| Hero transition | `Hero(tag: 'product_image_${product.id}')` on the thumbnail and on carousel page 0 |
| Carousel with counter and dots | `PageView.builder` + «1 / 3» pill + `AnimatedContainer` dots (active one stretches into a lime pill) |
| Description, category badge, sticky «В корзину» | the button adds the product to the **LW9 global cart** (`CartProvider`), the AppBar badge updates live, then turns into «В корзине · открыть» |
| Share sheet with deep link | `showModalBottomSheet` with `narxoz://store/product/{id}` and **Копировать ссылку** (`Clipboard.setData`) |
| Prices | API prices are USD. Stipa works in ₸, so the main price is converted with a fixed demo rate `Product.usdToKzt = 520` and the original `$` price is shown next to it; the cart total stays in ₸ |
| Tests | `fromJson` int/double/null, 404/500/offline errors, loading → list → detail on 3 sizes, error → Повторить, pull-to-refresh, carousel swipe, add to cart, copy link ([`test/products_test.dart`](../test/labs/products_test.dart)), all with `MockClient`, no real network |

### Lab #11: Offline Notes & Settings Vault (SharedPreferences + JSON)

Screen **«Заметки»** ([`vault_screen.dart`](../lib/labs/screens/vault_screen.dart)), opened from **Профиль → Заметки и настройки**. Everything on it survives a force-quit.

| Requirement | Where |
|---|---|
| `shared_preferences: ^2.2.2` | `pubspec.yaml` |
| Load before `runApp()` | [`labs_app.dart`](../lib/labs/labs_app.dart): `WidgetsFlutterBinding.ensureInitialized()` → `await SharedPreferences.getInstance()` → `getBool('app_theme_dark_mode') ?? false`, `getString('user_display_name') ?? 'Guest User'` → `runApp(...)` |
| Dark mode switch, no flicker | `SwitchListTile` → `SettingsProvider.setDarkMode` → `setBool('app_theme_dark_mode', v)`. `MaterialApp` gets `theme` / `darkTheme` and `themeMode` from `SettingsProvider`, so the whole app switches. Neutral colors live in the `AppPalette` theme extension (`context.palette.card`), so every screen repaints. The value is in memory before `runApp()`, so the first frame is already in the saved theme |
| Username with «Сохранить» | `TextField` + button → `setString('user_display_name', name)`; header «Привет, {name}» with `'Guest User'` fallback; an empty name removes the key. The Профиль tab shows the same name |
| `NoteItem(id, title, dateText, isCompleted)` | [`note_item.dart`](../lib/labs/models/note_item.dart): `toJson()`, `factory NoteItem.fromJson(...)` with null-safe fallbacks |
| List ↔ one JSON string | [`notes_storage.dart`](../lib/labs/services/notes_storage.dart): `jsonEncode(notes.map((n) => n.toJson()).toList())` → `setString('saved_notes_list', ...)`; `jsonDecode` → `fromJson` on load, corrupted data → empty list |
| Add / toggle / delete synced to disk | `_addNote` (`insert(0, …)`, prepend), `_toggleNote` (checkbox or tap), `_deleteNote` (with «Отменить»), each followed by `NotesStorage.save` |
| Cold restart | add 2 notes, switch dark mode, save a name, swipe the app away, reopen → Профиль shows the name, «Заметки» opens dark with both notes and their checkboxes |
| Tests | JSON round trip and fallbacks, corrupted JSON, both themes on 3 sizes, simulated force-quit + relaunch, dark on the very first frame, delete + undo on disk, empty name → Guest User ([`test/vault_test.dart`](../test/labs/vault_test.dart)) |

### Lab #12: Advanced State Management with BLoC & Cubit

Screens **«Вход»** ([`login_screen.dart`](../lib/labs/lw12/screens/login_screen.dart)), **«Магазин»** ([`shop_catalog_screen.dart`](../lib/labs/lw12/screens/shop_catalog_screen.dart)) and **«Корзина»** ([`shop_cart_screen.dart`](../lib/labs/lw12/screens/shop_cart_screen.dart)), opened from **Профиль → Магазин с входом**. Everything lives in [`lib/lw12/`](../lib/labs/lw12), separate from the LW9 `CartProvider`, which keeps working as before.

| Requirement | Where |
|---|---|
| `flutter_bloc: ^8.1.3`, `equatable: ^2.0.5` | `pubspec.yaml` |
| `AuthCubit` with `AuthInitial`, `AuthLoading`, `AuthSuccess(username, email)`, `AuthError(message)` | [`auth_cubit.dart`](../lib/labs/lw12/bloc/auth/auth_cubit.dart), [`auth_state.dart`](../lib/labs/lw12/bloc/auth/auth_state.dart): `sealed class AuthState extends Equatable`, `props` overrides, `const` constructors |
| `login(email, password)` | `emit(AuthLoading())` → `Future.delayed(2 s)` → `AuthSuccess` for `student@narxoz.kz / 123456`, otherwise `AuthError` (empty fields, bad email, short password, wrong credentials); double taps during loading are ignored, `isClosed` check after the delay |
| `BlocConsumer<AuthCubit, AuthState>` | **listener** (with `listenWhen`): red floating `SnackBar` on `AuthError`, `pushReplacement` to the catalog on `AuthSuccess`. **builder**: fields disabled and the button replaced by `CircularProgressIndicator` during `AuthLoading` |
| `CartBloc` with `AddProductEvent(Product)`, `RemoveProductEvent(productId)`, `ClearCartEvent()` | [`cart_bloc.dart`](../lib/labs/lw12/bloc/cart/cart_bloc.dart), [`cart_event.dart`](../lib/labs/lw12/bloc/cart/cart_event.dart): one `on<Event>` handler per event, each emits a new state |
| `CartState(items, totalPrice, count)` | [`cart_state.dart`](../lib/labs/lw12/bloc/cart/cart_state.dart): `CartState.fromItems` derives total and count, `List.unmodifiable`, `CartItem(product, quantity)` |
| Catalog with «Добавить» | 6 offline student products in ₸ ([`shop_catalog.dart`](../lib/labs/lw12/data/shop_catalog.dart)); «в корзине: N» under each button via `BlocSelector` |
| Live AppBar badge | [`CartBadgeAction`](../lib/labs/lw12/widgets/cart_badge_action.dart): `BlocBuilder<CartBloc, CartState>` with `buildWhen: count changed` + Material `Badge`, on both the catalog and the cart route |
| Cart screen | lines with quantity and line total, 🗑 → `RemoveProductEvent`, «Итого», «Очистить всё» → `ClearCartEvent`, empty state |
| Providers | `MultiBlocProvider` above `MaterialApp` in [`labs_app.dart`](../lib/labs/labs_app.dart), so the three routes share one `AuthCubit` and one `CartBloc` |
| Tests | Cubit transitions for valid and every invalid input, Equatable equality, ignored double tap, every `CartBloc` event, immutability, SnackBar color/behavior + spinner, full login → catalog → cart flow with badge sync on 3 sizes, back navigation and logout ([`test/lw12_test.dart`](../test/labs/lw12_test.dart)) |

### Lab #13: Multimedia & Device Hardware (camera, gallery, GPS)

Screen **«📸 Narxoz Photo Journal»** ([`photo_diary_screen.dart`](../lib/labs/lw13/screens/photo_diary_screen.dart)), opened from **Профиль → Фотодневник**. Code in [`lib/lw13/`](../lib/labs/lw13).

| Requirement | Where |
|---|---|
| Android permissions | [`AndroidManifest.xml`](../android/app/src/main/AndroidManifest.xml): `CAMERA`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `READ_MEDIA_IMAGES` (+ `READ_EXTERNAL_STORAGE` up to API 32, camera feature not required) |
| iOS usage descriptions | [`Info.plist`](../ios/Runner/Info.plist): `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`, `NSLocationWhenInUseUsageDescription`. permission_handler (Swift Package Manager) turns on its camera code from the same plist key |
| GPS off guard | `isLocationServiceEnabled()` first → dialog «GPS выключен» → **Включить GPS** calls `Geolocator.openLocationSettings()` |
| Camera + gallery | two buttons (Камера / Галерея) and a modal bottom sheet on the preview tap; `ImageSource.camera` / `ImageSource.gallery` ([`media_service.dart`](../lib/labs/lw13/services/media_service.dart)) |
| Compression | `pickImage(imageQuality: 80, maxWidth: 1080)`; the file is copied from the picker cache into the app documents folder, so it survives restarts |
| Camera runtime permission | `Permission.camera.request()` (permission_handler): denied → SnackBar, permanently denied → dialog → `openAppSettings()`. The gallery uses the system photo picker, which needs no permission |
| Preview | `ClipRRect(BorderRadius.circular(20))` + `Image.file(File(path))` ([`diary_photo.dart`](../lib/labs/lw13/widgets/diary_photo.dart)), camera icon placeholder when empty, broken-image icon if the file is gone |
| Location permission | `Geolocator.checkPermission()` → `requestPermission()` only if denied; `denied` → SnackBar, `deniedForever` → dialog → `Geolocator.openAppSettings()` ([`location_service.dart`](../lib/labs/lw13/services/location_service.dart)) |
| GPS fix | after every photo automatically and on **Определить GPS-координаты**; `CircularProgressIndicator` «Ищем спутники GPS…» while locking; `getCurrentPosition(locationSettings: LocationSettings(accuracy: LocationAccuracy.high, timeLimit: 20 s))` (`desiredAccuracy` is deprecated in geolocator 14) |
| Display | latitude / longitude (6 decimals), accuracy `± 12.4 м`, altitude, timestamp `2026-11-24 14:30:15` |
| Diary feed | caption field + **Сохранить в дневник** → list with thumbnail, caption, `43.2389° N, 76.8897° E`, time; swipe to delete with undo. Saved offline as JSON in SharedPreferences ([`diary_storage.dart`](../lib/labs/lw13/services/diary_storage.dart)) |
| No crashes | every hardware call returns a sealed result (`LocationFix / LocationServicesDisabled / LocationPermissionDenied / LocationPermissionDeniedForever / LocationFailure`, `MediaPicked / MediaCancelled / MediaPermissionDenied / MediaFailure`) and the screen `switch`es over it |
| Tests | JSON round trip, corrupted data, formatting, camera → auto GPS spinner → save → disk, gallery via the bottom sheet, cancel, GPS off dialog, denied / denied forever, camera denied, swipe + undo, both themes on 3 sizes, entry from Профиль ([`test/lw13_test.dart`](../test/labs/lw13_test.dart)); camera and GPS are fakes behind interfaces |

**Defense notes.**
- *Why `NSCameraUsageDescription` is mandatory on iOS.* iOS shows this text in the system permission prompt. If an app touches the camera without the key, iOS terminates it immediately (privacy crash), and App Store review rejects builds that use the camera without a clear reason.
- *"Don't ask again" on Android.* The system stops showing the dialog: `requestPermission()` returns at once with `deniedForever` / `permanentlyDenied` and no UI. The app can only explain why it needs the permission and send the user to the app settings (`openAppSettings()`), which is what the dialogs here do.

