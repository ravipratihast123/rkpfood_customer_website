import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_constants.dart';
import '../../theme/app_colors.dart';
import '../../widgets/shimmer_loading.dart';
import 'support_controller.dart';

class SupportView extends GetView<SupportController> {
  const SupportView({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Help & Support'),
          centerTitle: true,
          bottom: const TabBar(
            tabs: [
              Tab(text: 'My Tickets'),
              Tab(text: 'New Ticket'),
            ],
          ),
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: AppColors.primary.withValues(alpha: 0.06),
              child: const Row(
                children: [
                  Icon(Icons.email_outlined, size: 18, color: AppColors.primary),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Support email: ${AppConstants.supportEmail}',
                      style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _buildTicketsList(),
                  _buildCreateTicketForm(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTicketsList() {
    return Obx(() {
      if (controller.isLoading.value) {
        return const ShimmerListLoading(count: 5);
      }

      if (controller.tickets.isEmpty) {
        return const EmptyStateWidget(
          icon: Icons.support_agent_outlined,
          title: 'No support tickets',
          subtitle: 'Create a new ticket if you need any assistance.',
        );
      }

      return RefreshIndicator(
        onRefresh: controller.loadTickets,
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: controller.tickets.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final ticket = controller.tickets[index];
            return _buildTicketCard(ticket);
          },
        ),
      );
    });
  }

  Widget _buildTicketCard(ticket) {
    final dateStr = ticket.createdAt != null
        ? DateFormat('dd MMM yyyy').format(ticket.createdAt!)
        : '';

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () => _showTicketDetailDialog(ticket),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    ticket.ticketId ?? 'TKT',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: AppColors.primary,
                    ),
                  ),
                  _buildStatusBadge(ticket.status),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                ticket.subject ?? 'No Subject',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
              ),
              const SizedBox(height: 4),
              Text(
                ticket.description ?? '',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Category: ${ticket.category.replaceAll('_', ' ')}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textHint),
                  ),
                  Text(
                    dateStr,
                    style: const TextStyle(fontSize: 12, color: AppColors.textHint),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    switch (status) {
      case 'open':
        color = Colors.blue;
        break;
      case 'in_progress':
        color = Colors.orange;
        break;
      case 'resolved':
        color = Colors.green;
        break;
      case 'closed':
        color = Colors.grey;
        break;
      default:
        color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status.replaceAll('_', ' ').toUpperCase(),
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildCreateTicketForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Category', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
          const SizedBox(height: 8),
          Obx(() => DropdownButtonFormField<String>(
            initialValue: controller.selectedCategory.value,
            items: controller.categories.map((c) => DropdownMenuItem(
              value: c['value'],
              child: Text(c['label']!),
            )).toList(),
            onChanged: (val) {
              if (val != null) controller.selectedCategory.value = val;
            },
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.inputFill,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          )),
          const SizedBox(height: 16),

          const Text('Priority', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
          const SizedBox(height: 8),
          Obx(() => Row(
            children: ['low', 'medium', 'high', 'urgent'].map((p) {
              final isSelected = controller.selectedPriority.value == p;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(p.toUpperCase()),
                  selected: isSelected,
                  onSelected: (_) => controller.selectedPriority.value = p,
                  selectedColor: AppColors.primary.withValues(alpha: 0.15),
                  labelStyle: TextStyle(
                    color: isSelected ? AppColors.primary : AppColors.textSecondary,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 12,
                  ),
                ),
              );
            }).toList(),
          )),
          const SizedBox(height: 16),

          const Text('Subject', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
          const SizedBox(height: 8),
          TextField(
            controller: controller.subjectController,
            decoration: InputDecoration(
              hintText: 'Brief summary of your issue',
              filled: true,
              fillColor: AppColors.inputFill,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 16),

          const Text('Description', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
          const SizedBox(height: 8),
          TextField(
            controller: controller.descriptionController,
            maxLines: 5,
            decoration: InputDecoration(
              hintText: 'Describe your issue in detail...',
              filled: true,
              fillColor: AppColors.inputFill,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            height: 52,
            child: Obx(() => ElevatedButton(
              onPressed: controller.isCreating.value ? null : () => controller.createTicket(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: controller.isCreating.value
                  ? const SizedBox(width: 24, height: 24,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Submit Ticket',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
            )),
          ),
        ],
      ),
    );
  }

  void _showTicketDetailDialog(ticket) {
    controller.selectedTicket.value = ticket;
    if (ticket.id != null) {
      controller.loadTicketDetail(ticket.id!);
    }

    Get.bottomSheet(
      Container(
        height: Get.height * 0.8,
        decoration: BoxDecoration(
          color: Get.theme.scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 12),
            Text(ticket.subject ?? 'Ticket', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            Text('${ticket.ticketId} • ${ticket.status.toUpperCase()}', style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
            const Divider(height: 20),
            Expanded(
              child: Obx(() {
                final current = controller.selectedTicket.value ?? ticket;
                return ListView(
                  children: [
                    const Text('Initial Query:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 4),
                    Text(current.description ?? '', style: const TextStyle(fontSize: 14)),
                    const Divider(height: 24),
                    Text('Conversation (${current.messages.length}):', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 8),
                    ...current.messages.map((m) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: m.senderRole == 'customer' ? AppColors.primary.withValues(alpha: 0.1) : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${m.senderRole.toUpperCase()}:', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                          const SizedBox(height: 2),
                          Text(m.message, style: const TextStyle(fontSize: 13)),
                        ],
                      ),
                    )),
                  ],
                );
              }),
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller.replyController,
                    decoration: const InputDecoration(
                      hintText: 'Type a reply...',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Obx(() => IconButton(
                  onPressed: controller.isReplying.value ? null : () {
                    if (ticket.id != null) controller.sendReply(ticket.id!);
                  },
                  icon: controller.isReplying.value
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.send, color: AppColors.primary),
                )),
              ],
            ),
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }
}
