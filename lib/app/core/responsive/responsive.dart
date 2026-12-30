import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Screen size classes used by the Flutter Web website UI.
///
/// Mobile: 0-599, Tablet: 600-1023, Desktop: 1024-1439, Large desktop: 1440+.
enum DeviceType { mobile, tablet, desktop, largeDesktop }

class Responsive {
  const Responsive._();

  static const double mobileMax = 599;
  static const double tabletMin = 600;
  static const double desktopMin = 1024;
  static const double largeDesktopMin = 1440;

  static DeviceType of(double width) {
    if (width <= mobileMax) return DeviceType.mobile;
    if (width < desktopMin) return DeviceType.tablet;
    if (width < largeDesktopMin) return DeviceType.desktop;
    return DeviceType.largeDesktop;
  }

  static DeviceType deviceOf(BuildContext context) =>
      of(MediaQuery.sizeOf(context).width);

  static double widthOf(BuildContext context) =>
      MediaQuery.sizeOf(context).width;

  /// True when the web website layout must be used instead of the existing
  /// mobile UI. The mobile app (Android / iOS / desktop builds) always keeps
  /// its existing UI; only Flutter Web at tablet width or wider uses the
  /// website layout.
  static bool isWebLayout(BuildContext context) =>
      kIsWeb && widthOf(context) >= tabletMin;

  static bool isDesktopOrWider(BuildContext context) =>
      widthOf(context) >= desktopMin;

  /// Picks a value for the current width class.
  static T pick<T>(
    BuildContext context, {
    required T mobile,
    required T tablet,
    required T desktop,
    T? largeDesktop,
  }) {
    switch (deviceOf(context)) {
      case DeviceType.mobile:
        return mobile;
      case DeviceType.tablet:
        return tablet;
      case DeviceType.desktop:
        return desktop;
      case DeviceType.largeDesktop:
        return largeDesktop ?? desktop;
    }
  }
}
