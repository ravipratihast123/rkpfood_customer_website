// Browser URL strategy for Flutter Web. No-op on mobile and desktop.
export 'url_strategy_stub.dart'
    if (dart.library.js_interop) 'url_strategy_web.dart';
