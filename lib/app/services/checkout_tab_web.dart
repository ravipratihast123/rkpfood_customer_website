import 'package:web/web.dart' as web;

/// Opens a blank browser tab. Call this inside a user tap so the browser
/// does not block the tab.
Object? preopenCheckoutTab() {
  try {
    return web.window.open('about:blank', '_blank');
  } catch (_) {
    return null;
  }
}

/// Sends an open tab to [url], or opens a new tab when [tab] is null.
bool navigateCheckoutTab(Object? tab, String url) {
  try {
    if (tab is web.Window && !tab.closed) {
      tab.location.href = url;
      return true;
    }
    final opened = web.window.open(url, '_blank');
    return opened != null;
  } catch (_) {
    return false;
  }
}

/// Closes a pre-opened tab that was never sent to the checkout URL.
void closeCheckoutTab(Object? tab) {
  try {
    if (tab is web.Window && !tab.closed) {
      tab.close();
    }
  } catch (_) {}
}
