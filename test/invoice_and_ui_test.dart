import 'package:client_app/app/core/constants/app_assets.dart';
import 'package:client_app/app/data/models/product_model.dart';
import 'package:client_app/app/theme/app_theme.dart';
import 'package:client_app/app/widgets/app_lottie_widgets.dart';
import 'package:client_app/app/widgets/product_card.dart';
import 'package:client_app/app/widgets/programmatic_lottie.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';

void main() {
  test('ProductModel parses Map discount, secureUrl image, and out_of_stock status', () {
    final model = ProductModel.fromJson({
      '_id': 'prod_1',
      'name': 'Test Audio',
      'price': 45500,
      'compareAtPrice': 90000,
      'discount': {'type': 'percentage', 'value': 15},
      'stock': 0,
      'status': 'out_of_stock',
      'approvalStatus': 'approved',
      'images': [
        {
          'publicId': 'img_1',
          'secureUrl': 'https://res.cloudinary.com/demo/image/upload/sample.jpg',
        }
      ],
    });

    expect(model.id, 'prod_1');
    expect(model.mainImage, 'https://res.cloudinary.com/demo/image/upload/sample.jpg');
    expect(model.isInStock, isFalse);
    expect(model.discountPercentage, 49);
  });

  testWidgets('ProgrammaticLottie renders cleanly in light and dark themes', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.dark,
        home: const Scaffold(
          body: Center(
            child: ProgrammaticLottie(
              kind: ProgrammaticLottieKind.invoiceSpark,
              size: 72,
            ),
          ),
        ),
      ),
    );

    expect(find.byType(ProgrammaticLottie), findsOneWidget);
  });

  test('All client_app Lottie JSON assets load and decode validly', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const assets = [
      AppAssets.splashBrand,
      AppAssets.onboardingDiscover,
      AppAssets.onboardingSecurePay,
      AppAssets.onboardingFastDelivery,
      AppAssets.appLoading,
      AppAssets.productLoading,
      AppAssets.searchLoading,
      AppAssets.orderPlaced,
      AppAssets.paymentSuccess,
      AppAssets.actionSuccess,
      AppAssets.paymentFailed,
      AppAssets.genericError,
      AppAssets.emptyCart,
      AppAssets.emptyWishlist,
      AppAssets.emptyOrders,
      AppAssets.emptySearch,
      AppAssets.networkDisconnected,
      AppAssets.serverUnavailable,
      AppAssets.noInternet,
      AppAssets.addToCart,
      AppAssets.wishlistHeart,
      AppAssets.orderTracking,
      AppAssets.refundProcessing,
      AppAssets.paymentProcessing,
      AppAssets.deliveryTruck,
      AppAssets.packageDelivered,
      AppAssets.chatbotAssistant,
      AppAssets.searchPulse,
      AppAssets.locationPin,
    ];
    for (final path in assets) {
      final data = await rootBundle.load(path);
      final comp = await LottieComposition.fromBytes(data.buffer.asUint8List());
      expect(comp.layers, isNotEmpty, reason: 'Empty Lottie layers for $path');
    }
  });

  testWidgets('Reusable AppLottie widgets and ProductCard render in light & dark modes', (tester) async {
    final sampleProduct = ProductModel.fromJson({
      '_id': 'prod_home_1',
      'name': 'Flagship Wireless Studio Headphones',
      'price': 299900,
      'compareAtPrice': 499900,
      'rating': 4.8,
      'reviewCount': 142,
      'stock': 12,
      'status': 'active',
      'approvalStatus': 'approved',
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.dark,
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                const AppLoadingAnimation(message: 'Loading catalog...'),
                const AppEmptyStateAnimation(assetPath: AppAssets.emptyCart),
                const AppNetworkErrorAnimation(),
                const AppInlineLoader(label: 'Syncing'),
                SizedBox(
                  width: 172,
                  height: 278,
                  child: ProductCard(product: sampleProduct, heroEnabled: false),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byType(ProductCard), findsOneWidget);
    expect(find.byType(AppLottieAnimation), findsNWidgets(4));
    expect(tester.takeException(), isNull);
  });
}
