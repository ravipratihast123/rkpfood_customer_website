abstract class AppRoutes {
  // Website routes (Flutter Web)
  static const webHome = '/';
  static const webAuthCheck = '/auth-check';
  static const products = '/products';
  static const product = '/product/:id';
  static const account = '/account';
  static const orderDetails = '/order-details/:id';
  static const notFound = '/404';

  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const otp = '/otp';
  static const emailVerification = '/email-verification';
  static const home = '/home';
  static const main = '/main';
  static const categories = '/categories';
  static const subcategories = '/subcategories';
  static const productListing = '/product-listing';
  static const productDetail = '/product-detail';
  static const search = '/search';
  static const productChat = '/product-chat';
  static const wishlist = '/wishlist';
  static const cart = '/cart';
  static const address = '/address';
  static const addAddress = '/add-address';
  static const checkout = '/checkout';
  static const payment = '/payment';
  static const orderSuccess = '/order-success';
  static const orders = '/orders';
  static const orderDetail = '/order-detail';
  static const orderTracking = '/order-tracking';
  static const reviews = '/reviews';
  static const addReview = '/add-review';
  static const profile = '/profile';
  static const editProfile = '/edit-profile';
  static const notifications = '/notifications';
  static const support = '/support';
  static const returns = '/returns';
  static const refunds = '/refunds';
  static const wallet = '/wallet';
  static const scratchCards = '/scratch-cards';
  static const compare = '/compare';
}

/// Pure route-classification state shared by [AuthController] and
/// [AuthGuardMiddleware] without creating a circular import between them.
abstract class WebRoutePolicy {
  /// Browser path captured before Flutter starts routing.
  static String initialLocation = AppRoutes.webHome;

  /// Screens that do not need a signed-in customer.
  static const Set<String> publicPaths = <String>{
    AppRoutes.login,
    AppRoutes.register,
    AppRoutes.forgotPassword,
    AppRoutes.otp,
    AppRoutes.emailVerification,
    AppRoutes.splash,
    AppRoutes.notFound,
    AppRoutes.webAuthCheck,
  };

  static bool isPublicPath(String? path) {
    if (path == null || path.isEmpty) return false;
    final normalized = path == '/' ? '/' : path.replaceAll(RegExp(r'/+$'), '');
    return publicPaths.contains(normalized);
  }

  static bool isAuthScreen(String? path) {
    if (path == null) return false;
    final normalized = path.replaceAll(RegExp(r'/+$'), '');
    return normalized == AppRoutes.login ||
        normalized == AppRoutes.register ||
        normalized == AppRoutes.forgotPassword;
  }
}
