import 'package:flutter/material.dart';

import '../../data/models/product_model.dart';

const Map<String, Color> _namedColors = <String, Color>{
  'red': Color(0xFFE53935),
  'maroon': Color(0xFF800000),
  'blue': Color(0xFF1E88E5),
  'navy': Color(0xFF1A237E),
  'sky blue': Color(0xFF38BDF8),
  'light blue': Color(0xFF90CAF9),
  'dark blue': Color(0xFF0D47A1),
  'green': Color(0xFF43A047),
  'dark green': Color(0xFF1B5E20),
  'light green': Color(0xFFA5D6A7),
  'yellow': Color(0xFFFDD835),
  'mustard': Color(0xFFE1AD01),
  'orange': Color(0xFFFB8C00),
  'pink': Color(0xFFEC407A),
  'hot pink': Color(0xFFFF4081),
  'purple': Color(0xFF8E24AA),
  'violet': Color(0xFF7C4DFF),
  'lavender': Color(0xFFB39DDB),
  'black': Color(0xFF212121),
  'white': Color(0xFFFFFFFF),
  'grey': Color(0xFF9E9E9E),
  'gray': Color(0xFF9E9E9E),
  'silver': Color(0xFFC0C0C0),
  'brown': Color(0xFF795548),
  'beige': Color(0xFFF5F5DC),
  'cream': Color(0xFFFFFDD0),
  'teal': Color(0xFF00897B),
  'gold': Color(0xFFFFD700),
  'olive': Color(0xFF808000),
  'khaki': Color(0xFFC3B091),
  'magenta': Color(0xFFD81B60),
  'cyan': Color(0xFF00BCD4),
  'indigo': Color(0xFF3F51B5),
  'peach': Color(0xFFFFCCBC),
  'coral': Color(0xFFFF7F50),
  'mint': Color(0xFF98FF98),
  'rose': Color(0xFFFF007F),
  'coffee': Color(0xFF6F4E37),
  'wine': Color(0xFF722F37),
  'charcoal': Color(0xFF36454F),
  'off white': Color(0xFFFAF9F6),
  'off-white': Color(0xFFFAF9F6),
  'cream white': Color(0xFFFFFBF0),
};

final RegExp _hexPattern = RegExp(r'^#?([0-9a-fA-F]{6})$');
final RegExp _shortHexPattern = RegExp(r'^#?([0-9a-fA-F]{3})$');

/// Parses a display color from a variant option name.
///
/// Supports hex codes (`#FF5722`), common color names and names that contain a
/// color word (for example `Navy Blue`). Unknown names get a stable pleasant
/// color derived from the text hash so every swatch is still distinct.
Color productColorFromName(String? rawName) {
  final name = (rawName ?? '').trim().toLowerCase();
  final hex = _hexPattern.firstMatch(name);
  if (hex != null) {
    return Color(int.parse('FF${hex.group(1)}', radix: 16));
  }
  final shortHex = _shortHexPattern.firstMatch(name);
  if (shortHex != null) {
    final v = shortHex.group(1)!;
    final expanded = '${v[0]}${v[0]}${v[1]}${v[1]}${v[2]}${v[2]}';
    return Color(int.parse('FF$expanded', radix: 16));
  }
  // Longest names first so "sky blue" wins over "blue" and "dark green" over "green".
  final keys = _namedColors.keys.toList()
    ..sort((a, b) => b.length.compareTo(a.length));
  for (final key in keys) {
    if (name == key ||
        name.startsWith('$key ') ||
        name.endsWith(' $key') ||
        name.contains(' $key ')) {
      return _namedColors[key]!;
    }
  }
  final hash = name.codeUnits.fold<int>(0, (a, b) => (a * 31 + b) & 0x7fffffff);
  return HSLColor.fromAHSL(1, (hash % 360).toDouble(), 0.5, 0.45).toColor();
}

/// True when a variant option represents a color choice.
bool isColorVariant(VariantModel variant) {
  final group = (variant.attributes?['group'] ?? '').toString().toLowerCase();
  if (group.contains('color') || group.contains('colour')) return true;
  final name = (variant.name ?? '').trim().toLowerCase();
  if (name.isEmpty) return false;
  if (_hexPattern.hasMatch(name) || _shortHexPattern.hasMatch(name)) return true;
  for (final key in _namedColors.keys) {
    if (name == key || name.startsWith('$key ') || name.endsWith(' $key')) {
      return true;
    }
  }
  return false;
}

/// Returns the best readable foreground color on top of [background].
Color readableOn(Color background) =>
    ThemeData.estimateBrightnessForColor(background) == Brightness.light
        ? const Color(0xFF111827)
        : Colors.white;
