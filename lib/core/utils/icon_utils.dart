import 'package:flutter/material.dart';

IconData getIconData(String iconName) {
  switch (iconName) {
    case 'shopping_cart':
      return Icons.shopping_cart;
    case 'directions_bus':
      return Icons.directions_bus;
    case 'sports_esports':
      return Icons.sports_esports;
    case 'fastfood':
      return Icons.fastfood;
    case 'movie':
      return Icons.movie;
    case 'attach_money':
      return Icons.attach_money;
    case 'school':
      return Icons.school;
    case 'reorder':
      return Icons.extension;
    case 'restaurant':
      return Icons.restaurant;
    case 'work':
      return Icons.work;
    case 'home':
      return Icons.home;
    case 'health':
      return Icons.health_and_safety;
    case 'shopping_bag':
      return Icons.shopping_bag;
    case 'travel':
      return Icons.card_travel;
    default:
      return Icons.category;
  }
}
