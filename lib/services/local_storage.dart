import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_models.dart';
import '../models/product.dart';

/// Everything the app keeps on the phone's disk (SharedPreferences).
/// It survives "kill the app and open it again".
///
/// Lists are stored as one JSON string: `jsonEncode` to save,
/// `jsonDecode` to load.
class LocalStorage {
  static const darkModeKey = 'is_dark_mode';
  static const storeCartKey = 'store_cart';
  static const expensesKey = 'expenses';
  static const balanceKey = 'balance';

  final SharedPreferences prefs;
  LocalStorage(this.prefs);

  // ------------------------------------------------------------- theme
  /// Dark is the default look of Stipa.
  bool loadDarkMode() => prefs.getBool(darkModeKey) ?? true;

  Future<void> saveDarkMode(bool isDark) => prefs.setBool(darkModeKey, isDark);

  // -------------------------------------------------- online store cart
  List<Product> loadStoreCart() {
    final text = prefs.getString(storeCartKey);
    if (text == null) return [];
    try {
      final list = jsonDecode(text) as List;
      return list
          .map((item) => Product.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return []; // broken data on disk: start with an empty cart
    }
  }

  Future<void> saveStoreCart(List<Product> cart) {
    final text = jsonEncode(cart.map((p) => p.toJson()).toList());
    return prefs.setString(storeCartKey, text);
  }

  // ----------------------------------------------- expenses and balance
  /// null = nothing saved yet (first launch), so the app uses demo data.
  List<Expense>? loadExpenses() {
    final text = prefs.getString(expensesKey);
    if (text == null) return null;
    try {
      final list = jsonDecode(text) as List;
      return list
          .map((item) => Expense.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return null;
    }
  }

  int? loadBalance() => prefs.getInt(balanceKey);

  Future<void> saveMoney(List<Expense> expenses, int balance) {
    final text = jsonEncode(expenses.map((e) => e.toJson()).toList());
    return Future.wait([
      prefs.setString(expensesKey, text),
      prefs.setInt(balanceKey, balance),
    ]);
  }
}
