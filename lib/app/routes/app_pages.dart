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
import '../modules/auth/login/login_view.dart';
import '../modules/auth/register/register_binding.dart';
import '../modules/auth/register/register_view.dart';
import '../modules/auth/forgot_password/forgot_password_binding.dart';
import '../modules/auth/forgot_password/forgot_password_view.dart';

// Main
import '../modules/main/main_binding.dart';
import '../modules/main/main_view.dart';

// Home
import '../modules/home/home_binding.dart';
import '../modules/home/home_view.dart';

// Categories
import '../modules/categories/categories_binding.dart';
import '../modules/categories/categories_view.dart';
import '../modules/categories/subcategories_view.dart';

// Products
import '../modules/products/product_listing_binding.dart';
import '../modules/products/product_listing_view.dart';
import '../modules/products/product_detail_binding.dart';
import '../modules/products/product_detail_view.dart';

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
import '../modules/cart/cart_view.dart';

// Address
import '../modules/address/address_binding.dart';
import '../modules/address/address_view.dart';
import '../modules/address/add_address_view.dart';

// Checkout
import '../modules/checkout/checkout_binding.dart';
import '../modules/checkout/checkout_view.dart';

// Orders
import '../modules/orders/orders_binding.dart';
import '../modules/orders/orders_view.dart';
import '../modules/wallet/wallet_view.dart';
import '../modules/wallet/wallet_binding.dart';
import '../modules/scratch/scratch_win_view.dart';
import '../modules/compare/compare_view.dart';
import '../modules/compare/compare_binding.dart';
import '../modules/orders/order_detail_view.dart';
import '../modules/orders/order_success_view.dart';
import '../modules/tracking/order_tracking_binding.dart';
import '../modules/tracking/order_tracking_view.dart';

// Reviews
import '../modules/reviews/add_review_binding.dart';
import '../modules/reviews/add_review_view.dart';
import '../modules/reviews/reviews_view.dart';

// Profile
import '../modules/profile/profile_binding.dart';
import '../modules/profile/profile_view.dart';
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

  static final routes = <GetPage>[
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
      page: () => const LoginView(),
      binding: LoginBinding(),
    ),
    GetPage(
      name: AppRoutes.register,
      page: () => const RegisterView(),
      binding: RegisterBinding(),
    ),
    GetPage(
      name: AppRoutes.forgotPassword,
      page: () => const ForgotPasswordView(),
      binding: ForgotPasswordBinding(),
    ),

    // ── Main (bottom nav shell) ─────────────────────────────────────────
    GetPage(
      name: AppRoutes.main,
      page: () => const MainView(),
      binding: MainBinding(),
    ),

    // ── Home ────────────────────────────────────────────────────────────
    GetPage(
      name: AppRoutes.home,
      page: () => const HomeView(),
      binding: HomeBinding(),
    ),

    // ── Categories ──────────────────────────────────────────────────────
    GetPage(
      name: AppRoutes.categories,
      page: () => const CategoriesView(),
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
      page: () => const ProductListingView(),
      binding: ProductListingBinding(),
    ),
    GetPage(
      name: AppRoutes.productDetail,
      page: () => const ProductDetailView(),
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
      page: () => const CartView(),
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
      page: () => const CheckoutView(),
      binding: CheckoutBinding(),
    ),

    // ── Orders ──────────────────────────────────────────────────────────
    GetPage(
      name: AppRoutes.orders,
      page: () => const OrdersView(),
      binding: OrdersBinding(),
    ),
    GetPage(
      name: AppRoutes.orderDetail,
      page: () => const OrderDetailView(),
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

    // ── Profile ─────────────────────────────────────────────────────────
    GetPage(
      name: AppRoutes.profile,
      page: () => const ProfileView(),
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
}
