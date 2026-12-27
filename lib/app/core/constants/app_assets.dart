/// Centralized asset paths for client_app animations, images, and icons.
abstract final class AppAssets {
  // Animations - Splash & Onboarding
  static const String splashBrand = 'assets/animations/splash/splash_brand.json';
  static const String onboardingDiscover =
      'assets/animations/onboarding/onboarding_discover.json';
  static const String onboardingSecurePay =
      'assets/animations/onboarding/onboarding_secure_pay.json';
  static const String onboardingFastDelivery =
      'assets/animations/onboarding/onboarding_fast_delivery.json';

  // Animations - Loading
  static const String appLoading = 'assets/animations/loading/app_loading.json';
  static const String productLoading =
      'assets/animations/loading/product_loading.json';
  static const String searchLoading =
      'assets/animations/loading/search_loading.json';

  // Animations - Success & Error
  static const String orderPlaced =
      'assets/animations/success/order_placed.json';
  static const String paymentSuccess =
      'assets/animations/success/payment_success.json';
  static const String actionSuccess =
      'assets/animations/success/action_success.json';
  static const String paymentFailed =
      'assets/animations/error/payment_failed.json';
  static const String genericError =
      'assets/animations/error/generic_error.json';

  // Animations - Empty States
  static const String emptyCart =
      'assets/animations/empty_states/empty_cart.json';
  static const String emptyWishlist =
      'assets/animations/empty_states/empty_wishlist.json';
  static const String emptyOrders =
      'assets/animations/empty_states/empty_orders.json';
  static const String emptySearch =
      'assets/animations/empty_states/empty_search.json';

  // Animations - Network
  static const String networkDisconnected =
      'assets/animations/network/network_disconnected.json';
  static const String serverUnavailable =
      'assets/animations/network/server_unavailable.json';
  static const String noInternet =
      'assets/animations/network/no_internet.json';

  // Animations - Micro & Domain Workflows
  static const String addToCart = 'assets/animations/cart/add_to_cart.json';
  static const String wishlistHeart =
      'assets/animations/wishlist/wishlist_heart.json';
  static const String orderTracking =
      'assets/animations/order/order_tracking.json';
  static const String refundProcessing =
      'assets/animations/order/refund_processing.json';
  static const String paymentProcessing =
      'assets/animations/payment/payment_processing.json';
  static const String deliveryTruck =
      'assets/animations/delivery/delivery_truck.json';
  static const String packageDelivered =
      'assets/animations/delivery/package_delivered.json';
  static const String chatbotAssistant =
      'assets/animations/chatbot/chatbot_assistant.json';
  static const String searchPulse =
      'assets/animations/search/search_pulse.json';
  static const String locationPin =
      'assets/animations/location/location_pin.json';

  // Vector SVGs & Icons
  static const String brandLogoSvg = 'assets/images/logos/brand_logo.svg';
  static const String promoSpotlightSvg =
      'assets/images/banners/promo_spotlight.svg';
  static const String productPlaceholderSvg =
      'assets/images/placeholders/product_placeholder.svg';
  static const String avatarPlaceholderSvg =
      'assets/images/placeholders/avatar_placeholder.svg';
  static const String categoryDefaultSvg =
      'assets/images/categories/category_default.svg';
  static const String productBadgeVerifiedSvg =
      'assets/images/products/product_badge_verified.svg';
  static const String secureCheckoutSvg =
      'assets/images/illustrations/secure_checkout.svg';
  static const String appMarkSvg = 'assets/icons/app_mark.svg';
}
