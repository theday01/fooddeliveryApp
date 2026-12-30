import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'icon_mapper.dart';

/// Shows a clear SVG icon for each food category so users can recognise
/// categories at a glance. Falls back to the Material icon when no SVG asset
/// matches the category.
class CategoryIcon extends StatelessWidget {
  const CategoryIcon({
    super.key,
    required this.iconName,
    this.categoryName = '',
    this.size = 22,
    this.color,
  });

  final String iconName;
  final String categoryName;
  final double size;
  final Color? color;

  static const Map<String, String> _byIcon = {
    'lunch_dining': 'lunch_dining',
    'local_pizza': 'local_pizza',
    'outdoor_grill': 'outdoor_grill',
    'soup_kitchen': 'soup_kitchen',
    'ramen_dining': 'ramen_dining',
    'bakery_dining': 'bakery_dining',
    'eco': 'eco',
    'cake': 'cake',
    'local_cafe': 'local_cafe',
  };

  static const Map<String, String> _byArabicName = {
    'برجر': 'lunch_dining',
    'بيتزا': 'local_pizza',
    'مشاوي': 'outdoor_grill',
    'أطباق مغربية': 'soup_kitchen',
    'سوشي وآسيوي': 'ramen_dining',
    'شاورما وسندويش': 'bakery_dining',
    'سلطات وصحية': 'eco',
    'حلويات': 'cake',
    'مشروبات': 'local_cafe',
  };

  String? get _asset {
    final byIcon = _byIcon[iconName];
    if (byIcon != null) return byIcon;
    return _byArabicName[categoryName.trim()];
  }

  @override
  Widget build(BuildContext context) {
    final asset = _asset;
    if (asset == null) {
      return Icon(mapCategoryIcon(iconName), size: size, color: color);
    }
    final tint = color;
    return SvgPicture.asset(
      'assets/icons/categories/$asset.svg',
      package: 'yalla_eat_core',
      width: size,
      height: size,
      colorFilter:
          tint == null ? null : ColorFilter.mode(tint, BlendMode.srcIn),
    );
  }
}
