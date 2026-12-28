class ApiConstants {
  static const String baseUrl =
      'https://rkpfood-backend-5.onrender.com/api/v1';
  static const String webBaseUrl =
      'https://rkpfood-backend-5.onrender.com/api/v1';


  // Socket.IO root (no /api/v1 suffix)
  // Socket.IO runs on the server root, not under /api/v1 (a URL path is a namespace).
  static const String socketUrl = 'https://rkpfood-backend-5.onrender.com/';
  static const String webSocketUrl = 'https://rkpfood-backend-5.onrender.com/';

  // Auth
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String firebaseLogin = '/auth/firebase-login';
  static const String refreshToken = '/auth/refresh-token';
  static const String refresh = '/auth/refresh';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';
  static const String forgotPasswordSendOtp = '/auth/forgot-password/send-otp';
  static const String forgotPasswordVerifyOtp = '/auth/forgot-password/verify-otp';
  static const String forgotPasswordReset = '/auth/forgot-password/reset';
  static const String verifyEmail = '/auth/verify-email';
  static const String profile = '/auth/profile';
  static const String updateProfile = '/auth/profile';
  static const String changePassword = '/auth/change-password';
  static const String updateFcmToken = '/auth/fcm-token';

  // Products
  static const String products = '/products';
  static const String banners = '/banners';
  static const String searchProducts = '/products/search';
  static String productPriceHistory(String id) => '/products/$id/price-history';
  static const String compareProducts = '/products/compare';
  static String stockAlert(String id) => '/products/$id/stock-alert';

  // Categories
  static const String categories = '/categories';
  static const String subcategories = '/subcategories';
  static String categoryFilters(String categoryId) =>
      '/categories/$categoryId/filters';

  // Brands
  static const String brands = '/brands';

  // Cart
  static const String cart = '/cart';
  static const String addToCart = '/cart/add';
  static const String updateCart = '/cart/update';
  static const String removeFromCart = '/cart/remove';
  static const String clearCart = '/cart/clear';
  static String cartSaveForLater(String itemId) => '/cart/save-for-later/$itemId';
  static String cartMoveToCart(String itemId) => '/cart/move-to-cart/$itemId';
  static String cartRemoveSaved(String itemId) => '/cart/saved/$itemId';

  // Wishlist
  static const String wishlist = '/wishlist';
  static const String addToWishlist = '/wishlist/add';
  static const String removeFromWishlist = '/wishlist/remove';

  // Address
  static const String addresses = '/addresses';

  // Orders & Invoices
  static const String orders = '/orders';
  static const String verifyOrderPayment = '/orders/verify-payment';
  static String orderTracking(String orderId) => '/orders/$orderId/delivery-tracking';
  static String orderRoute(String orderId) => '/orders/$orderId/delivery-route';
  static String orderInvoices(String orderId) => '/invoices/order/$orderId';
  static String invoiceById(String invoiceId) => '/invoices/$invoiceId';
  static String invoiceDownload(String invoiceId) => '/invoices/$invoiceId/download';

  // Payments
  static const String createPaymentOrder = '/payments/create-order';
  static const String verifyPayment = '/payments/verify';
  static const String checkoutStatus = '/payments/checkout-status';

  // Wallet
  static const String wallet = '/wallet';
  static const String walletBalance = '/wallet/balance';
  static const String walletTransactions = '/wallet/transactions';
  static const String walletRechargeOrder = '/wallet/recharge/order';
  static const String walletRechargeVerify = '/wallet/recharge/verify';

  // Reviews
  static const String reviews = '/reviews';
  static const String productReviews = '/reviews/product';

  // Coupons
  static const String availableCoupons = '/coupons/available';
  static const String validateCoupon = '/coupons/validate';
  static const String applyCoupon = '/coupons/apply';
  static const String removeCoupon = '/coupons/remove';

  // Scratch Cards & Cashback
  static const String scratchCards = '/scratch/cards';
  static String scratchProgress(String id) => '/scratch/cards/$id/progress';
  static String scratchReveal(String id) => '/scratch/cards/$id/reveal';
  static const String scratchCashback = '/scratch/cashback';

  // Notifications
  static const String notifications = '/notifications';

  // Support
  static const String supportTickets = '/support';

  // Upload
  static const String uploadImage = '/upload/image';
}
