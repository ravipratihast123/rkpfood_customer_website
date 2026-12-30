import 'package:client_app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final isDark in [false, true]) {
    testWidgets(
      'OutlinedButton and ElevatedButton lay out safely inside Row (${isDark ? 'dark' : 'light'})',
      (tester) async {
        final theme = isDark ? AppTheme.darkTheme : AppTheme.lightTheme;
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: Column(
                children: [
                  Row(
                    children: [
                      const Expanded(child: Text('Delivery address')),
                      OutlinedButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.add_rounded, size: 17),
                        label: const Text('Add new'),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      const Expanded(child: Text('Apply coupon')),
                      ElevatedButton(
                        onPressed: () {},
                        child: const Text('Apply'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Add new'), findsOneWidget);
        expect(find.text('Apply'), findsOneWidget);
      },
    );
  }
}
