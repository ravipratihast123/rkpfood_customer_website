class AppConstants {
  static const String appName = 'R.K.P Food Pvt Ltd';
  static const String supportEmail = 'support@email.ravi.com';
  static const String currency = '₹';
  static const int paginationLimit = 20;
  static const int maxPaginationLimit = 100;
  static const int imageQuality = 80;
  static const int maxImageSize = 5 * 1024 * 1024;
  // 60s allows the hosted backend to wake up from an idle sleep.
  static const Duration apiTimeout = Duration(seconds: 60);
  static const Duration refreshTokenBuffer = Duration(minutes: 5);

  static const String tokenKey = 'auth_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String sessionIdKey = 'session_id';
  static const String sessionMetaKey = 'session_metadata';
  static const String userKey = 'user_data';
  static const String darkModeKey = 'dark_mode';
  static const String onboardingKey = 'onboarding_complete';
  static const String fcmTokenKey = 'fcm_token';

  static const String orderPending = 'pending';
  static const String orderConfirmed = 'confirmed';
  static const String orderProcessing = 'processing';
  static const String orderPacked = 'packed';
  static const String orderShipped = 'shipped';
  static const String orderOutForDelivery = 'out_for_delivery';
  static const String orderDelivered = 'delivered';
  static const String orderCancelled = 'cancelled';
  static const String orderReturnRequested = 'return_requested';
  static const String orderReturned = 'returned';
  static const String orderRefunded = 'refunded';
}
