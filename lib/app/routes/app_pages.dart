import 'package:get/get.dart';

import 'app_routes.dart';

// Splash
import '../modules/splash/splash_binding.dart';
import '../modules/splash/splash_view.dart';

// Onboarding
import '../modules/onboarding/onboarding_binding.dart';
import '../modules/onboarding/onboarding_view.dart';

// Auth
import '../modules/auth/login/login_binding.dart';
import '../modules/auth/register/register_binding.dart';
import '../modules/auth/forgot_password/forgot_password_binding.dart';
import '../modules/auth/forgot_password/forgot_password_view.dart';

// Adaptive (mobile UI on mobile, website UI on Flutter Web)
import '../modules/web/adaptive_views.dart';
import '../modules/web/views/web_auth_check_view.dart';
import '../modules/web/views/web_not_found_view.dart';
import 'auth_guard_middleware.dart';
import '../modules/web/bindings/web_checkout_binding.dart';

// Main
import '../modules/main/main_binding.dart';

// Home
import '../modules/home/home_binding.dart';

// Categories
import '../modules/categories/categories_binding.dart';
import '../modules/categories/subcategories_view.dart';

// Products
import '../modules/products/product_listing_binding.dart';
import '../modules/products/product_detail_binding.dart';

// Search
import '../modules/search/search_binding.dart';
import '../modules/search/search_view.dart';

// Product Chat
import '../modules/product_chat/product_chat_binding.dart';
import '../modules/product_chat/product_chat_view.dart';

// Wishlist
import '../modules/wishlist/wishlist_binding.dart';
import '../modules/wishlist/wishlist_view.dart';

// Cart
import '../modules/cart/cart_binding.dart';

// Address
import '../modules/address/address_binding.dart';
import '../modules/address/address_view.dart';
import '../modules/address/add_address_view.dart';

// Orders
import '../modules/orders/orders_binding.dart';
import '../modules/orders/order_success_view.dart';
import '../modules/wallet/wallet_view.dart';
import '../modules/wallet/wallet_binding.dart';
import '../modules/scratch/scratch_win_view.dart';
import '../modules/compare/compare_view.dart';
import '../modules/compare/compare_binding.dart';
import '../modules/tracking/order_tracking_binding.dart';
import '../modules/tracking/order_tracking_view.dart';

// Reviews
import '../modules/reviews/add_review_binding.dart';
import '../modules/reviews/add_review_view.dart';
import '../modules/reviews/reviews_view.dart';

// Profile
import '../modules/profile/profile_binding.dart';
import '../modules/profile/edit_profile_view.dart';

// Notifications
import '../modules/notifications/notifications_binding.dart';
import '../modules/notifications/notifications_view.dart';

// Support
import '../modules/support/support_binding.dart';
import '../modules/support/support_view.dart';

class AppPages {
  AppPages._();

  static const initial = AppRoutes.splash;

  static final List<GetPage> _baseRoutes = <GetPage>[
    // Internal website startup gate. It verifies the session before opening
    // any protected page.
    GetPage(
      name: AppRoutes.webAuthCheck,
      page: () => const WebAuthCheckView(),
    ),

    // ── Website home (Flutter Web) ──────────────────────────────────────
    GetPage(
      name: AppRoutes.webHome,
      page: () => const AdaptiveMainView(),
      binding: MainBinding(),
      middlewares: [WebUnknownPathMiddleware()],
    ),
    // Website 404 page for unknown browser URLs.
    GetPage(
      name: '/404',
      page: () => const WebNotFoundView(),
    ),

    // ── Splash ──────────────────────────────────────────────────────────
    GetPage(
      name: AppRoutes.splash,
      page: () => const SplashView(),
      binding: SplashBinding(),
    ),

    // ── Onboarding ──────────────────────────────────────────────────────
    GetPage(
      name: AppRoutes.onboarding,
      page: () => const OnboardingView(),
      binding: OnboardingBinding(),
    ),

    // ── Auth ────────────────────────────────────────────────────────────
    GetPage(
      name: AppRoutes.login,
      page: () => const AdaptiveLoginView(),
      binding: LoginBinding(),
    ),
    GetPage(
      name: AppRoutes.register,
      page: () => const AdaptiveRegisterView(),
      binding: RegisterBinding(),
    ),
    GetPage(
      name: AppRoutes.forgotPassword,
      page: () => const ForgotPasswordView(),
      binding: ForgotPasswordBinding(),
    ),

    // ── Main (bottom nav shell on mobile, website home on web) ──────────
    GetPage(
      name: AppRoutes.main,
      page: () => const AdaptiveMainView(),
      binding: MainBinding(),
    ),

    // ── Home ────────────────────────────────────────────────────────────
    GetPage(
      name: AppRoutes.home,
      page: () => const AdaptiveHomeView(),
      binding: HomeBinding(),
    ),

    // ── Categories ──────────────────────────────────────────────────────
    GetPage(
      name: AppRoutes.categories,
      page: () => const AdaptiveCategoriesView(),
      binding: CategoriesBinding(),
    ),
    GetPage(
      name: AppRoutes.subcategories,
      page: () => const SubcategoriesView(),
      binding: CategoriesBinding(),
    ),

    // ── Products ────────────────────────────────────────────────────────
    GetPage(
      name: AppRoutes.productListing,
      page: () => const AdaptiveProductListingView(),
      binding: ProductListingBinding(),
    ),
    // Website product listing URL: /products?categoryId=...&search=...
    GetPage(
      name: AppRoutes.products,
      page: () => const AdaptiveProductListingView(),
      binding: ProductListingBinding(),
    ),
    GetPage(
      name: AppRoutes.productDetail,
      page: () => const AdaptiveProductDetailView(),
      binding: ProductDetailBinding(),
    ),
    // Website product details URL: /product/:id
    GetPage(
      name: AppRoutes.product,
      page: () => const AdaptiveProductDetailView(),
      binding: ProductDetailBinding(),
    ),

    // ── Search ──────────────────────────────────────────────────────────
    GetPage(
      name: AppRoutes.search,
      page: () => const SearchView(),
      binding: SearchBinding(),
    ),

    // ── Product Chat ────────────────────────────────────────────────────
    GetPage(
      name: AppRoutes.productChat,
      page: () => const ProductChatView(),
      binding: ProductChatBinding(),
    ),

    // ── Wishlist ────────────────────────────────────────────────────────
    GetPage(
      name: AppRoutes.wishlist,
      page: () => const WishlistView(),
      binding: WishlistBinding(),
    ),

    // ── Cart ────────────────────────────────────────────────────────────
    GetPage(
      name: AppRoutes.cart,
      page: () => const AdaptiveCartView(),
      binding: CartBinding(),
    ),

    // ── Address ─────────────────────────────────────────────────────────
    GetPage(
      name: AppRoutes.address,
      page: () => const AddressView(),
      binding: AddressBinding(),
    ),
    GetPage(
      name: AppRoutes.addAddress,
      page: () => const AddAddressView(),
      binding: AddressBinding(),
    ),

    // ── Checkout ────────────────────────────────────────────────────────
    GetPage(
      name: AppRoutes.checkout,
      page: () => const AdaptiveCheckoutView(),
      binding: WebCheckoutBinding(),
    ),

    // ── Orders ──────────────────────────────────────────────────────────
    GetPage(
      name: AppRoutes.orders,
      page: () => const AdaptiveOrdersView(),
      binding: OrdersBinding(),
    ),
    GetPage(
      name: AppRoutes.orderDetail,
      page: () => const AdaptiveOrderDetailView(),
      binding: OrdersBinding(),
    ),
    // Website order details URL: /order-details/:id
    GetPage(
      name: AppRoutes.orderDetails,
      page: () => const AdaptiveOrderDetailView(),
      binding: OrdersBinding(),
    ),
    GetPage(
      name: AppRoutes.orderSuccess,
      page: () => const OrderSuccessView(),
    ),

    // ── Live Delivery Tracking ──────────────────────────────────────────
    GetPage(
      name: AppRoutes.orderTracking,
      page: () => const OrderTrackingView(),
      binding: OrderTrackingBinding(),
    ),

    // ── Reviews ─────────────────────────────────────────────────────────
    GetPage(
      name: AppRoutes.reviews,
      page: () => const ReviewsView(),
    ),
    GetPage(
      name: AppRoutes.addReview,
      page: () => const AddReviewView(),
      binding: AddReviewBinding(),
    ),

    // ── Account / Profile ───────────────────────────────────────────────
    GetPage(
      name: AppRoutes.account,
      page: () => const AdaptiveProfileView(),
      binding: ProfileBinding(),
    ),
    GetPage(
      name: AppRoutes.profile,
      page: () => const AdaptiveProfileView(),
      binding: ProfileBinding(),
    ),
    GetPage(
      name: AppRoutes.editProfile,
      page: () => const EditProfileView(),
      binding: ProfileBinding(),
    ),

    // ── Notifications ───────────────────────────────────────────────────
    GetPage(
      name: AppRoutes.notifications,
      page: () => const NotificationsView(),
      binding: NotificationsBinding(),
    ),

    // ── Support ─────────────────────────────────────────────────────────
    GetPage(
      name: AppRoutes.support,
      page: () => const SupportView(),
      binding: SupportBinding(),
    ),

    // ── Wallet ──────────────────────────────────────────────────────────
    GetPage(
      name: AppRoutes.wallet,
      page: () => const WalletView(),
      binding: WalletBinding(),
    ),
    GetPage(
      name: AppRoutes.scratchCards,
      page: () => const ScratchWinView(),
      binding: ScratchWinBinding(),
    ),

    // ── Compare ─────────────────────────────────────────────────────────
    GetPage(
      name: AppRoutes.compare,
      page: () => const CompareView(),
      binding: CompareBinding(),
    ),
  ];

  /// Every non-public website route gets the centralized auth guard.
  /// Public auth screens remain reachable without a session.
  static final List<GetPage> routes = _baseRoutes.map((page) {
    if (AuthGuardMiddleware.publicPaths.contains(page.name)) return page;
    return GetPage(
      name: page.name,
      page: page.page,
      binding: page.binding,
      middlewares: [AuthGuardMiddleware(), ...?page.middlewares],
    );
  }).toList();
}
