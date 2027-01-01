import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/locale_controller.dart';

/// Reusable premium language selector for Settings / Profile screens.
/// Switching language updates GetX immediately and persists the choice.
class LanguageSelector extends StatelessWidget {
  const LanguageSelector({
    super.key,
    this.showSubtitle = true,
    this.margin,
  });

  final bool showSubtitle;
  final EdgeInsetsGeometry? margin;

  static LocaleController get _controller {
    if (Get.isRegistered<LocaleController>()) {
      return Get.find<LocaleController>();
    }
    return Get.put<LocaleController>(LocaleController(), permanent: true);
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: Obx(() {
        final current = controller.languageCode.value;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.language_rounded, color: scheme.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'app_language'.tr,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                    ),
                    if (showSubtitle)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          'language_subtitle'.tr,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _option(context, 'hi', 'हिन्दी', current == 'hi', controller),
                    _option(context, 'en', 'English', current == 'en', controller),
                  ],
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _option(
    BuildContext context,
    String code,
    String label,
    bool selected,
    LocaleController controller,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected ? scheme.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => controller.changeLanguage(code),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

/// Adds the locale configuration to GetMaterialApp.
mixin LocalizedAppMixin<T extends StatefulWidget> on State<T> {
  // Kept as a documentation marker for app-level integration.
}
