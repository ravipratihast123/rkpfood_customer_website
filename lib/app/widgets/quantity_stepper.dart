import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 1,
    this.max = 99,
    this.compact = false,
    this.enabled = true,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;
  final bool compact;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final size = compact ? 30.0 : 38.0;
    final canDecrement = enabled && value > min;
    final canIncrement = enabled && value < max;

    Widget button(IconData icon, bool active, VoidCallback onTap) {
      return SizedBox(
        width: size,
        height: size,
        child: Material(
          color: palette.surfaceAlt,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(compact ? 8 : 10),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: active
                ? () {
                    HapticFeedback.selectionClick();
                    onTap();
                  }
                : null,
            child: Icon(
              icon,
              size: compact ? 15 : 18,
              color: active ? palette.textPrimary : palette.textHint,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: EdgeInsets.all(compact ? 3 : 4),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(compact ? 12 : 14),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(
            Icons.remove_rounded,
            canDecrement,
            () => onChanged(value - 1),
          ),
          SizedBox(
            width: compact ? 30 : 38,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: compact ? 13 : 15,
                fontWeight: FontWeight.w700,
                color: palette.textPrimary,
              ),
            ),
          ),
          button(
            Icons.add_rounded,
            canIncrement,
            () => onChanged(value + 1),
          ),
        ],
      ),
    );
  }
}
