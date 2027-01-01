import 'package:get/get.dart';

/// Helpers to translate keys and map backend error codes to translation keys.
/// Backend error matching uses stable `code` values, never English messages.
class LocaleHelper {
  static const Map<String, String> errorCodeKeys = {
    'AUTH_REQUIRED': 'error_auth_required',
    'INVALID_TOKEN': 'error_invalid_token',
    'TOKEN_EXPIRED': 'error_unauthorized',
    'SESSION_REVOKED': 'error_unauthorized',
    'USER_NOT_FOUND': 'error_unauthorized',
    'ACCOUNT_BLOCKED': 'error_account_blocked',
    'ACCOUNT_INACTIVE': 'error_account_inactive',
    'FORBIDDEN': 'error_forbidden',
    'INSUFFICIENT_PERMISSIONS': 'error_forbidden',
    'KYC_REQUIRED': 'error_forbidden',
    'SELLER_BLOCKED': 'error_forbidden',
    'NOT_FOUND': 'error_not_found',
    'PRODUCT_NOT_FOUND': 'error_not_found',
    'ORDER_NOT_FOUND': 'error_not_found',
    'PAYMENT_NOT_FOUND': 'error_payment_failed',
    'VALIDATION_ERROR': 'error_validation',
    'BAD_REQUEST': 'error_validation',
    'INVALID_CREDENTIALS': 'error_invalid_credentials',
    'RATE_LIMIT_EXCEEDED': 'error_rate_limit',
    'API_RATE_LIMIT_EXCEEDED': 'error_rate_limit',
    'AUTH_RATE_LIMIT_EXCEEDED': 'error_rate_limit',
    'ROUTE_NOT_FOUND': 'error_not_found',
    'CONFLICT': 'error_conflict',
    'DUPLICATE_PAYMENT': 'error_duplicate_payment',
    'ORDER_MISMATCH': 'error_order_mismatch',
    'PAYMENT_VERIFICATION_FAILED': 'error_payment_verification_failed',
    'PAYMENT_GATEWAY_ERROR': 'error_payment_failed',
    'PAYMENT_GATEWAY_UNAVAILABLE': 'error_payment_failed',
    'PAYMENT_GATEWAY_AUTH_FAILED': 'error_payment_failed',
    'PAYMENT_GATEWAY_ACCESS_DENIED': 'error_payment_failed',
    'PAYMENT_GATEWAY_NOT_CONFIGURED': 'error_payment_failed',
    'PAYMENT_FAILED': 'error_payment_failed',
    'PAYMENT_NOT_CAPTURED': 'error_payment_failed',
    'INSUFFICIENT_STOCK': 'error_insufficient_stock',
    'COUPON_INVALID': 'error_coupon_invalid',
    'INTERNAL_SERVER_ERROR': 'error_server',
    'WEBHOOK_PROCESSING_FAILED': 'error_server',
  };

  static String translate(String key, {String? fallback}) {
    final value = key.tr;
    if (value == key && fallback != null && fallback.isNotEmpty) return fallback;
    return value;
  }

  static String fromCode(String? code, {String? fallback}) {
    final normalized = (code ?? '').trim().toUpperCase();
    final key = errorCodeKeys[normalized];
    if (key != null) return key.tr;
    final fbKey = fallback?.trim() ?? '';
    if (fbKey.isNotEmpty && fbKey.tr != fbKey) return fbKey.tr;
    return 'error_generic'.tr;
  }

  static String apiMessage(dynamic responseData, {String? fallbackMessage}) {
    if (responseData is Map) {
      final code = responseData['code']?.toString();
      if (code != null && code.isNotEmpty) {
        return fromCode(code, fallback: responseData['message']?.toString());
      }
    }
    final message = fallbackMessage?.trim() ?? '';
    if (message.isNotEmpty) {
      final translated = message.tr;
      if (translated != message) return translated;
    }
    return 'error_generic'.tr;
  }
}
