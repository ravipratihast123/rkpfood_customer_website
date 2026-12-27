import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../../data/models/product_model.dart';
import '../../services/api_client.dart';

class ChatMessage {
  ChatMessage({
    required this.isUser,
    required this.text,
    this.products = const [],
    this.quickReplies = const [],
    this.isError = false,
  });

  final bool isUser;
  final String text;
  final List<ProductModel> products;
  final List<String> quickReplies;
  final bool isError;
}

class ProductChatController extends GetxController {
  final ApiClient _api = Get.find<ApiClient>();
  final _box = GetStorage();

  final inputController = TextEditingController();
  final RxList<ChatMessage> messages = <ChatMessage>[].obs;
  final RxBool isTyping = false.obs;
  final ScrollController scrollController = ScrollController();
  final RxString language = 'en'.obs;
  String? productId;
  String? variantId;

  List<String> get quickPrompts {
    switch (language.value) {
      case 'hi':
        return const ['उत्पाद खोजें', 'मेरा ऑर्डर', 'ट्रैक ऑर्डर', 'रिटर्न', 'सहायता'];
      case 'hinglish':
        return const ['Products search karo', 'Mera order', 'Track order', 'Return', 'Support'];
      default:
        return const ['Search products', 'My orders', 'Track order', 'Returns', 'Support'];
    }
  }

  @override
  void onInit() {
    super.onInit();
    final saved = _box.read('chatbot_language');
    if (saved == 'en' || saved == 'hi' || saved == 'hinglish') {
      language.value = saved;
    }
    final args = Get.arguments;
    if (args is Map) {
      productId = args['productId']?.toString();
      variantId = args['variantId']?.toString();
    }
    ever<String>(language, (value) => _box.write('chatbot_language', value));
    _addGreeting();
  }

  void setLanguage(String value) {
    if (value != 'en' && value != 'hi' && value != 'hinglish') return;
    language.value = value;
    resetConversation();
  }

  void _addGreeting() {
    String text;
    switch (language.value) {
      case 'hi':
        text = 'नमस्ते! मैं आपकी खरीदारी में मदद कर सकता हूँ। उत्पाद खोजें, ऑर्डर ट्रैक करें या सहायता लें।';
        break;
      case 'hinglish':
        text = 'Namaste! Main aapki shopping mein help kar sakta hoon. Products search karo, order track karo, ya support lo.';
        break;
      default:
        text = 'Hi! I am your shopping assistant. Ask me to find products, track orders, or get support.';
    }
    messages.add(ChatMessage(isUser: false, text: text));
  }

  void resetConversation() {
    messages.clear();
    _addGreeting();
  }

  @override
  void onClose() {
    inputController.dispose();
    scrollController.dispose();
    super.onClose();
  }

  Future<void> send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || isTyping.value) return;
    inputController.clear();
    messages.add(ChatMessage(isUser: true, text: text));
    _scrollToBottom();
    isTyping.value = true;

    try {
      final res = await _api.post('/chatbot/message', data: {
        'message': text,
        'language': language.value,
        if (productId != null && productId!.isNotEmpty) 'productId': productId,
        if (variantId != null && variantId!.isNotEmpty) 'variantId': variantId,
      });
      final data = res.data is Map ? (res.data['data'] ?? res.data) : res.data;
      final reply = (data is Map ? data['reply'] : null)?.toString() ??
          'I am here to help.';
      final productsJson = data is Map ? (data['products'] as List? ?? []) : [];
      final products = productsJson.map((item) {
        final json = Map<String, dynamic>.from(item as Map);
        final image = json['image']?.toString();
        final images = image != null && image.isNotEmpty
            ? [ImageModel(url: image)]
            : (json['images'] as List?)
                    ?.map((e) => ImageModel.fromJson(Map<String, dynamic>.from(e)))
                    .toList() ??
                <ImageModel>[];
        return ProductModel.fromJson({
          ...json,
          'images': images.map((e) => {'url': e.url, 'publicId': e.publicId}).toList(),
        });
      }).toList();
      final quickReplies = data is Map
          ? (data['quickReplies'] as List?)?.map((e) => e.toString()).toList() ?? <String>[]
          : <String>[];

      messages.add(ChatMessage(
        isUser: false,
        text: reply,
        products: products,
        quickReplies: quickReplies,
      ));
    } catch (_) {
      messages.add(ChatMessage(
        isUser: false,
        isError: true,
        text: 'Sorry, I could not reach the chatbot service right now. Please try again.',
      ));
    } finally {
      isTyping.value = false;
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 80), () {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }
}
