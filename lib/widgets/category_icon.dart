import 'package:flutter/material.dart';
import '../data/models/category.dart';

class CategoryIcon extends StatelessWidget {
  final Category category;
  final double size;
  final double iconSize;

  const CategoryIcon({
    super.key,
    required this.category,
    this.size = 44,
    this.iconSize = 22,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: category.color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(size / 3),
      ),
      child: Icon(
        category.icon,
        color: category.color,
        size: iconSize,
      ),
    );
  }
}
