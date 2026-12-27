import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'press_scale.dart';

/// Tappable search bar for the home screen. Opens the real search experience.
class AppSearchField extends StatelessWidget {
  const AppSearchField({
    super.key,
    required this.onTap,
    this.hint = 'Search for products, brands and more',
    this.trailing,
  });

  final VoidCallback onTap;
  final String hint;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return PressScale(
      onTap: onTap,
      scale: 0.99,
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: palette.border),
          boxShadow: AppColors.softShadow(Theme.of(context).brightness),
        ),
        child: Row(
          children: [
            const Icon(Icons.search_rounded,
                size: 21, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                hint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: palette.textHint,
                ),
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}
