# Stipa: гайд к защите финального проекта

Этот файл объясняет весь проект простыми словами: что где лежит, как это работает,
как запускать и что отвечать на вопросы. Читай сверху вниз. Каждый раздел рубрики
разобран отдельно, с файлами и кусками кода.

---

## 1. Что за приложение (для питча)

**Stipa** — супер-приложение студента Narxoz. Главная идея: стипендии не хватает до
конца месяца, потому что сложно почувствовать, сколько «стоит» один кофе против всего
месяца. Stipa делит оставшиеся деньги на дни до стипендии и показывает одно число:
**«Сегодня можно потратить»**. Каждая трата сразу пересчитывает лимит.

Вокруг этого собраны сервисы кампуса: расписание пар, запись на спорт, заказ в
кафетерии к перемене, университетский мерч и онлайн-магазин. Всё, что оплачено в
приложении, становится расходом, поэтому лимит всегда честный.

Три роли: **студент** (основное приложение), **кафетерий** (очередь заказов),
**администратор** (перенос пар с уведомлением студентам).

### Сценарий демо на 3 минуты

1. **Запуск.** Видно иконку Stipa и сплэш (тёмный фон, логотип). Если в прошлый раз
   был вход с «Запомнить меня», приложение сразу открывает хаб, без экрана входа.
2. **Вход** (если нужен): почта `ivan@narxoz.kz`, пароль `stipa2026` уже заполнены,
   кнопка «Войти как студент». Можно показать ошибку: стереть `.kz` → «Неверный формат почты».
3. **Хаб «Сегодня»**: кольцо лимита, дни до стипендии, остаток. Нажать **+**, ввести
   1 500, выбрать «Еда», сохранить — кольцо пересчиталось.
4. **Онлайн-магазин** (карточка на хабе или вкладка «Магазин» → «Онлайн»):
   спиннер → список из интернета. Потянуть вниз — обновление. Ввести в поиск «ring» —
   список отфильтровался через ~0,4 с (debounce).
5. **Товар**: фото «перелетает» с анимацией Hero, листнуть карусель (1 / 3), нажать
   «В корзину» — бейдж в шапке стал 1. Вернуться назад: бейдж 1 и в списке, и на
   вкладке «Магазин» внизу. Это синхронизация через общий store.
6. **Поделиться**: кнопка share показывает ссылку `narxoz://store/product/1`.
7. **Корзина**: удалить товар → «Отменить» → вернулся. «Оплатить из стипендии» → покупка
   стала расходом, баланс уменьшился.
8. **Профиль**: переключить тему на светлую.
9. **Kill & Restart**: смахнуть приложение из списка запущенных, открыть снова →
   тема светлая, расходы и корзина на месте, вход не нужен.
10. **Ошибка сети**: включить авиарежим, открыть онлайн-магазин → «Нет связи с
    магазином» и кнопка «Повторить». Выключить авиарежим → «Повторить» → список.

---

## 2. Как запустить

```bash
flutter pub get
flutter run                       # финальное приложение (lib/main.dart)
flutter test                      # все тесты, интернет не нужен
flutter analyze                   # проверка кода
flutter run -t lib/labs/main_labs.dart   # старое приложение с лабами 7–13
```

Нужен Flutter 3.38 или новее (`flutter upgrade`), потому что пакет `app_links`
(deep links) требует свежий Flutter.

**Deep link на запущенном симуляторе / эмуляторе:**

```bash
xcrun simctl openurl booted "narxoz://store/product/1"                          # iOS
adb shell am start -a android.intent.action.VIEW -d "narxoz://store/product/1"  # Android
```

**Если поменяешь иконку или сплэш** (картинки в `assets/icon/`):

```bash
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

---

## 3. Карта папок: что за что отвечает

```
lib/
├── main.dart          ← точка входа: читаем диск и вход → runApp → deep links
├── app.dart           ← Provider'ы + MaterialApp, первый экран по роли
├── models/            ← данные: что такое «расход», «товар», «пара»…
├── providers/         ← AppState: один общий store всего приложения
├── services/          ← работа с внешним миром: интернет, диск, Keychain, ссылки
├── screens/           ← экраны
├── widgets/           ← переиспользуемые кусочки UI
├── theme/             ← цвета, отступы, шрифты из Figma
├── utils/             ← форматирование ₸, дат, склонений
└── labs/              ← лабораторные 7–13 (отдельное приложение, не мешает)
```

Правило простое: **экраны не ходят в интернет и на диск сами**. Экран вызывает
метод `AppState` или сервиса. `AppState` хранит данные и сообщает экранам об
изменениях. Сервисы делают грязную работу (HTTP, SharedPreferences, Keychain).

| Файл | За что отвечает |
|---|---|
| `main.dart` | Порядок старта приложения |
| `app.dart` | `MultiProvider` над `MaterialApp`, тема и выбор первого экрана |
| `models/app_models.dart` | `Expense` (+ `toJson`/`fromJson`), меню, мерч, пары, спорт, роли |
| `models/product.dart` | Товар из API, `fromJson` / `toJson`, цена в ₸, deep link |
| `providers/app_state.dart` | Все данные и действия: расходы, лимит, корзины, тема, вход |
| `services/product_api.dart` | HTTP-запросы к fakestoreapi.com и ошибки по-русски |
| `services/local_storage.dart` | SharedPreferences: тема, корзина, расходы (JSON) |
| `services/session_storage.dart` | flutter_secure_storage: сохранённый вход |
| `services/deep_links.dart` | Разбор ссылки `narxoz://store/product/5` |
| `screens/login.dart` | Вход, проверка почты и пароля, три роли |
| `screens/shell.dart` | Нижние вкладки + хаб «Сегодня» |
| `screens/money.dart` | Новый расход (клавиатура), обзор трат, стипендия |
| `screens/study.dart` | Расписание, запись на спорт |
| `screens/shop.dart` | Кафетерий, оплата, статус заказа, мерч, вход в онлайн-магазин |
| `screens/store.dart` | Онлайн-магазин: 3 состояния, поиск, pull-to-refresh |
| `screens/product_detail.dart` | Товар: Hero, карусель, поделиться, «В корзину»; экран для deep link |
| `screens/store_cart.dart` | Корзина: удалить + отменить, итого, оплатить |
| `screens/profile.dart` | Профиль, тема, уведомления, выход |
| `screens/staff.dart` | Кафетерий (продавец) и админ |
| `widgets/ui.dart` | Компоненты дизайн-системы из Figma: карточки, кнопки, бейджи… |
| `widgets/cart_badge.dart` | Кнопка корзины с живым счётчиком |
| `widgets/product_image.dart` | Фото из интернета со спиннером и запасной иконкой |

---

## 4. Как всё работает вместе (главная схема)

```
main()                                   ← 1 раз при старте
  ├─ SharedPreferences.getInstance()     ← открыли диск
  ├─ AppState(storage, session)          ← в конструкторе прочитали тему, корзину, расходы
  ├─ session.load()                      ← из Keychain: был ли вход
  ├─ runApp(StipaSuperApp(state))
  └─ DeepLinks.listen(...)

StipaSuperApp (app.dart)
  └─ MultiProvider(AppState, ProductApi)     ← над MaterialApp: виден всем экранам
       └─ MaterialApp(theme по isDark, home по role)

Экран:  context.watch<AppState>()  → перерисуется, когда AppState изменится
Кнопка: context.read<AppState>().addToStoreCart(p)
            └─ AppState: меняет список → сохраняет на диск → notifyListeners()
                   └─ все экраны, которые watch/select, перерисовываются
```

---

## 5. Разбор по рубрике

### 1) Architecture & Code Cleanliness — 15

**Папки (5).** `models/`, `providers/`, `screens/`, `widgets/` + `services/`, `theme/`,
`utils/`. Объяснение: «модели — это данные, провайдер — состояние, сервисы — внешний
мир, экраны — то, что видит пользователь, виджеты — повторяющиеся куски UI».

**Чистый код, null safety, const (5).**
- `flutter analyze` — без ошибок и предупреждений (есть только info о том, что
  `material.dart` помечен deprecated в новом Flutter; это не наша ошибка).
- Null safety: `String?` там, где значения может не быть, `??` для запасных значений,
  `if (!mounted) return;` после `await`.
- `const` у всех виджетов, которые не меняются: `const SizedBox(height: 8)`,
  `const StoreCartButton()`. Ответ на вопрос «зачем const»: Flutter создаёт такой
  виджет один раз и не пересоздаёт при перерисовке, это быстрее.

**GitHub, 10+ коммитов, README (5).** Репозиторий публичный, история с октября
(Milestone 1, лабы, супер-апп, финал). README описывает запуск и таблицу «критерий → файл».

### 2) UI/UX Design, Responsiveness & Flow — 20

**3+ экрана с Navigator (6).** Вход → хаб с вкладками → больше 15 экранов через
`Navigator.push`. Ещё есть `pop` (назад), `pushReplacement` (оплата → статус заказа,
чтобы «назад» не вёл обратно на оплату) и `popUntil` (вернуться на главный).

**Ноль RenderFlex overflow (8).** Overflow — это когда содержимое шире или выше места,
Flutter рисует жёлто-чёрные полосы. Как избегаем:
- `Expanded` / `Flexible` в `Row`, чтобы текст переносился, а не вылезал;
- `maxLines` + `TextOverflow.ellipsis` для длинных названий;
- `FittedBox(fit: BoxFit.scaleDown)` для сумм — на узком экране цифры чуть меньше;
- `ListView` вместо `Column`, где контента может быть больше экрана;
- в «Новом расходе» `LayoutBuilder`: если высоты мало (телефон боком), весь экран
  становится одним прокручиваемым списком (`money.dart`).

Доказательство: тест `Zero RenderFlex overflow` в `test/final_test.dart` открывает
**все 19 экранов на 5 размерах** (iPhone SE 1-го поколения 320×568, iPhone SE,
iPhone 15, iPad, телефон в альбомной ориентации). Любой overflow — это исключение,
и тест упал бы.

**Hero / PageView / Pull-to-Refresh (6)** — сделаны все три:
- **Hero**: в списке магазина фото обёрнуто в `Hero(tag: 'product-image-${id}')`, на
  экране товара первое фото карусели с тем же тегом. Flutter сам анимирует перелёт.
- **PageView**: `PageView.builder` в `product_detail.dart`, `onPageChanged` обновляет
  счётчик «1 / 3» и точки (`AnimatedContainer`, активная растягивается).
  API даёт одно фото на товар, поэтому три кадра: целиком, ближе, ещё ближе.
- **Pull-to-refresh**: `RefreshIndicator(onRefresh: _refresh)` в `store.dart`. Если
  обновить не удалось, старый список остаётся, а снизу SnackBar с причиной.

### 3) Global State Management — 20

**Централизованный store на Provider (8).** `lib/providers/app_state.dart`:

```dart
class AppState extends ChangeNotifier {
  List<Product> storeCart = [];

  void addToStoreCart(Product p) {
    if (isInStoreCart(p)) return;
    storeCart = [...storeCart, p];     // НОВЫЙ список, старый не трогаем
    storage?.saveStoreCart(storeCart); // на диск
    notifyListeners();                 // «эй, экраны, данные поменялись»
  }
}
```

В `app.dart` он положен **над** `MaterialApp`:

```dart
MultiProvider(
  providers: [
    ChangeNotifierProvider<AppState>.value(value: state),
    Provider<ProductApi>.value(value: api),
  ],
  child: ... MaterialApp(...),
)
```

Почему над `MaterialApp`: каждый `Navigator.push` создаёт новый маршрут внутри
`MaterialApp`. Если бы провайдер был ниже, новый экран его бы не увидел.

**Синхронизация экранов, бейдж (8).** Добавляешь товар на экране «Товар» — счётчик
сразу меняется:
- в шапке экрана товара (`StoreCartButton`),
- в шапке списка магазина (тот же виджет),
- в шапке корзины,
- на нижней вкладке «Магазин» (`Badge` в `shell.dart`),
- на карточке «Онлайн-магазин» на хабе («В корзине: 1»).

Ни у одного экрана нет своей копии корзины. Все читают `AppState.storeCart`, поэтому
расходиться нечему.

**watch vs read (4).** Главное правило:

| Где | Что | Почему |
|---|---|---|
| в `build()` | `context.watch<AppState>()` | экран должен перерисоваться при изменениях |
| в `onTap` / `onPressed` | `context.read<AppState>()` | просто вызвать метод, подписка не нужна |
| бейдж | `context.select<AppState, int>((s) => s.storeCartCount)` | перерисовка **только** когда меняется число |

Пример из `product_detail.dart`:

```dart
final inCart = context.watch<AppState>().isInStoreCart(product); // в build
...
onTap: () => context.read<AppState>().addToStoreCart(product),   // в кнопке
```

Если спросят «что будет, если в onTap написать watch»: Flutter выдаст ошибку, потому
что подписываться на изменения можно только во время `build`.

### 4) Networking & RESTful API — 20

**Живые HTTP-запросы к облачному API (6).** `lib/services/product_api.dart`:

```dart
final response = await client
    .get(Uri.parse('https://fakestoreapi.com/products'))
    .timeout(const Duration(seconds: 10));
```

Разбор ответа по коду статуса: `200` → разбираем JSON; `404` → «Не найдено»;
`500+` → «Ошибка сервера»; нет интернета (`SocketException`) → «Нет подключения
к интернету»; 10 секунд без ответа (`TimeoutException`) → «Сервер не ответил»;
сломанный JSON (`FormatException`) → «Сервер прислал неверные данные». Все ошибки
превращаются в одно `ProductApiException` с готовым русским текстом, экран просто
показывает `e.message`.

`client` можно подменить: в приложении это настоящий `http.Client`, в тестах
`MockClient`, поэтому тесты не зависят от интернета.

**Type-safe `Product.fromJson` (6).** `lib/models/product.dart`:

```dart
price: (json['price'] as num?)?.toDouble() ?? 0.0,
```

Почему именно так: API иногда шлёт `"price": 22` (int), иногда `"price": 22.5`
(double). `json['price'] as double` упадёт на int. `num` — общий родитель int и
double, `.toDouble()` работает для обоих. `?` и `?? 0.0` — если поля нет, не падаем,
а ставим запасное значение. Цена в API в долларах, мы переводим в тенге по
фиксированному курсу: `priceKzt = (price * 520).round()`.

**3 состояния UI (8).** `lib/screens/store.dart`:

```dart
enum LoadState { loading, success, error }

body: switch (_state) {
  LoadState.loading => _buildLoading(),  // спиннер «Загружаем товары…»
  LoadState.error   => _buildError(),    // «Нет связи с магазином» + Повторить
  LoadState.success => _buildList(),     // поиск + список
},
```

`_load()` ставит `loading`, ждёт API, потом `success` или `error`. Кнопка
«Повторить» просто вызывает `_load()` ещё раз. После каждого `await` проверяем
`if (!mounted) return;` — пользователь мог уйти с экрана, пока шёл запрос, и
`setState` на закрытом экране вызвал бы ошибку.

### 5) Local Storage & Offline Persistence — 15

**Тема загружается до `runApp()` (5).** `lib/main.dart`:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();          // 1
  final prefs = await SharedPreferences.getInstance(); // 2
  final state = AppState(storage: LocalStorage(prefs), session: session);
  ...
  runApp(StipaSuperApp(state: state));                 // 3
}
```

1. `ensureInitialized()` нужен, потому что SharedPreferences — плагин, он общается
   с iOS/Android через канал, а канал готов только после инициализации движка.
2. Ждём диск **до** `runApp`. В конструкторе `AppState` тема уже прочитана:
   `isDark = disk.loadDarkMode();`.
3. Первый же кадр рисуется в сохранённой теме. Если бы читали в `initState`, первый
   кадр был бы в теме по умолчанию, а потом «мигнул» бы.

**Кеш корзины / расходов через jsonEncode (6).** `lib/services/local_storage.dart`:

```dart
// сохранить: список → List<Map> → одна строка JSON
final text = jsonEncode(cart.map((p) => p.toJson()).toList());
prefs.setString('store_cart', text);

// загрузить: строка → List → Product.fromJson
final list = jsonDecode(text) as List;
return list.map((item) => Product.fromJson(item)).toList();
```

SharedPreferences умеет хранить только простые типы (bool, int, String…), поэтому
список объектов превращаем в строку JSON. Если на диске мусор, `try/catch` вернёт
пустую корзину, а не уронит приложение.

Что сохраняется: тема, корзина онлайн-магазина, все расходы и баланс. Сохранение
происходит внутри методов `AppState` (`toggleTheme`, `addToStoreCart`, `addExpense`…),
поэтому экраны об этом даже не знают.

**Kill & Restart (4).** Показать на защите: поменять тему, добавить расход и товар в
корзину → смахнуть приложение → открыть. Всё на месте. Тест «theme, cart and expenses
survive a restart» делает то же самое в коде: создаёт второй `AppState` с тем же диском.

### Бонусы (+10)

**flutter_secure_storage (+3).** `lib/services/session_storage.dart`. При входе с
галочкой «Запомнить меня» роль и почта пишутся в зашифрованное хранилище (на iOS это
Keychain, на Android — KeyStore). В `main()` до `runApp` читаем: если вход сохранён,
сразу открываем хаб. «Выйти» в профиле удаляет запись. Почему не SharedPreferences:
там данные лежат открытым текстом, а вход — чувствительные данные.

**Deep link `narxoz://store/product/id` (+3).**
- Android: `intent-filter` со схемой `narxoz` и хостом `store` в `AndroidManifest.xml`.
- iOS: `CFBundleURLTypes` со схемой `narxoz` в `Info.plist`.
- В обоих выключен встроенный deep linking Flutter (`flutter_deeplinking_enabled` /
  `FlutterDeepLinkingEnabled = false`), ссылки ловит пакет `app_links`.
- `services/deep_links.dart`: `productIdFromLink` разбирает ссылку
  (`narxoz://store/product/5` → 5), остальные ссылки игнорирует.
- `main.dart`: по ссылке открывается `ProductLinkScreen`, он грузит товар по id
  (`GET /products/5`) и показывает обычный экран товара.
- Работает и когда приложение было закрыто (первая ссылка), и когда открыто.

**Поиск с debounce (+2).** `store.dart`, `_onSearchChanged`:

```dart
_debounce?.cancel();                                  // отменить прошлый таймер
_debounce = Timer(const Duration(milliseconds: 400), () {
  setState(() => _query = text.trim().toLowerCase()); // фильтр один раз
});
```

Каждая буква перезапускает таймер, поэтому фильтр срабатывает только через 400 мс
после последнего нажатия, а не на каждую букву. В `dispose()` таймер отменяется.

**Иконка и сплэш (+2).** Пакеты `flutter_launcher_icons` и `flutter_native_splash`,
настройки в конце `pubspec.yaml`, картинки в `assets/icon/`. Команды из раздела 2
генерируют файлы для Android и iOS. Сплэш нативный: он виден, пока запускается
движок Flutter, ещё до первого кадра.

---

## 6. Как работает бюджет (если спросят про логику)

В `AppState`:
- `balance` — деньги, оставшиеся на период;
- `daysLeft` — дней до 25-го числа (день стипендии), минимум 1;
- `dailyLimit = (balance + потрачено сегодня) / daysLeft` — лимит на сегодня,
  посчитанный по деньгам на утро;
- `dailyLeft = dailyLimit − потрачено сегодня` — «Сегодня можно потратить»;
- если трата больше `dailyLeft`, экран «Новый расход» показывает предупреждение и
  считает, каким станет лимит на следующие дни (`upcomingLimitAfter`).

---

## 7. Вопросы, которые могут задать, и ответы

1. **Почему Provider, а не BLoC?** Для одного общего состояния Provider проще: меньше
   кода, понятный `notifyListeners`. BLoC у меня тоже есть в лабе 12 (`lib/labs/lw12/`),
   там события и состояния разделены — это лучше для больших команд и сложной логики.
2. **Что делает `notifyListeners()`?** Сообщает всем, кто подписан через
   `watch`/`select`, что данные поменялись. Они вызывают `build` заново.
   **Почему нельзя менять старый список на месте?** Если сделать `storeCart.add(p)`,
   старое и новое значение — это один и тот же объект. `context.select` сравнивает
   старое значение с новым через `==`, видит «тот же список» и не перерисовывает
   виджет. Кроме того, экран, который держит ссылку на старый список, увидит, как он
   меняется прямо во время `build`. Поэтому в `AppState` каждый раз создаётся новый
   список: `storeCart = [...storeCart, p]`, `expenses = [e, ...expenses]`,
   удаление — `where(...).toList()`, и только потом `notifyListeners()`.
3. **Чем `watch` отличается от `read`?** `watch` подписывается и перерисовывает
   виджет, используется в `build`. `read` берёт объект один раз без подписки, для
   кнопок.
4. **Зачем `context.select`?** Перерисовать виджет только когда меняется конкретное
   значение (число в корзине), а не при любом изменении `AppState`.
5. **Почему провайдер над `MaterialApp`?** Чтобы его видели все маршруты из
   `Navigator.push`.
6. **Что будет без интернета?** `http` бросит `SocketException` (в http 1.x это
   ошибка, которая одновременно `ClientException` и `SocketException`). В
   `product_api.dart` её ловит `on SocketException` и превращает в «Нет подключения
   к интернету». `store.dart` ловит `ProductApiException`, ставит
   `LoadState.error`, экран показывает «Повторить». Кнопка снова вызывает `_load()`:
   состояние → loading → новый запрос. Приложение не падает.
7. **Зачем `timeout`?** Без него при плохой сети запрос может висеть очень долго,
   а пользователь будет смотреть на спиннер.
8. **Зачем `as num` в fromJson?** См. раздел 4: int и double в JSON.
9. **Почему `if (!mounted) return;` после await?** Пока шёл запрос, экран могли
   закрыть. `setState` на закрытом экране — ошибка.
10. **Зачем `WidgetsFlutterBinding.ensureInitialized()`?** Плагины (диск, Keychain)
    работают через каналы платформы, их можно вызывать только после инициализации.
11. **Почему тема не мигает при запуске?** Читаем её до `runApp`, первый кадр уже в
    нужной теме.
12. **Как хранится список в SharedPreferences?** Как одна строка JSON:
    `jsonEncode` при сохранении, `jsonDecode` + `fromJson` при загрузке.
13. **Чем secure storage отличается от SharedPreferences?** Шифрование через
    Keychain/KeyStore. SharedPreferences — открытый файл.
14. **Как работает Hero?** Два виджета `Hero` с одинаковым `tag` на двух экранах.
    При переходе Flutter анимирует перелёт между их позициями и размерами.
15. **Что такое debounce?** Отложить действие, пока пользователь не перестанет
    печатать. Каждое новое нажатие сбрасывает таймер.
16. **Как избежали overflow?** `Expanded`/`Flexible`, `maxLines` + ellipsis,
    `FittedBox`, `ListView` вместо `Column`, `LayoutBuilder` для альбомной
    ориентации. Проверено тестами на 5 размерах.
17. **Что такое `const` и зачем?** Объект создаётся на этапе компиляции один раз,
    Flutter не пересоздаёт его при перерисовке.
18. **Как тестируешь сеть без интернета?** `ProductApi` принимает `http.Client`,
    в тестах передаю `MockClient`, который отдаёт заготовленный JSON или ошибку.
19. **Что будет, если на диске битый JSON?** `try/catch` в `LocalStorage` вернёт
    пустой список, приложение запустится как обычно.
20. **Как устроен deep link?** См. бонусы: intent-filter / CFBundleURLTypes →
    `app_links` → `productIdFromLink` → `ProductLinkScreen` грузит товар по id.

---

## 8. Чек-лист перед защитой

- [ ] `flutter upgrade`, потом `flutter pub get` — без ошибок.
- [ ] `flutter run` на iOS Simulator или Android-эмуляторе, приложение стартует.
- [ ] Интернет на ноутбуке есть (онлайн-магазин грузит реальное API).
- [ ] Перед демо удалить приложение с симулятора и поставить заново, чтобы показать
      экран входа и чистый старт. Потом войти с «Запомнить меня».
- [ ] Прогнать сценарий из раздела 1 один раз заранее.
- [ ] Проверить deep link командой из раздела 2.
- [ ] Открыть в редакторе `main.dart`, `app_state.dart`, `product_api.dart`,
      `product.dart`, `store.dart`, `local_storage.dart` — по ним чаще всего просят
      «покажи в коде».
