// lib/utils/style_options.dart
//
// Shared "picker" data for anything the user customizes visually:
// category icons/colors and account (wallet) icons/colors.
// Keeping these as fixed key->IconData maps (rather than letting the user
// pick arbitrary IconData) keeps icon tree-shaking safe and keeps the
// picker UI to a manageable, good-looking grid.

import 'package:flutter/material.dart';

class AppPalette {
  static const List<Color> colors = [
    Color(0xFFFF6B6B),
    Color(0xFF4ECDC4),
    Color(0xFF45B7D1),
    Color(0xFF96CEB4),
    Color(0xFFFFCC02),
    Color(0xFFFF9F43),
    Color(0xFF6C63FF),
    Color(0xFFA29BFE),
    Color(0xFF00B894),
    Color(0xFF0984E3),
    Color(0xFFE17055),
    Color(0xFF6C5CE7),
    Color(0xFFD63031),
    Color(0xFF00CEC9),
    Color(0xFFFD79A8),
    Color(0xFFB2BEC3),
  ];
}

class CategoryIcons {
  static const Map<String, IconData> options = {
    'restaurant': Icons.restaurant_rounded,
    'fastfood': Icons.fastfood_rounded,
    'coffee': Icons.local_cafe_rounded,
    'car': Icons.directions_car_rounded,
    'bus': Icons.directions_bus_rounded,
    'fuel': Icons.local_gas_station_rounded,
    'bag': Icons.shopping_bag_rounded,
    'cart': Icons.shopping_cart_rounded,
    'heart': Icons.favorite_rounded,
    'medical': Icons.medical_services_rounded,
    'movie': Icons.movie_rounded,
    'game': Icons.sports_esports_rounded,
    'music': Icons.music_note_rounded,
    'receipt': Icons.receipt_long_rounded,
    'bolt': Icons.bolt_rounded,
    'water': Icons.water_drop_rounded,
    'school': Icons.school_rounded,
    'book': Icons.menu_book_rounded,
    'flight': Icons.flight_rounded,
    'hotel': Icons.hotel_rounded,
    'home': Icons.home_rounded,
    'gift': Icons.card_giftcard_rounded,
    'pet': Icons.pets_rounded,
    'phone': Icons.phone_iphone_rounded,
    'fitness': Icons.fitness_center_rounded,
    'baby': Icons.child_care_rounded,
    'work': Icons.work_rounded,
    'money': Icons.payments_rounded,
    'growth': Icons.trending_up_rounded,
    'more': Icons.category_rounded,
  };

  static IconData byKey(String key) => options[key] ?? Icons.category_rounded;
}

class AccountIcons {
  static const Map<String, IconData> options = {
    'wallet': Icons.account_balance_wallet_rounded,
    'cash': Icons.payments_rounded,
    'card': Icons.credit_card_rounded,
    'bank': Icons.account_balance_rounded,
    'savings': Icons.savings_rounded,
    'business': Icons.business_center_rounded,
    'digital': Icons.qr_code_2_rounded,
    'coin': Icons.paid_rounded,
    'gift': Icons.card_giftcard_rounded,
    'safe': Icons.lock_rounded,
  };

  static IconData byKey(String key) => options[key] ?? Icons.account_balance_wallet_rounded;
}

/// Display version of a category colour: less saturated and never very light
/// or dark, so it doesn't compete with the orange used for buttons.
Color softCategoryColor(int value) {
  final hsl = HSLColor.fromColor(Color(value));
  return hsl
      .withSaturation(hsl.saturation.clamp(0.0, 0.42).toDouble())
      .withLightness(hsl.lightness.clamp(0.42, 0.62).toDouble())
      .toColor();
}
