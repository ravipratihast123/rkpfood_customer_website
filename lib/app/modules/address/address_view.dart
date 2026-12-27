import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'address_controller.dart';
import '../../theme/app_colors.dart';
import '../../routes/app_routes.dart';
import '../../widgets/shimmer_loading.dart';

class AddressView extends GetView<AddressController> {
  const AddressView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Addresses')),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          controller.resetForm();
          Get.toNamed(AppRoutes.addAddress);
        },
        child: const Icon(Icons.add),
      ),
      body: Obx(() {
        if (controller.isLoading.value) return const ShimmerListLoading();
        if (controller.addresses.isEmpty) {
          return const EmptyStateWidget(
            icon: Icons.location_off_outlined,
            title: 'No addresses saved',
            subtitle: 'Add a delivery address to get started.',
          );
        }
        return RefreshIndicator(
          onRefresh: controller.loadAddresses,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: controller.addresses.length,
            itemBuilder: (context, index) {
              final addr = controller.addresses[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              (addr.type ?? 'home').toUpperCase(),
                              style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary),
                            ),
                          ),
                          if (addr.isDefault) ...[
                            const SizedBox(width: 8),
                            const Icon(Icons.star,
                                size: 16, color: AppColors.warning),
                            const Text(' Default',
                                style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.warning,
                                    fontWeight: FontWeight.w500)),
                          ],
                          const Spacer(),
                          PopupMenuButton<String>(
                            onSelected: (v) {
                              if (v == 'edit') {
                                controller.populateForm(addr);
                                Get.toNamed(AppRoutes.addAddress);
                              } else if (v == 'delete') {
                                controller.deleteAddress(addr.id!);
                              } else if (v == 'default') {
                                controller.setDefault(addr.id!);
                              }
                            },
                            itemBuilder: (_) => [
                              const PopupMenuItem(
                                  value: 'edit', child: Text('Edit')),
                              if (!addr.isDefault)
                                const PopupMenuItem(
                                    value: 'default',
                                    child: Text('Set as Default')),
                              const PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Delete',
                                      style:
                                          TextStyle(color: AppColors.error))),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(addr.fullName ?? '',
                          style: const TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 15)),
                      const SizedBox(height: 4),
                      Text(addr.phone ?? '',
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 13)),
                      const SizedBox(height: 4),
                      Text(addr.fullAddress,
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 13)),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      }),
    );
  }
}
