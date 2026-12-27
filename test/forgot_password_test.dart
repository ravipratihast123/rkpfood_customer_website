import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:client_app/app/modules/auth/forgot_password/forgot_password_controller.dart';
import 'package:client_app/app/modules/auth/forgot_password/forgot_password_view.dart';
import 'package:client_app/app/routes/app_routes.dart';
import 'package:client_app/app/services/auth_service.dart';

class _FakeAuthService implements AuthService {
  int sendCalls = 0;
  int verifyCalls = 0;
  int resetCalls = 0;
  String? lastResetToken;

  @override
  Future<Map<String, dynamic>> sendPasswordResetOtp(String email) async {
    sendCalls++;
    return {'success': true, 'message': 'OTP sent to your email'};
  }

  @override
  Future<Map<String, dynamic>> verifyPasswordResetOtp(
      String email, String otp) async {
    verifyCalls++;
    if (otp != '123456') {
      return {'success': false, 'message': 'Invalid OTP'};
    }
    return {'success': true, 'resetToken': 'reset-token-123'};
  }

  @override
  Future<Map<String, dynamic>> resetPasswordWithOtp(
      String email, String resetToken, String newPassword) async {
    resetCalls++;
    lastResetToken = resetToken;
    return {'success': true, 'message': 'Password reset successful'};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('OTP forgot-password flow covers masked email, cooldown, validation and redirect',
      (WidgetTester tester) async {
    final fake = _FakeAuthService();
    final controller = Get.put(ForgotPasswordController(auth: fake));

    await tester.pumpWidget(GetMaterialApp(
      initialRoute: AppRoutes.forgotPassword,
      getPages: [
        GetPage(
          name: AppRoutes.forgotPassword,
          page: () => const ForgotPasswordView(),
        ),
        GetPage(
          name: AppRoutes.login,
          page: () => const Scaffold(body: Text('LOGIN_PAGE')),
        ),
      ],
    ));
    await tester.pump();

    // Step 0: email
    expect(find.text('Forgot your password?'), findsOneWidget);
    await tester.enterText(
        find.byType(TextFormField).first, 'ravipratihast71@gmail.com');
    await tester.tap(find.text('Send OTP'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(fake.sendCalls, 1);
    expect(controller.step.value, 1);
    // Masked email
    expect(controller.maskedEmail, 'ra***@gmail.com');
    expect(find.textContaining('ra***@gmail.com'), findsOneWidget);
    // Resend cooldown active and button disabled
    expect(controller.resendCooldown.value, 30);
    final resendBtn = tester.widget<TextButton>(
        find.widgetWithText(TextButton, 'Resend in 30s'));
    expect(resendBtn.onPressed, isNull);

    // Invalid OTP (not 6 digits) must not call the API
    await tester.enterText(find.byType(TextFormField).first, '123');
    await tester.tap(find.text('Verify OTP'));
    await tester.pump();
    expect(fake.verifyCalls, 0);
    expect(controller.step.value, 1);

    // Valid OTP
    await tester.enterText(find.byType(TextFormField).first, '123456');
    await tester.tap(find.text('Verify OTP'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(fake.verifyCalls, 1);
    expect(controller.step.value, 2);
    expect(find.text('Create New Password'), findsOneWidget);

    // Password mismatch is blocked
    final passwordFields = find.byType(TextFormField);
    await tester.enterText(passwordFields.at(0), 'NewPass@123');
    await tester.enterText(passwordFields.at(1), 'Different@123');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Reset Password'));
    await tester.pump();
    expect(fake.resetCalls, 0);
    expect(controller.step.value, 2);

    // Matching passwords -> success and auto-redirect after 2s
    await tester.enterText(passwordFields.at(1), 'NewPass@123');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Reset Password'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(fake.resetCalls, 1);
    expect(fake.lastResetToken, 'reset-token-123');
    expect(controller.step.value, 3);
    expect(find.text('Password Reset!'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(find.text('LOGIN_PAGE'), findsOneWidget);
    expect(controller.step.value, 3);

    // Drain the resend cooldown timer.
    for (var i = 0; i < 32; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    controller.onClose();
    Get.reset();
  });
}
