import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:client_app/app/core/utils/safe_snackbar.dart';
import 'package:client_app/app/data/models/address_model.dart';
import 'package:client_app/app/data/models/cart_model.dart';
import 'package:client_app/app/data/models/order_model.dart';
import 'package:client_app/app/data/models/review_model.dart';
import 'package:client_app/app/modules/orders/order_success_view.dart';
import 'package:client_app/app/routes/app_pages.dart';
import 'package:client_app/app/routes/app_routes.dart';

void main() {
  group('Model JSON deserialization regression tests', () {
    test('AddressModel parses backend street/landmark/name fields', () {
      final model = AddressModel.fromJson({
        '_id': 'addr123',
        'name': 'Ravi Kumar',
        'phone': '+919876543210',
        'street': '12 MG Road',
        'landmark': 'Near Metro',
        'city': 'Bengaluru',
        'state': 'Karnataka',
        'pincode': 560001,
        'isDefault': true,
      });

      expect(model.id, 'addr123');
      expect(model.fullName, 'Ravi Kumar');
      expect(model.addressLine1, '12 MG Road');
      expect(model.addressLine2, 'Near Metro');
      expect(model.pincode, '560001');
      expect(model.isDefault, isTrue);
    });

    test('OrderModel parses backend total/shippingCost/tax/discount/items', () {
      final order = OrderModel.fromJson({
        '_id': 'ord1',
        'orderId': 'ORD-20261202-001',
        'total': 399800,
        'subtotal': 399800,
        'shippingCost': 4900,
        'tax': 100,
        'discount': 500,
        'status': 'confirmed',
        'items': [
          {
            'product': 'prod1',
            'name': 'Gaming Mouse',
            'image': 'https://example.com/mouse.png',
            'quantity': 2,
            'price': 199900,
            'total': 399800,
          },
        ],
      });

      expect(order.orderId, 'ORD-20261202-001');
      expect(order.totalAmount, 399800);
      expect(order.shippingCharge, 4900);
      expect(order.taxAmount, 100);
      expect(order.discountAmount, 500);
      expect(order.items, hasLength(1));
      expect(order.items.first.productName, 'Gaming Mouse');
      expect(order.items.first.productImage, 'https://example.com/mouse.png');
      expect(order.items.first.subtotal, 399800);
    });

    test('ReviewModel handles sellerReply as Map or String', () {
      final withMapReply = ReviewModel.fromJson({
        '_id': 'rev1',
        'rating': 5,
        'sellerReply': {'message': 'Thank you for buying!'},
      });
      final withStringReply = ReviewModel.fromJson({
        '_id': 'rev2',
        'rating': 4,
        'sellerReply': 'Glad you liked it',
      });

      expect(withMapReply.sellerReply, 'Thank you for buying!');
      expect(withStringReply.sellerReply, 'Glad you liked it');
    });

    test('CartModel parses totalPrice from backend response', () {
      final cart = CartModel.fromJson({
        '_id': 'cart1',
        'totalPrice': 250000,
        'items': [
          {'_id': 'item1', 'product': 'prod1', 'quantity': 2, 'price': 125000},
        ],
      });

      expect(cart.totalAmount, 250000);
      expect(cart.totalItems, 2);
      expect(cart.items.first.subtotal, 250000);
    });
  });

  group('Routing and UI safety regression tests', () {
    test('AppPages registers orderSuccess and reviews routes', () {
      final names = AppPages.routes.map((r) => r.name).toSet();
      expect(names, contains(AppRoutes.orderSuccess));
      expect(names, contains(AppRoutes.reviews));
      expect(AppPages.initial, equals(AppRoutes.splash));
    });

    testWidgets('OrderSuccessView renders confirmation UI cleanly',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const GetMaterialApp(home: OrderSuccessView()),
      );

      expect(find.text('Order Placed Successfully!'), findsOneWidget);
      expect(find.text('View My Orders'), findsOneWidget);
      expect(find.text('Continue Shopping'), findsOneWidget);
    });

    testWidgets('showSafeSnackbar does not throw when no Overlay exists',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Center(child: Text('Home'))),
        ),
      );

      expect(
        () => showSafeSnackbar('Profile', 'Avatar updated'),
        returnsNormally,
      );
    });
  });
}
