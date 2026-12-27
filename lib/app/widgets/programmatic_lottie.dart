import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

/// Generates minimal valid Lottie vector animations programmatically from scratch
/// so screens can show lightweight animations without external JSON downloads.
class ProgrammaticLottie extends StatefulWidget {
  const ProgrammaticLottie({
    super.key,
    required this.kind,
    this.size = 96,
    this.primaryColor,
    this.repeat = true,
  });

  final ProgrammaticLottieKind kind;
  final double size;
  final Color? primaryColor;
  final bool repeat;

  @override
  State<ProgrammaticLottie> createState() => _ProgrammaticLottieState();
}

enum ProgrammaticLottieKind { pulseLoader, successOrb, invoiceSpark }

class _ProgrammaticLottieState extends State<ProgrammaticLottie> {
  late Uint8List _bytes;

  @override
  void initState() {
    super.initState();
    _bytes = _buildJsonBytes(widget.kind, widget.primaryColor);
  }

  @override
  void didUpdateWidget(covariant ProgrammaticLottie oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.kind != widget.kind ||
        oldWidget.primaryColor != widget.primaryColor) {
      _bytes = _buildJsonBytes(widget.kind, widget.primaryColor);
    }
  }

  static List<double> _rgba(Color c) => <double>[
        (c.r * 255).roundToDouble() / 255.0,
        (c.g * 255).roundToDouble() / 255.0,
        (c.b * 255).roundToDouble() / 255.0,
        1.0,
      ];

  static Uint8List _buildJsonBytes(ProgrammaticLottieKind kind, Color? color) {
    final base = color ??
        switch (kind) {
          ProgrammaticLottieKind.pulseLoader => const Color(0xFF4F46E5),
          ProgrammaticLottieKind.successOrb => const Color(0xFF16A34A),
          ProgrammaticLottieKind.invoiceSpark => const Color(0xFF0F3460),
        };
    final accent = base.withValues(alpha: 0.25);

    final map = <String, dynamic>{
      'v': '5.7.4',
      'fr': 30,
      'ip': 0,
      'op': 60,
      'w': 120,
      'h': 120,
      'nm': kind.name,
      'ddd': 0,
      'assets': [],
      'layers': [
        {
          'ddd': 0,
          'ind': 1,
          'ty': 4,
          'nm': 'outer_ring',
          'sr': 1,
          'ks': {
            'o': {
              'a': 1,
              'k': [
                {'t': 0, 's': [85]},
                {'t': 30, 's': [25]},
                {'t': 60, 's': [85]},
              ]
            },
            'r': {'a': 0, 'k': 0},
            'p': {'a': 0, 'k': [60, 60, 0]},
            'a': {'a': 0, 'k': [0, 0, 0]},
            's': {
              'a': 1,
              'k': [
                {'t': 0, 's': [72, 72, 100]},
                {'t': 30, 's': [108, 108, 100]},
                {'t': 60, 's': [72, 72, 100]},
              ]
            },
          },
          'shapes': [
            {
              'ty': 'el',
              'd': 1,
              's': {'a': 0, 'k': [88, 88]},
              'p': {'a': 0, 'k': [0, 0]},
              'nm': 'circle',
            },
            {
              'ty': 'fl',
              'c': {'a': 0, 'k': _rgba(accent)},
              'o': {'a': 0, 'k': 35},
              'nm': 'fill',
            },
          ],
          'ip': 0,
          'op': 60,
          'st': 0,
        },
        {
          'ddd': 0,
          'ind': 2,
          'ty': 4,
          'nm': 'core_orb',
          'sr': 1,
          'ks': {
            'o': {'a': 0, 'k': 100},
            'r': {
              'a': 1,
              'k': [
                {'t': 0, 's': [0]},
                {'t': 60, 's': [360]},
              ]
            },
            'p': {'a': 0, 'k': [60, 60, 0]},
            'a': {'a': 0, 'k': [0, 0, 0]},
            's': {
              'a': 1,
              'k': [
                {'t': 0, 's': [92, 92, 100]},
                {'t': 30, 's': [102, 102, 100]},
                {'t': 60, 's': [92, 92, 100]},
              ]
            },
          },
          'shapes': [
            {
              'ty': 'rc',
              'd': 1,
              's': {'a': 0, 'k': [44, 44]},
              'p': {'a': 0, 'k': [0, 0]},
              'r': {'a': 0, 'k': kind == ProgrammaticLottieKind.invoiceSpark ? 10 : 22},
              'nm': 'rect',
            },
            {
              'ty': 'fl',
              'c': {'a': 0, 'k': _rgba(base)},
              'o': {'a': 0, 'k': 100},
              'nm': 'fill',
            },
          ],
          'ip': 0,
          'op': 60,
          'st': 0,
        },
      ],
    };

    return Uint8List.fromList(utf8.encode(jsonEncode(map)));
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Lottie.memory(
        _bytes,
        repeat: widget.repeat,
        fit: BoxFit.contain,
      ),
    );
  }
}
