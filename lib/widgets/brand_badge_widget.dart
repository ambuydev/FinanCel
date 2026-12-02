import 'package:flutter/material.dart';
import '../core/utils/brand_badge_utils.dart';

class BrandBadgeWidget extends StatelessWidget {
  final String? brandName;
  final double size;
  final double? fontSize;
  final bool isCircular;

  const BrandBadgeWidget({
    super.key,
    required this.brandName,
    this.size = 36.0,
    this.fontSize,
    this.isCircular = true,
  });

  @override
  Widget build(BuildContext context) {
    final style = BrandBadgeUtils.getBrandStyle(brandName);
    final calculatedFontSize = fontSize ?? (size * 0.36).clamp(9.0, 14.0);

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: style.backgroundColor,
        shape: isCircular ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isCircular ? null : BorderRadius.circular(size * 0.25),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        style.label,
        style: TextStyle(
          color: style.textColor,
          fontSize: calculatedFontSize,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
