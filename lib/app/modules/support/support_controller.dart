import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/utils/safe_snackbar.dart';
import '../../data/models/ticket_model.dart';
import '../../data/repositories/support_repository.dart';

class SupportController extends GetxController {
  final SupportRepository _supportRepo = SupportRepository();

  final RxList<TicketModel> tickets = <TicketModel>[].obs;
  final RxBool isLoading = true.obs;
  final RxBool isCreating = false.obs;
  final RxBool isReplying = false.obs;
  final Rx<TicketModel?> selectedTicket = Rx<TicketModel?>(null);

  // Form controllers
  final subjectController = TextEditingController();
  final descriptionController = TextEditingController();
  final replyController = TextEditingController();
  final RxString selectedCategory = 'order_issue'.obs;
  final RxString selectedPriority = 'medium'.obs;

  final List<Map<String, String>> categories = [
    {'value': 'order_issue', 'label': 'Order Issue'},
    {'value': 'payment_issue', 'label': 'Payment Issue'},
    {'value': 'product_issue', 'label': 'Product Issue'},
    {'value': 'account_issue', 'label': 'Account Issue'},
    {'value': 'return_refund', 'label': 'Return & Refund'},
    {'value': 'shipping', 'label': 'Shipping & Delivery'},
    {'value': 'technical_issue', 'label': 'Technical Issue'},
    {'value': 'other', 'label': 'Other'},
  ];

  @override
  void onInit() {
    super.onInit();
    loadTickets();
  }

  @override
  void onClose() {
    subjectController.dispose();
    descriptionController.dispose();
    replyController.dispose();
    super.onClose();
  }

  Future<void> loadTickets() async {
    isLoading.value = true;
    try {
      final result = await _supportRepo.getTickets();
      tickets.value = result['tickets'] as List<TicketModel>;
    } catch (e) {
      Get.snackbar('Error', 'Failed to load support tickets',
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> createTicket({String? orderId}) async {
    if (subjectController.text.trim().isEmpty) {
      Get.snackbar('Error', 'Please enter a subject',
          snackPosition: SnackPosition.BOTTOM);
      return;
    }
    if (descriptionController.text.trim().isEmpty) {
      Get.snackbar('Error', 'Please enter a description',
          snackPosition: SnackPosition.BOTTOM);
      return;
    }

    isCreating.value = true;
    try {
      final ticket = await _supportRepo.createTicket(
        subject: subjectController.text.trim(),
        description: descriptionController.text.trim(),
        category: selectedCategory.value,
        priority: selectedPriority.value,
        orderId: orderId,
      );

      tickets.insert(0, ticket);
      subjectController.clear();
      descriptionController.clear();
      showSafeSnackbar(
        'Success',
        'Support ticket created successfully',
        backgroundColor: Colors.green.withValues(alpha: 0.1),
      );
    } catch (e) {
      showSafeSnackbar('Error', 'Failed to create ticket');
    } finally {
      isCreating.value = false;
    }
  }

  Future<void> loadTicketDetail(String ticketId) async {
    try {
      final ticket = await _supportRepo.getTicketById(ticketId);
      selectedTicket.value = ticket;
    } catch (e) {
      showSafeSnackbar('Error', 'Failed to load ticket details');
    }
  }

  Future<void> sendReply(String ticketId) async {
    if (replyController.text.trim().isEmpty) return;

    isReplying.value = true;
    try {
      final updated = await _supportRepo.replyToTicket(
        ticketId,
        replyController.text.trim(),
      );
      selectedTicket.value = updated;
      final index = tickets.indexWhere((t) => t.id == ticketId);
      if (index != -1) {
        tickets[index] = updated;
      }
      replyController.clear();
    } catch (e) {
      showSafeSnackbar('Error', 'Failed to send reply');
    } finally {
      isReplying.value = false;
    }
  }
}
