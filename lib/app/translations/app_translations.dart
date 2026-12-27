import 'package:get/get.dart';

class AppTranslations extends Translations {
  @override
  Map<String, Map<String, String>> get keys => {
        'en_US': {
          'my_account': 'My Account',
          'language': 'Language',
          'my_orders': 'My Orders',
          'wishlist': 'Wishlist',
          'logout': 'Logout',
        },
        'hi_IN': {
          'my_account': 'मेरा खाता',
          'language': 'भाषा',
          'my_orders': 'मेरे ऑर्डर',
          'wishlist': 'विशलिस्ट',
          'logout': 'लॉगआउट',
        },
      };
}
