import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/responsive/responsive.dart';
import '../auth/login/login_view.dart';
import '../auth/register/register_view.dart';
import '../cart/cart_view.dart';
import '../categories/categories_view.dart';
import '../checkout/checkout_view.dart';
import '../home/home_view.dart';
import '../main/main_view.dart';
import '../orders/order_detail_view.dart';
import '../orders/orders_view.dart';
import '../products/product_detail_view.dart';
import '../products/product_listing_view.dart';
import '../profile/profile_view.dart';
import '../splash/splash_view.dart';
import 'views/web_account_view.dart';
import 'views/web_cart_view.dart';
import 'views/web_categories_view.dart';
import 'views/web_checkout_view.dart';
import 'views/web_home_view.dart';
import 'views/web_login_view.dart';
import 'views/web_not_found_view.dart';
import 'views/web_order_detail_view.dart';
import 'views/web_orders_view.dart';
import 'views/web_product_detail_view.dart';
import 'views/web_product_listing_view.dart';
import 'views/web_register_view.dart';

/// Route-level switch between the existing mobile UI and the Flutter Web
/// website UI. On the mobile app (any platform other than web) and on narrow
/// browser windows the existing mobile views are shown unchanged.
class AdaptiveMainView extends StatelessWidget {
  const AdaptiveMainView({super.key});

  @override
  Widget build(BuildContext context) =>
      Responsive.isWebLayout(context) ? const WebHomeView() : const MainView();
}

class AdaptiveHomeView extends StatelessWidget {
  const AdaptiveHomeView({super.key});

  @override
  Widget build(BuildContext context) =>
      Responsive.isWebLayout(context) ? const WebHomeView() : const HomeView();
}

class AdaptiveLoginView extends StatelessWidget {
  const AdaptiveLoginView({super.key});

  @override
  Widget build(BuildContext context) =>
      Responsive.isWebLayout(context) ? const WebLoginView() : const LoginView();
}

class AdaptiveRegisterView extends StatelessWidget {
  const AdaptiveRegisterView({super.key});

  @override
  Widget build(BuildContext context) => Responsive.isWebLayout(context)
      ? const WebRegisterView()
      : const RegisterView();
}

class AdaptiveCategoriesView extends StatelessWidget {
  const AdaptiveCategoriesView({super.key});

  @override
  Widget build(BuildContext context) => Responsive.isWebLayout(context)
      ? const WebCategoriesView()
      : const CategoriesView();
}

class AdaptiveProductListingView extends StatelessWidget {
  const AdaptiveProductListingView({super.key});

  @override
  Widget build(BuildContext context) => Responsive.isWebLayout(context)
      ? const WebProductListingView()
      : const ProductListingView();
}

class AdaptiveProductDetailView extends StatelessWidget {
  const AdaptiveProductDetailView({super.key});

  @override
  Widget build(BuildContext context) => Responsive.isWebLayout(context)
      ? const WebProductDetailView()
      : const ProductDetailView();
}

class AdaptiveCartView extends StatelessWidget {
  const AdaptiveCartView({super.key});

  @override
  Widget build(BuildContext context) =>
      Responsive.isWebLayout(context) ? const WebCartView() : const CartView();
}

class AdaptiveCheckoutView extends StatelessWidget {
  const AdaptiveCheckoutView({super.key});

  @override
  Widget build(BuildContext context) => Responsive.isWebLayout(context)
      ? const WebCheckoutView()
      : const CheckoutView();
}

class AdaptiveOrdersView extends StatelessWidget {
  const AdaptiveOrdersView({super.key});

  @override
  Widget build(BuildContext context) =>
      Responsive.isWebLayout(context) ? const WebOrdersView() : const OrdersView();
}

class AdaptiveOrderDetailView extends StatelessWidget {
  const AdaptiveOrderDetailView({super.key});

  @override
  Widget build(BuildContext context) => Responsive.isWebLayout(context)
      ? const WebOrderDetailView()
      : const OrderDetailView();
}

class AdaptiveProfileView extends StatelessWidget {
  const AdaptiveProfileView({super.key});

  @override
  Widget build(BuildContext context) =>
      Responsive.isWebLayout(context) ? const WebAccountView() : const ProfileView();
}

/// Unknown routes: a real 404 page on the website, existing behaviour on mobile.
class AdaptiveUnknownRouteView extends StatelessWidget {
  const AdaptiveUnknownRouteView({super.key});

  @override
  Widget build(BuildContext context) => Responsive.isWebLayout(context)
      ? const WebNotFoundView()
      : const SplashView();
}

/// GetX matches the '/' home route as a prefix for every browser path. On the
/// website, any path other than the home page that falls into the home route
/// is sent to the 404 page instead of showing the home page.
class WebUnknownPathMiddleware extends GetMiddleware {
  WebUnknownPathMiddleware();

  @override
  RouteSettings? redirect(String? route) {
    if (!kIsWeb) return null;
    final path = Uri.parse(route ?? '/').path;
    if (path.isEmpty || path == '/' || path == '/404') return null;
    return const RouteSettings(name: '/404');
  }
}
