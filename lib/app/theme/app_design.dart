import 'package:flutter/material.dart';

/// Premium design tokens shared by every mobile screen.
///
/// Screens and widgets should read spacing, radius, motion and breakpoint
/// values from here instead of using loose numbers.
class AppSpacing {
  const AppSpacing._();

  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 40;
  static const double huge = 56;

  static const page = EdgeInsets.symmetric(horizontal: md);
  static const card = EdgeInsets.all(md);
  static const section = EdgeInsets.fromLTRB(md, xl, md, sm);
}

class AppRadius {
  const AppRadius._();

  static const double xs = 8;
  static const double sm = 12;
  static const double md = 14;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double pill = 999;

  static const field = BorderRadius.all(Radius.circular(md));
  static const button = BorderRadius.all(Radius.circular(md));
  static const card = BorderRadius.all(Radius.circular(xl));
  static const sheet = BorderRadius.vertical(top: Radius.circular(xxl));
  static const dialog = BorderRadius.all(Radius.circular(xxl));
}

class AppDurations {
  const AppDurations._();

  static const fast = Duration(milliseconds: 120);
  static const normal = Duration(milliseconds: 220);
  static const slow = Duration(milliseconds: 340);
  static const page = Duration(milliseconds: 260);

  static const curve = Curves.easeOutCubic;
}

class AppBreakpoints {
  const AppBreakpoints._();

  /// Width at and above which the app uses the tablet rail layout.
  static const double tablet = 820;

  /// Width at and above which the Flutter Web site is shown.
  static const double web = 600;

  /// Width at and above which desktop web chrome is used.
  static const double desktop = 1024;
}

/// Elevation softened for both light and dark surfaces.
class AppShadows {
  const AppShadows._();

  static List<BoxShadow> card(Brightness brightness) => [
        BoxShadow(
          color: brightness == Brightness.dark
              ? Colors.black.withValues(alpha: 0.38)
              : const Color(0xFF0F172A).withValues(alpha: 0.05),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ];

  static List<BoxShadow> floating(Brightness brightness) => [
        BoxShadow(
          color: brightness == Brightness.dark
              ? Colors.black.withValues(alpha: 0.50)
              : const Color(0xFF0F172A).withValues(alpha: 0.10),
          blurRadius: 26,
          offset: const Offset(0, 10),
        ),
      ];
}
