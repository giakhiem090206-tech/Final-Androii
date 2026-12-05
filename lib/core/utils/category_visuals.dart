import 'package:flutter/material.dart';

/// Central icon & color resolver for expense/income categories across Home,
/// Transactions, QuickAdd, SmartCategoryChip, Budgets, Categories, and Reports.
class CategoryVisuals {
  CategoryVisuals._();

  static const List<MapEntry<String, IconData>> selectableIcons = [
    MapEntry('restaurant', Icons.restaurant_rounded),
    MapEntry('directions_car', Icons.directions_car_rounded),
    MapEntry('shopping_bag', Icons.shopping_bag_rounded),
    MapEntry('receipt_long', Icons.receipt_long_rounded),
    MapEntry('sports_esports', Icons.sports_esports_rounded),
    MapEntry('medical_services', Icons.medical_services_rounded),
    MapEntry('school', Icons.school_rounded),
    MapEntry('payments', Icons.payments_rounded),
    MapEntry('card_giftcard', Icons.card_giftcard_rounded),
    MapEntry('attach_money', Icons.attach_money_rounded),
    MapEntry('home', Icons.home_rounded),
    MapEntry('coffee', Icons.local_cafe_rounded),
    MapEntry('flight', Icons.flight_takeoff_rounded),
    MapEntry('pets', Icons.pets_rounded),
    MapEntry('fitness_center', Icons.fitness_center_rounded),
    MapEntry('savings', Icons.savings_rounded),
    MapEntry('account_balance', Icons.account_balance_rounded),
    MapEntry('work', Icons.work_rounded),
  ];

  static const List<String> selectableColors = [
    '#FF5722',
    '#2196F3',
    '#9C27B0',
    '#FF9800',
    '#E91E63',
    '#4CAF50',
    '#00BCD4',
    '#8BC34A',
    '#3F51B5',
    '#795548',
    '#009688',
    '#607D8B',
  ];

  static IconData iconFor(String? iconName, {String? categoryId}) {
    final key = (iconName ?? '').trim().toLowerCase();
    final idKey = (categoryId ?? '').trim().toLowerCase();

    for (final candidate in [key, idKey]) {
      switch (candidate) {
        case 'restaurant':
        case 'fastfood':
        case 'food':
        case 'dining':
          return Icons.restaurant_rounded;
        case 'coffee':
        case 'cafe':
          return Icons.local_cafe_rounded;
        case 'directions_car':
        case 'transport':
        case 'transportation':
          return Icons.directions_car_rounded;
        case 'shopping_bag':
        case 'shopping_cart':
        case 'shopping':
          return Icons.shopping_bag_rounded;
        case 'receipt_long':
        case 'receipt':
        case 'bills':
        case 'utilities':
          return Icons.receipt_long_rounded;
        case 'sports_esports':
        case 'movie':
        case 'entertainment':
          return Icons.sports_esports_rounded;
        case 'medical_services':
        case 'health':
          return Icons.medical_services_rounded;
        case 'school':
        case 'education':
          return Icons.school_rounded;
        case 'payments':
        case 'salary':
        case 'work':
          return Icons.payments_rounded;
        case 'card_giftcard':
        case 'bonus':
          return Icons.card_giftcard_rounded;
        case 'attach_money':
        case 'other_income':
        case 'income':
          return Icons.attach_money_rounded;
        case 'debt':
        case 'account_balance':
        case 'loan':
          return Icons.account_balance_rounded;
        case 'home':
        case 'housing':
          return Icons.home_rounded;
        case 'flight':
        case 'travel':
          return Icons.flight_takeoff_rounded;
        case 'pets':
          return Icons.pets_rounded;
        case 'fitness_center':
        case 'fitness':
          return Icons.fitness_center_rounded;
        case 'savings':
          return Icons.savings_rounded;
      }
    }
    return Icons.wallet_rounded;
  }

  static Color colorFor(String? hexColor, {String? categoryId}) {
    if (hexColor != null && hexColor.trim().isNotEmpty) {
      try {
        final clean = hexColor.replaceAll('#', '').trim();
        if (clean.length == 6) {
          return Color(int.parse('FF$clean', radix: 16));
        }
        if (clean.length == 8) {
          return Color(int.parse(clean, radix: 16));
        }
      } catch (_) {}
    }

    switch ((categoryId ?? '').trim().toLowerCase()) {
      case 'food':
        return const Color(0xFFFF5722);
      case 'transport':
        return const Color(0xFF2196F3);
      case 'shopping':
        return const Color(0xFF9C27B0);
      case 'bills':
        return const Color(0xFFFF9800);
      case 'entertainment':
        return const Color(0xFFE91E63);
      case 'health':
        return const Color(0xFF4CAF50);
      case 'education':
        return const Color(0xFF00BCD4);
      case 'salary':
        return const Color(0xFF8BC34A);
      case 'bonus':
        return const Color(0xFFAFB42B);
      case 'other_income':
        return const Color(0xFF3F51B5);
      case 'debt':
        return const Color(0xFF795548);
      default:
        return const Color(0xFF607D8B);
    }
  }
}
