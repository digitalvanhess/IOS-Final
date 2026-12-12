import 'package:flutter/material.dart';

import '../theme/stipa_theme.dart';

enum Role { guest, student, vendor, admin }

enum Category { food, groceries, cafe, transport, fun, other }

extension CategoryX on Category {
  String get label => switch (this) {
    Category.food => 'Еда',
    Category.groceries => 'Продукты',
    Category.cafe => 'Кафе',
    Category.transport => 'Транспорт',
    Category.fun => 'Досуг',
    Category.other => 'Другое',
  };

  IconData get icon => switch (this) {
    Category.food => Icons.restaurant_rounded,
    Category.groceries => Icons.shopping_cart_outlined,
    Category.cafe => Icons.local_cafe_outlined,
    Category.transport => Icons.directions_bus_outlined,
    Category.fun => Icons.confirmation_number_outlined,
    Category.other => Icons.more_horiz_rounded,
  };

  Color color(StipaColors c) => switch (this) {
    Category.food => c.catFood,
    Category.groceries => c.catGroceries,
    Category.cafe => c.catCafe,
    Category.transport => c.catTransport,
    Category.fun => c.catFun,
    Category.other => c.catOther,
  };

  /// Monthly budget per category (screen "Бюджеты по категориям").
  int get monthlyBudget => switch (this) {
    Category.food => 12000,
    Category.groceries => 9000,
    Category.cafe => 5000,
    Category.transport => 4000,
    Category.fun => 6000,
    Category.other => 4000,
  };
}

class Expense {
  final int id;
  final String title;
  final int amount;
  final Category category;
  final DateTime at;

  const Expense({
    required this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.at,
  });

  /// Expense → JSON, so the list can be saved with `jsonEncode`.
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'amount': amount,
    'category': category.name,
    'at': at.toIso8601String(),
  };

  /// JSON → Expense with safe fallbacks.
  factory Expense.fromJson(Map<String, dynamic> json) => Expense(
    id: (json['id'] as num?)?.toInt() ?? 0,
    title: json['title'] as String? ?? '',
    amount: (json['amount'] as num?)?.toInt() ?? 0,
    category: Category.values.asNameMap()[json['category']] ?? Category.other,
    at: DateTime.tryParse(json['at'] as String? ?? '') ?? DateTime.now(),
  );
}

class MenuItem {
  final String id;
  final String title;
  final String meta;
  final int price;
  final String section; // Комбо / Горячее / Напитки
  final IconData icon;
  final bool inStock;

  const MenuItem(
    this.id,
    this.title,
    this.meta,
    this.price,
    this.section,
    this.icon, {
    this.inStock = true,
  });
}

class MerchItem {
  final String id;
  final String title;
  final String meta;
  final int price;
  final IconData icon;
  final List<String> sizes;
  final int stock;

  const MerchItem(
    this.id,
    this.title,
    this.meta,
    this.price,
    this.icon,
    this.sizes,
    this.stock,
  );
}

enum OrderStatus { accepted, cooking, ready, issued }

extension OrderStatusX on OrderStatus {
  String get label => switch (this) {
    OrderStatus.accepted => 'Принят',
    OrderStatus.cooking => 'Готовится',
    OrderStatus.ready => 'Готов — забери на кассе №2',
    OrderStatus.issued => 'Выдан',
  };
  int get step => switch (this) {
    OrderStatus.accepted => 0,
    OrderStatus.cooking => 1,
    OrderStatus.ready => 2,
    OrderStatus.issued => 2,
  };
}

class Order {
  final int number;
  final List<(MenuItem, int)> lines;
  final int total;
  final DateTime pickupAt;
  final bool afterClass;
  OrderStatus status;

  Order({
    required this.number,
    required this.lines,
    required this.total,
    required this.pickupAt,
    required this.afterClass,
    this.status = OrderStatus.accepted,
  });

  String get summary => lines.map((l) => '${l.$1.title} × ${l.$2}').join(' · ');
}

enum ClassState { done, now, upcoming, changed }

class ClassItem {
  final String id;
  final String title;
  final String teacher;
  DateTime start;
  DateTime end;
  String room;
  String? changeNote;
  final bool online;

  ClassItem({
    required this.id,
    required this.title,
    required this.teacher,
    required this.start,
    required this.end,
    required this.room,
    this.changeNote,
    this.online = false,
  });

  ClassState stateAt(DateTime now) {
    if (now.isAfter(end)) return ClassState.done;
    if (!now.isBefore(start)) return ClassState.now;
    if (changeNote != null) return ClassState.changed;
    return ClassState.upcoming;
  }
}

class SportSlot {
  final String id;
  final String title;
  final String place;
  final DateTime start;
  final DateTime end;
  final int capacity;
  int taken;
  bool booked;
  bool waiting;

  SportSlot({
    required this.id,
    required this.title,
    required this.place,
    required this.start,
    required this.end,
    required this.capacity,
    required this.taken,
    this.booked = false,
    this.waiting = false,
  });

  int get left => capacity - taken;
  bool get full => left <= 0 && !booked;
}

enum NoteKind { money, study, food, sport }

class AppNotification {
  final String title;
  final String body;
  final DateTime at;
  final NoteKind kind;
  bool read;

  AppNotification(
    this.title,
    this.body,
    this.at,
    this.kind, {
    this.read = false,
  });
}

class Income {
  final String title;
  final int amount;
  final DateTime at;
  const Income(this.title, this.amount, this.at);
}
