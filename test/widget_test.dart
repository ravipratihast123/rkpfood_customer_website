import 'package:flutter_test/flutter_test.dart';
import 'package:client_app/app/core/constants/api_constants.dart';
import 'package:client_app/app/core/constants/app_constants.dart';

void main() {
  test('Client App constants test', () {
    expect(ApiConstants.baseUrl, isNotEmpty);
    expect(ApiConstants.login, equals('/auth/login'));
    expect(ApiConstants.register, equals('/auth/register'));
    expect(ApiConstants.firebaseLogin, equals('/auth/firebase-login'));
    expect(AppConstants.appName, isNotEmpty);
  });
}
