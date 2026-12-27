import 'package:flutter_test/flutter_test.dart';
import 'package:client_app/app/widgets/desktop_payment_dialog.dart';

void main() {
  group('Client Desktop Payment URL Validation', () {
    test('Accepts HTTPS and loopback HTTP development URLs only', () {
      expect(
        isValidCheckoutUri(
          Uri.parse('https://api.example.com/api/v1/payments/checkout?session=abc'),
        ),
        isTrue,
      );
      expect(
        isValidCheckoutUri(
          Uri.parse('http://localhost:5000/api/v1/payments/checkout?session=abc'),
        ),
        isTrue,
      );
    });

    test('Rejects external plaintext HTTP and non-HTTP schemes', () {
      expect(
        isValidCheckoutUri(
          Uri.parse('http://untrusted.example.com/checkout'),
        ),
        isFalse,
      );
      expect(isValidCheckoutUri(Uri.parse('javascript:alert(1)')), isFalse);
      expect(isValidCheckoutUri(null), isFalse);
    });
  });
}
