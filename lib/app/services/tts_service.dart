import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Shared text-to-speech helper for reward announcements.
///
/// Uses a Hindi voice when the device has one. When the device has no Hindi
/// voice installed (for example Windows desktop or some Android devices), it
/// falls back to an English voice and speaks a Hinglish (Latin script) text so
/// the announcement is still spoken out loud.
class CashbackTtsService {
  CashbackTtsService._();

  static final CashbackTtsService instance = CashbackTtsService._();

  final FlutterTts _tts = FlutterTts();
  Future<void>? _initFuture;
  bool _hindiVoice = false;
  String _fallbackLanguage = 'en-IN';

  Future<void> _ensureInit() {
    _initFuture ??= _init();
    return _initFuture!;
  }

  Future<void> _init() async {
    try {
      _tts.setErrorHandler((msg) => debugPrint('TTS error: $msg'));
      _tts.setStartHandler(() {});
      _tts.setCompletionHandler(() {});
    } catch (_) {}

    try {
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      await _tts.setSpeechRate(0.48);
    } catch (_) {}

    try {
      final raw = await _tts.getLanguages;
      final langs = <String>[];
      if (raw is List) {
        for (final l in raw) {
          langs.add(l.toString().toLowerCase().replaceAll('_', '-'));
        }
      }
      _hindiVoice =
          langs.any((l) => l == 'hi-in' || l == 'hi' || l.startsWith('hi-'));
      if (langs.any((l) => l == 'en-in')) {
        _fallbackLanguage = 'en-IN';
      } else if (langs.any((l) => l == 'en-us')) {
        _fallbackLanguage = 'en-US';
      } else if (langs.any((l) => l.startsWith('en'))) {
        _fallbackLanguage = 'en-US';
      }
      debugPrint(
          'TTS init: hindiVoice=$_hindiVoice fallback=$_fallbackLanguage languages=${langs.length}');
    } catch (e) {
      debugPrint('TTS language lookup failed: $e');
    }

    await _applyLanguage(_hindiVoice ? 'hi-IN' : _fallbackLanguage);
  }

  Future<void> _applyLanguage(String lang) async {
    try {
      await _tts.setLanguage(lang);
    } catch (_) {}
  }

  /// Speaks [hindiText] in Hindi when a Hindi voice is available.
  /// Otherwise speaks [hinglishText] (or [hindiText]) in the fallback voice.
  /// Returns true when the platform accepted the speak request.
  Future<bool> speakHindi(String hindiText, {String? hinglishText}) async {
    await _ensureInit();
    final lang = _hindiVoice ? 'hi-IN' : _fallbackLanguage;
    await _applyLanguage(lang);
    try {
      await _tts.setSpeechRate(0.48);
      await _tts.setVolume(1.0);
    } catch (_) {}

    final text = _hindiVoice ? hindiText : (hinglishText ?? hindiText);
    try {
      final res = await _tts.speak(text);
      return res == 1 || res == true;
    } catch (e) {
      debugPrint('TTS speak failed: $e');
      return false;
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
