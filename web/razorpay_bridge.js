// Razorpay Web Standard Checkout bridge.
// Keeps the official checkout.js API call in one place so Flutter Web can
// open Checkout inside the current page (no popup, no blank tab).
(function () {
  function open(options, onSuccess, onFailure, onDismiss) {
    if (typeof window.Razorpay !== 'function') {
      onFailure('Razorpay Checkout is not available. Check your internet connection and try again.');
      return;
    }

    var settled = false;
    try {
      var prefill = options.prefill || {};
      var rzp = new window.Razorpay({
        key: options.key,
        amount: options.amount,
        currency: options.currency || 'INR',
        name: options.name,
        description: options.description,
        order_id: options.order_id,
        prefill: {
          name: prefill.name || '',
          email: prefill.email || '',
          contact: prefill.contact || ''
        },
        theme: options.theme || { color: '#00804A' },
        retry: options.retry || { enabled: true, max_count: 2 },
        handler: function (response) {
          settled = true;
          onSuccess(response || {});
        },
        modal: {
          ondismiss: function () {
            if (settled) return;
            onDismiss('Payment was cancelled or the checkout window was closed.');
          }
        }
      });

      rzp.on('payment.failed', function (response) {
        settled = true;
        var error = (response && response.error) || {};
        var message = error.description || 'Payment failed. Please try again.';
        onFailure(String(message));
      });

      rzp.open();
    } catch (e) {
      onFailure('Unable to open Razorpay Checkout. Please reload the page and try again.');
    }
  }

  window.rkpRazorpayBridge = { open: open };
})();
