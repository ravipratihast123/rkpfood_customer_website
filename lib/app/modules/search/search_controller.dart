import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../data/models/product_model.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/repositories/product_repository.dart';
import '../../services/realtime_service.dart';
import '../../services/storage_service.dart';

class AppSearchController extends GetxController {
  final ProductRepository _repo = ProductRepository();
  final CategoryRepository _categoryRepo = CategoryRepository();

  final searchController = TextEditingController();
  final RxBool isLoading = false.obs;
  final RxList<ProductModel> results = <ProductModel>[].obs;
  final RxBool hasSearched = false.obs;
  final RxString errorMessage = ''.obs;
  final RxString sortBy = 'relevance'.obs;

  final SpeechToText _speech = SpeechToText();
  final RxBool isListening = false.obs;
  final TextRecognizer _textRecognizer = TextRecognizer();
  final ImagePicker _imagePicker = ImagePicker();
  final RxBool isRecognizingImage = false.obs;

  final RxList<String> recentSearches = <String>[].obs;
  final RxList<String> categorySuggestions = <String>[].obs;

  Worker? _catalogWorker;
  Timer? _catalogDebounce;
  Timer? _debounce;

  String _activeQuery = '';

  @override
  void onInit() {
    super.onInit();
    _loadHistory();
    _loadSuggestions();
    _listenToCatalog();
  }

  @override
  void onClose() {
    _debounce?.cancel();
    _catalogDebounce?.cancel();
    _catalogWorker?.dispose();
    _speech.stop();
    _textRecognizer.close();
    searchController.dispose();
    super.onClose();
  }

  void _loadHistory() {
    if (!Get.isRegistered<StorageService>()) return;
    recentSearches.assignAll(Get.find<StorageService>().recentSearches);
  }

  /// Category names and the most viewed product names are real backend data and
  /// make useful "popular searches".
  Future<void> _loadSuggestions() async {
    try {
      final categories = await _categoryRepo.getCategories();
      categorySuggestions.assignAll(
        categories
            .map((c) => c.name ?? '')
            .where((name) => name.trim().isNotEmpty)
            .take(8),
      );
    } catch (e) {
      debugPrint('SearchController: suggestions unavailable: $e');
    }
  }

  void onQueryChanged(String raw) {
    _debounce?.cancel();
    final query = raw.trim();
    if (query.isEmpty) {
      hasSearched.value = false;
      results.clear();
      errorMessage.value = '';
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () => search(query));
  }

  Future<void> search(String query) async {
    final value = query.trim();
    if (value.isEmpty) return;

    _activeQuery = value;
    isLoading.value = true;
    hasSearched.value = true;
    errorMessage.value = '';

    try {
      final result = await _repo.getProducts(
        search: value,
        limit: 40,
        sort: sortBy.value == 'relevance' ? null : sortBy.value,
      );
      // Ignore a stale response that arrived after the user typed again.
      if (_activeQuery != value) return;
      results.assignAll(result['products'] as List<ProductModel>);

      if (Get.isRegistered<StorageService>()) {
        Get.find<StorageService>().addRecentSearch(value);
        recentSearches.assignAll(Get.find<StorageService>().recentSearches);
      }
    } catch (e, stack) {
      debugPrint('SearchController: search failed: $e\n$stack');
      errorMessage.value = 'Search failed. Please check your connection.';
    } finally {
      if (_activeQuery == value) isLoading.value = false;
    }
  }

  void applySuggestion(String value) {
    searchController.text = value;
    searchController.selection =
        TextSelection.collapsed(offset: value.length);
    search(value);
  }

  void changeSort(String sort) {
    sortBy.value = sort;
    if (_activeQuery.isNotEmpty) search(_activeQuery);
  }

  Future<void> retry() async {
    if (_activeQuery.isNotEmpty) await search(_activeQuery);
  }

  void clearQuery() {
    searchController.clear();
    _debounce?.cancel();
    hasSearched.value = false;
    results.clear();
    errorMessage.value = '';
    _activeQuery = '';
  }

  void clearHistory() {
    if (Get.isRegistered<StorageService>()) {
      Get.find<StorageService>().clearRecentSearches();
    }
    recentSearches.clear();
  }

  Future<void> startVoiceSearch() async {
    if (isListening.value) {
      await _speech.stop();
      isListening.value = false;
      return;
    }
    try {
      final available = await _speech.initialize(
        onError: (error) {
          debugPrint('Speech error: $error');
          isListening.value = false;
        },
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            isListening.value = false;
          }
        },
      );
      if (!available) {
        errorMessage.value = 'Voice search is not available on this device.';
        return;
      }
      isListening.value = true;
      await _speech.listen(
        onResult: (result) {
          searchController.text = result.recognizedWords;
          searchController.selection =
              TextSelection.collapsed(offset: result.recognizedWords.length);
          if (result.finalResult && result.recognizedWords.trim().isNotEmpty) {
            search(result.recognizedWords);
            isListening.value = false;
          }
        },
        listenOptions: SpeechListenOptions(
          listenFor: const Duration(seconds: 15),
          pauseFor: const Duration(seconds: 3),
        ),
      );
    } catch (e, stack) {
      debugPrint('Voice search failed: $e\n$stack');
      isListening.value = false;
      errorMessage.value = 'Voice search failed. Please try again.';
    }
  }

  Future<void> stopVoiceSearch() async {
    await _speech.stop();
    isListening.value = false;
  }

  Future<void> searchByImage({ImageSource source = ImageSource.gallery}) async {
    try {
      final file = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (file == null) return;

      isRecognizingImage.value = true;
      errorMessage.value = '';

      final inputImage = InputImage.fromFilePath(file.path);
      final recognized = await _textRecognizer.processImage(inputImage);
      final text = recognized.text.trim();

      if (text.isEmpty) {
        errorMessage.value =
            'No readable text found in the image. Try a clearer photo.';
        return;
      }

      searchController.text = text;
      searchController.selection =
          TextSelection.collapsed(offset: text.length);
      await search(text);
    } catch (e, stack) {
      debugPrint('Image search failed: $e\n$stack');
      errorMessage.value = 'Image search failed. Please try again.';
    } finally {
      isRecognizingImage.value = false;
    }
  }

  void _listenToCatalog() {
    if (!Get.isRegistered<RealtimeService>()) return;
    _catalogWorker = ever<int>(
      Get.find<RealtimeService>().catalogRevision,
      (_) {
        if (_activeQuery.isEmpty) return;
        _catalogDebounce?.cancel();
        _catalogDebounce = Timer(
          const Duration(milliseconds: 600),
          () => search(_activeQuery),
        );
      },
    );
  }
}
