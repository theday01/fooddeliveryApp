import 'package:flutter/material.dart';

IconData mapCategoryIcon(String iconName) {
  switch (iconName) {
    case 'lunch_dining':
      return Icons.lunch_dining_rounded;
    case 'local_pizza':
      return Icons.local_pizza_rounded;
    case 'outdoor_grill':
      return Icons.outdoor_grill_rounded;
    case 'soup_kitchen':
      return Icons.soup_kitchen_rounded;
    case 'ramen_dining':
      return Icons.ramen_dining_rounded;
    case 'bakery_dining':
      return Icons.bakery_dining_rounded;
    case 'eco':
      return Icons.eco_rounded;
    case 'cake':
      return Icons.cake_rounded;
    case 'local_cafe':
      return Icons.local_cafe_rounded;
    default:
      return Icons.restaurant_rounded;
  }
}
