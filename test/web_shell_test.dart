import 'package:client_app/app/data/models/category_model.dart';
import 'package:client_app/app/modules/web/controllers/web_shell_controller.dart';
import 'package:client_app/app/modules/web/widgets/web_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

class _TestWebShellController extends GetxController
    implements WebShellController {
  @override
  final RxList<CategoryModel> categories = <CategoryModel>[].obs;

  @override
  final RxBool isLoadingCategories = false.obs;

  @override
  final RxBool hasCategoryError = false.obs;

  @override
  final TextEditingController searchController = TextEditingController();

  @override
  Future<void> loadCategories() async {}

  @override
  void openCategory(CategoryModel category, {SubcategoryModel? subcategory}) {}

  @override
  void submitSearch(String raw) {}

  @override
  void onClose() {
    searchController.dispose();
    super.onClose();
  }
}

void main() {
  tearDown(() {
    Get.reset();
  });

  testWidgets(
      'WebShell renders without GetX Obx error when controller is registered',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final shell = Get.put<WebShellController>(_TestWebShellController());

    await tester.pumpWidget(
      const GetMaterialApp(
        home: WebShell(child: Text('Body')),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('All Categories'), findsOneWidget);
    expect(find.text('Home'), findsAtLeastNWidgets(1));

    // Updating categories reactively must rebuild without throwing.
    shell.categories.assignAll([
      CategoryModel(id: '1', name: 'Fresh Fruits'),
      CategoryModel(id: '2', name: 'Dry Fruits'),
    ]);
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Fresh Fruits'), findsOneWidget);
    expect(find.text('Dry Fruits'), findsOneWidget);
  });

  testWidgets(
      'WebShell renders without GetX Obx error when controller is absent',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const GetMaterialApp(
        home: WebShell(child: Text('Body')),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Home'), findsAtLeastNWidgets(1));
  });
}
