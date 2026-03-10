import 'package:flutter/material.dart';

class CategoryMeta {
  final String name;
  final IconData icon;
  final Color color;

  const CategoryMeta({required this.name, required this.icon, required this.color});
}

const List<CategoryMeta> defaultCategoryMeta = [
  CategoryMeta(name: 'Food', icon: Icons.restaurant, color: Color(0xFFFF7043)),
  CategoryMeta(name: 'Beverages', icon: Icons.local_cafe, color: Color(0xFFFFB74D)),
  CategoryMeta(name: 'Transportation', icon: Icons.directions_car, color: Color(0xFF64B5F6)),
  CategoryMeta(name: 'Shopping', icon: Icons.shopping_bag, color: Color(0xFFBA68C8)),
  CategoryMeta(name: 'Entertainment', icon: Icons.movie, color: Color(0xFFF06292)),
  CategoryMeta(name: 'Home', icon: Icons.home, color: Color(0xFF81C784)),
  CategoryMeta(name: 'Electronics', icon: Icons.devices, color: Color(0xFF90A4AE)),
  CategoryMeta(name: 'Medical', icon: Icons.local_hospital, color: Color(0xFF4DB6AC)),
  CategoryMeta(name: 'Other', icon: Icons.more_horiz, color: Color(0xFFBDBDBD)),
  CategoryMeta(name: 'Salary', icon: Icons.attach_money, color: Color(0xFF66BB6A)),
];

CategoryMeta? metaFor(String? name, {String? iconKey, String? colorHex}) {
  if (name == null) return null;
  // prefer explicit iconKey/colorHex if provided
  if (iconKey != null || colorHex != null) {
    final icon = _iconFromKey(iconKey);
    final color = colorHex != null ? _colorFromHex(colorHex) : Colors.grey;
    return CategoryMeta(name: name, icon: icon ?? Icons.label, color: color);
  }
  return defaultCategoryMeta.firstWhere((m) => m.name.toLowerCase() == name.toLowerCase(), orElse: () => CategoryMeta(name: name, icon: Icons.label, color: Colors.grey));
}

IconData? _iconFromKey(String? key) {
  if (key == null) return null;
  switch (key) {
    case 'restaurant':
      return Icons.restaurant;
    case 'local_cafe':
      return Icons.local_cafe;
    case 'directions_car':
      return Icons.directions_car;
    case 'shopping_bag':
      return Icons.shopping_bag;
    case 'movie':
      return Icons.movie;
    case 'home':
      return Icons.home;
    case 'devices':
      return Icons.devices;
    case 'local_hospital':
      return Icons.local_hospital;
    case 'more_horiz':
      return Icons.more_horiz;
    case 'attach_money':
      return Icons.attach_money;
    default:
      return null;
  }
}

Color _colorFromHex(String hex) {
  final cleaned = hex.replaceAll('#', '');
  final value = int.parse(cleaned, radix: 16);
  if (cleaned.length == 6) {
    return Color(0xFF000000 | value);
  } else {
    return Color(value);
  }
}

// Public helpers
IconData? iconFromKey(String? key) => _iconFromKey(key);
Color colorFromHex(String? hex) => hex == null ? Colors.grey : _colorFromHex(hex);
