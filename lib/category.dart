import 'package:flutter/material.dart';

class Category {
  final int id;
  final String name;
  final String color; // Hex string, e.g. '#2196F3'
  final String icon; // Icon name key, e.g. 'work'
  final int tasksCount;

  Category({
    required this.id,
    required this.name,
    required this.color,
    required this.icon,
    this.tasksCount = 0,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['id'] as int,
      name: json['name'] as String? ?? 'Unnamed',
      color: json['color'] as String? ?? '#2196F3',
      icon: json['icon'] as String? ?? 'list',
      tasksCount: json['tasks_count'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'color': color,
      'icon': icon,
    };
  }

  // Helper to parse hex color string
  Color get colorValue {
    try {
      final hex = color.replaceAll('#', '');
      if (hex.length == 6) {
        return Color(int.parse('FF$hex', radix: 16));
      } else if (hex.length == 8) {
        return Color(int.parse(hex, radix: 16));
      }
    } catch (_) {}
    return Colors.blue;
  }

  // Helper to resolve icon from name key
  IconData get iconData {
    switch (icon.toLowerCase()) {
      case 'work':
        return Icons.work_outline_rounded;
      case 'personal':
        return Icons.person_outline_rounded;
      case 'shopping':
        return Icons.shopping_bag_outlined;
      case 'health':
        return Icons.favorite_border_rounded;
      case 'education':
        return Icons.school_outlined;
      case 'finance':
        return Icons.account_balance_wallet_outlined;
      case 'home':
        return Icons.home_outlined;
      case 'leisure':
        return Icons.sports_esports_outlined;
      case 'list':
      default:
        return Icons.list_alt_rounded;
    }
  }

  // Predefined options for category creation
  static const Map<String, IconData> availableIcons = {
    'work': Icons.work_outline_rounded,
    'personal': Icons.person_outline_rounded,
    'shopping': Icons.shopping_bag_outlined,
    'health': Icons.favorite_border_rounded,
    'education': Icons.school_outlined,
    'finance': Icons.account_balance_wallet_outlined,
    'home': Icons.home_outlined,
    'leisure': Icons.sports_esports_outlined,
    'list': Icons.list_alt_rounded,
  };

  static const List<String> availableColors = [
    '#2196F3', // Blue
    '#4CAF50', // Green
    '#FF9800', // Orange
    '#E91E63', // Pink
    '#9C27B0', // Purple
    '#F44336', // Red
    '#00BCD4', // Cyan
    '#795548', // Brown
    '#607D8B', // Blue Grey
  ];
}
