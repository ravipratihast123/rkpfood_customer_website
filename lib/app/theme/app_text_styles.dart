import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTextStyles {
  static const heading1 = TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.textPrimary, height: 1.3);
  static const heading2 = TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.textPrimary, height: 1.3);
  static const heading3 = TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.textPrimary, height: 1.3);
  static const heading4 = TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary, height: 1.3);
  static const subtitle1 = TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: AppColors.textPrimary);
  static const subtitle2 = TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary);
  static const body1 = TextStyle(fontSize: 16, fontWeight: FontWeight.w400, color: AppColors.textPrimary);
  static const body2 = TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: AppColors.textPrimary);
  static const caption = TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.textSecondary);
  static const overline = TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: AppColors.textSecondary, letterSpacing: 1.2);
  static const button = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);
  static const price = TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.primary);
  static const priceSmall = TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.primary);
  static const strikethrough = TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: AppColors.textSecondary, decoration: TextDecoration.lineThrough);
  static const discountText = TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.discount);
}
