import 'package:flutter_web_plugins/url_strategy.dart';

/// Clean browser URLs (for example /products instead of /#/products).
void configureWebUrlStrategy() {
  usePathUrlStrategy();
}
