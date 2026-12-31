// No-op implementations for mobile and desktop.

/// Opens a blank browser tab. Returns a tab handle, or null when unsupported.
Object? preopenCheckoutTab() => null;

/// Sends an open tab to [url], or opens a new tab when [tab] is null.
bool navigateCheckoutTab(Object? tab, String url) => false;

/// Closes a pre-opened tab that was never sent to the checkout URL.
void closeCheckoutTab(Object? tab) {}
